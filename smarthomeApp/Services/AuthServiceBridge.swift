import Foundation
import SwiftUI
import Combine

// MARK: - 認証サービス橋渡しクラス
@MainActor
class AuthServiceBridge: ObservableObject {
    
    // MARK: - Shared Instance
    static let shared = AuthServiceBridge()
    
    // MARK: - Properties
    @Published var isAuthenticated = false
    @Published var accessToken: String?
    @Published var userEmail: String?
    @Published var lastError: String?
    
    // MARK: - Private Properties
    private var tokenStorage: [String: String] = [:]
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Initialization
    private init() {
        print("🔑 AuthServiceBridge initialized")
        loadStoredTokens()
    }
    
    // MARK: - Token Management
    
    /// アクセストークンを設定
    func setAccessToken(_ token: String, userEmail: String? = nil) {
        self.accessToken = token
        self.userEmail = userEmail
        self.isAuthenticated = true
        
        // トークンを永続化
        tokenStorage["access_token"] = token
        if let email = userEmail {
            tokenStorage["user_email"] = email
        }
        
        saveTokensToKeychain()
        
        print("✅ Access token set for user: \(userEmail ?? "unknown")")
    }
    
    /// 有効なアクセストークンを取得
    func getValidAccessToken() -> String? {
        guard isAuthenticated, let token = accessToken, !token.isEmpty else {
            return nil
        }
        
        // TODO: トークンの有効期限チェック
        // 現在は簡易実装
        
        return token
    }
    
    /// トークンをクリア
    func clearTokens() {
        accessToken = nil
        userEmail = nil
        isAuthenticated = false
        tokenStorage.removeAll()
        
        clearTokensFromKeychain()
        
        print("🗑️ Tokens cleared")
    }
    
    /// トークンのリフレッシュが必要かチェック
    func needsRefresh() -> Bool {
        // TODO: 実際の有効期限チェックロジック
        // 現在は常にfalseを返す
        return false
    }
    
    // MARK: - Google OAuth Integration
    
    /// GoogleOAuthServiceからのトークン受信
    func receiveGoogleTokens(accessToken: String, refreshToken: String?, expiresIn: Int, userEmail: String? = nil) {
        print("🔑 AuthServiceBridge: Receiving Google tokens...")
        print("🔑 AuthServiceBridge: Access token: \(accessToken.prefix(20))...")
        print("🔑 AuthServiceBridge: Refresh token: \(refreshToken != nil ? "present" : "nil")")
        print("🔑 AuthServiceBridge: User email: \(userEmail ?? "nil")")
        print("🔑 AuthServiceBridge: Expires in: \(expiresIn) seconds")
        
        self.accessToken = accessToken
        self.userEmail = userEmail
        self.isAuthenticated = true
        
        // 永続化
        tokenStorage["access_token"] = accessToken
        if let refreshToken = refreshToken {
            tokenStorage["refresh_token"] = refreshToken
        }
        if let email = userEmail {
            tokenStorage["user_email"] = email
        }
        
        // 有効期限の計算と保存
        let expirationDate = Date().addingTimeInterval(TimeInterval(expiresIn))
        tokenStorage["expiration_date"] = ISO8601DateFormatter().string(from: expirationDate)
        
        saveTokensToKeychain()
        
        print("✅ AuthServiceBridge: Google tokens received and stored")
        print("✅ AuthServiceBridge: isAuthenticated = \(isAuthenticated)")
    }
    
    // MARK: - Simple Storage (KeychainManager代替)
    
    private func saveTokensToKeychain() {
        // 簡易実装：UserDefaultsを使用（本来はKeychainが推奨）
        let defaults = UserDefaults.standard
        
        for (key, value) in tokenStorage {
            defaults.set(value, forKey: "auth_bridge_\(key)")
        }
        
        print("💾 Tokens saved to UserDefaults")
    }
    
    private func loadStoredTokens() {
        let defaults = UserDefaults.standard
        
        if let accessToken = defaults.string(forKey: "auth_bridge_access_token") {
            self.accessToken = accessToken
            tokenStorage["access_token"] = accessToken
        }
        
        if let userEmail = defaults.string(forKey: "auth_bridge_user_email") {
            self.userEmail = userEmail
            tokenStorage["user_email"] = userEmail
        }
        
        if let expirationString = defaults.string(forKey: "auth_bridge_expiration_date"),
           let expirationDate = ISO8601DateFormatter().date(from: expirationString) {
            
            // 有効期限チェック
            if expirationDate > Date() {
                isAuthenticated = true
                print("📱 Valid stored tokens loaded")
            } else {
                print("⏰ Stored tokens expired")
                clearTokens()
            }
        }
    }
    
    private func clearTokensFromKeychain() {
        let defaults = UserDefaults.standard
        
        defaults.removeObject(forKey: "auth_bridge_access_token")
        defaults.removeObject(forKey: "auth_bridge_refresh_token")
        defaults.removeObject(forKey: "auth_bridge_user_email")
        defaults.removeObject(forKey: "auth_bridge_expiration_date")
        
        print("🗑️ Tokens cleared from UserDefaults")
    }
    
    // MARK: - Debug Methods
    
    func printDebugInfo() {
        print("""
        🔑 AuthServiceBridge Debug Info:
        - Is Authenticated: \(isAuthenticated)
        - Has Access Token: \(accessToken != nil)
        - User Email: \(userEmail ?? "Not set")
        - Token Storage Keys: \(tokenStorage.keys.joined(separator: ", "))
        """)
    }
}
