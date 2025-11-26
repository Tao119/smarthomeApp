import Foundation
import SwiftUI
import Combine

// MARK: - Simple Google OAuth Service
@MainActor
class GoogleOAuthService: ObservableObject {
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var authURL: URL?
    
    private let tokenManager = GoogleTokenManager()
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        print("🔐 GoogleOAuthService initialized")
        setupNotificationObserver()
    }
    
    func startAuthFlow() -> URL? {
        isLoading = true
        errorMessage = nil
        
        let config = GoogleAuthConfig.shared
        guard config.isConfigured else {
            errorMessage = "Google認証の設定が完了していません"
            return nil
        }
        
        authURL = config.buildAuthURL()
        print("🔗 OAuth flow started")
        return authURL
    }
    
    func handleAuthCallback(url: URL) async -> Bool {
        print("🔐 Handling OAuth callback")
        
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let queryItems = components.queryItems else {
            await MainActor.run {
                errorMessage = "無効なコールバックURLです"
                isLoading = false
            }
            return false
        }
        
        if let error = queryItems.first(where: { $0.name == "error" })?.value {
            await MainActor.run {
                errorMessage = "認証エラー: \(error)"
                isLoading = false
            }
            return false
        }
        
        guard let authCode = queryItems.first(where: { $0.name == "code" })?.value else {
            await MainActor.run {
                errorMessage = "認証コードが見つかりません"
                isLoading = false
            }
            return false
        }
        
        return await exchangeCodeForTokens(authCode: authCode)
    }
    
    private func exchangeCodeForTokens(authCode: String) async -> Bool {
        let config = GoogleAuthConfig.shared
        var request = URLRequest(url: URL(string: config.tokenURL)!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        
        let params = [
            "grant_type": "authorization_code",
            "code": authCode,
            "client_id": config.clientId,
            "redirect_uri": config.redirectURI
        ]
        
        let body = params.map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? $0.value)" }
            .joined(separator: "&")
        request.httpBody = body.data(using: .utf8)
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse,
                  httpResponse.statusCode == 200 else {
                await MainActor.run {
                    errorMessage = "トークン取得エラー"
                    isLoading = false
                }
                return false
            }
            
            let tokenResponse = try JSONDecoder().decode(TokenResponse.self, from: data)
            
            // ユーザー情報を取得
            let userEmail = await fetchUserInfo(accessToken: tokenResponse.access_token)
            
            await MainActor.run {
                tokenManager.saveTokens(
                    accessToken: tokenResponse.access_token,
                    refreshToken: tokenResponse.refresh_token,
                    expiresIn: tokenResponse.expires_in,
                    userEmail: userEmail
                )
                
                AuthServiceBridge.shared.receiveGoogleTokens(
                    accessToken: tokenResponse.access_token,
                    refreshToken: tokenResponse.refresh_token,
                    expiresIn: tokenResponse.expires_in,
                    userEmail: userEmail
                )
                
                isLoading = false
                errorMessage = nil
            }
            
            return true
            
        } catch {
            await MainActor.run {
                errorMessage = "トークン取得エラー: \(error.localizedDescription)"
                isLoading = false
            }
            return false
        }
    }
    
    func logout() {
        tokenManager.clearTokens()
        AuthServiceBridge.shared.clearTokens()
        authURL = nil
        errorMessage = nil
        isLoading = false
    }
    
    private func setupNotificationObserver() {
        NotificationCenter.default.publisher(for: .oauthCallbackReceived)
            .compactMap { $0.object as? URL }
            .sink { [weak self] url in
                Task {
                    await self?.handleAuthCallback(url: url)
                }
            }
            .store(in: &cancellables)
    }
    
    private func fetchUserInfo(accessToken: String) async -> String? {
        print("👤 Fetching user info...")
        
        guard let url = URL(string: "https://www.googleapis.com/oauth2/v2/userinfo") else {
            print("❌ Invalid user info URL")
            return nil
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse,
                  httpResponse.statusCode == 200 else {
                print("❌ User info request failed")
                return nil
            }
            
            let userInfo = try JSONDecoder().decode(UserInfo.self, from: data)
            print("✅ User info fetched: \(userInfo.email)")
            return userInfo.email
            
        } catch {
            print("❌ Error fetching user info: \(error)")
            return nil
        }
    }
    
    func printDebugInfo() {
        print("""
        🔐 GoogleOAuthService Debug Info:
        - Is Loading: \(isLoading)
        - Has Error: \(errorMessage != nil)
        - Error Message: \(errorMessage ?? "None")
        - Auth URL: \(authURL?.absoluteString ?? "Not generated")
        """)
    }
}

// MARK: - User Info Model
struct UserInfo: Codable {
    let id: String
    let email: String
    let name: String?
    let picture: String?
}
