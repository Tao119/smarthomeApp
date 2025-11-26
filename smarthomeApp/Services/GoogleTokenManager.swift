import Foundation
import SwiftUI
import Combine

// MARK: - Google Token Manager
@MainActor
class GoogleTokenManager: ObservableObject {
    
    // MARK: - Published Properties
    @Published var isAuthenticated = false
    @Published var accessToken: String?
    @Published var refreshToken: String?
    @Published var expirationDate: Date?
    @Published var userEmail: String?
    
    // MARK: - Private Properties
    private let keychain = "smarthomeApp.tokens"
    private let userDefaults = UserDefaults.standard
    
    // MARK: - Initialization
    init() {
        loadTokens()
        print("🔑 GoogleTokenManager initialized")
    }
    
    // MARK: - Token Management
    
    /// トークンをロード
    func loadTokens() {
        print("🔄 Loading tokens from UserDefaults...")
        print("🔄 UserDefaults keys: \(userDefaults.dictionaryRepresentation().keys.filter { $0.contains("google") })")
        
        // UserDefaults から読み込み（本来はKeychain推奨）
        accessToken = userDefaults.string(forKey: "google_access_token")
        refreshToken = userDefaults.string(forKey: "google_refresh_token")
        userEmail = userDefaults.string(forKey: "google_user_email")
        
        print("🔄 Loaded access token: \(accessToken != nil ? "\(accessToken!.prefix(20))..." : "nil")")
        print("🔄 Loaded user email: \(userEmail ?? "nil")")
        
        if let expirationString = userDefaults.string(forKey: "google_token_expiration"),
           let expiration = ISO8601DateFormatter().date(from: expirationString) {
            expirationDate = expiration
            
            print("🔄 Loaded expiration date: \(expiration)")
            print("🔄 Current date: \(Date())")
            print("🔄 Is expired: \(expiration <= Date())")
            
            // 有効期限チェック
            isAuthenticated = expiration > Date() && accessToken != nil
        } else {
            print("🔄 No expiration date found")
            isAuthenticated = false
        }
        
        print("🔑 Tokens loaded - Authenticated: \(isAuthenticated)")
    }
    
    /// トークンを保存
    func saveTokens(accessToken: String, refreshToken: String?, expiresIn: Int, userEmail: String? = nil) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.userEmail = userEmail
        
        // 有効期限を計算
        self.expirationDate = Date().addingTimeInterval(TimeInterval(expiresIn))
        self.isAuthenticated = true
        
        // UserDefaults に保存
        userDefaults.set(accessToken, forKey: "google_access_token")
        if let refreshToken = refreshToken {
            userDefaults.set(refreshToken, forKey: "google_refresh_token")
        }
        if let userEmail = userEmail {
            userDefaults.set(userEmail, forKey: "google_user_email")
        }
        if let expirationDate = expirationDate {
            userDefaults.set(ISO8601DateFormatter().string(from: expirationDate), forKey: "google_token_expiration")
        }
        
        // 保存を強制的に同期
        userDefaults.synchronize()
        
        print("💾 Tokens saved for user: \(userEmail ?? "unknown")")
        print("💾 Access token saved: \(accessToken.prefix(20))...")
        print("💾 Expiration date: \(expirationDate?.description ?? "nil")")
        
        // 保存後の確認
        print("💾 Verifying saved tokens...")
        let savedAccessToken = userDefaults.string(forKey: "google_access_token")
        let savedEmail = userDefaults.string(forKey: "google_user_email")
        print("💾 Verification - Access token exists: \(savedAccessToken != nil)")
        print("💾 Verification - Email saved: \(savedEmail ?? "nil")")
        print("💾 Verification - isAuthenticated: \(isAuthenticated)")
        
        // AuthServiceBridge に通知
        AuthServiceBridge.shared.receiveGoogleTokens(
            accessToken: accessToken,
            refreshToken: refreshToken,
            expiresIn: expiresIn,
            userEmail: userEmail
        )
    }
    
    /// トークンをクリア
    func clearTokens() {
        accessToken = nil
        refreshToken = nil
        userEmail = nil
        expirationDate = nil
        isAuthenticated = false
        
        // UserDefaults からクリア
        userDefaults.removeObject(forKey: "google_access_token")
        userDefaults.removeObject(forKey: "google_refresh_token")
        userDefaults.removeObject(forKey: "google_user_email")
        userDefaults.removeObject(forKey: "google_token_expiration")
        
        print("🗑️ Tokens cleared")
        
        // AuthServiceBridge にも通知
        AuthServiceBridge.shared.clearTokens()
    }
    
    /// 有効なアクセストークンを取得
    func getValidAccessToken() async -> String? {
        // 有効期限チェック
        if let expirationDate = expirationDate, expirationDate <= Date() {
            print("⏰ Access token expired, attempting refresh...")
            
            // トークンリフレッシュを試行
            if await refreshAccessToken() {
                return accessToken
            } else {
                print("❌ Token refresh failed")
                return nil
            }
        }
        
        return accessToken
    }
    
    /// アクセストークンをリフレッシュ
    private func refreshAccessToken() async -> Bool {
        guard let refreshToken = refreshToken else {
            print("❌ No refresh token available")
            return false
        }
        
        let config = GoogleAuthConfig.shared
        
        var request = URLRequest(url: URL(string: config.tokenURL)!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        
        let params = [
            "grant_type": "refresh_token",
            "refresh_token": refreshToken,
            "client_id": config.clientId
        ]
        
        let body = params.map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? $0.value)" }.joined(separator: "&")
        request.httpBody = body.data(using: .utf8)
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse,
                  httpResponse.statusCode == 200 else {
                print("❌ Token refresh failed - HTTP error")
                return false
            }
            
            let tokenResponse = try JSONDecoder().decode(TokenResponse.self, from: data)
            
            // 新しいトークンを保存
            saveTokens(
                accessToken: tokenResponse.access_token,
                refreshToken: tokenResponse.refresh_token ?? self.refreshToken,
                expiresIn: tokenResponse.expires_in,
                userEmail: userEmail
            )
            
            print("✅ Access token refreshed successfully")
            return true
            
        } catch {
            print("❌ Token refresh error: \(error)")
            return false
        }
    }
    
    // MARK: - Getter Methods
    
    /// アクセストークンを取得
    func getAccessToken() -> String? {
        return accessToken
    }
    
    /// ユーザーメールを取得
    func getUserEmail() -> String? {
        return userEmail
    }
    
    // MARK: - Debug Methods
    func printDebugInfo() {
        print("""
        🔑 GoogleTokenManager Debug Info:
        - Is Authenticated: \(isAuthenticated)
        - Has Access Token: \(accessToken != nil)
        - Has Refresh Token: \(refreshToken != nil)
        - User Email: \(userEmail ?? "Not set")
        - Expiration: \(expirationDate?.description ?? "Not set")
        """)
    }
}

// MARK: - Token Response Model
struct TokenResponse: Codable {
    let access_token: String
    let refresh_token: String?
    let expires_in: Int
    let token_type: String
    let scope: String?
}
