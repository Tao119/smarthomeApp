import Foundation
import GoogleHomeSDK
import GoogleSignIn

/// Google Home SDK と Google Sign-In の橋渡しを行うクラス
@MainActor
class GoogleHomeSDKBridge: ObservableObject {
    static let shared = GoogleHomeSDKBridge()
    
    @Published var isConfigured = false
    @Published var configurationError: String?
    
    private init() {
        // 初期化時は設定しない（非同期処理のため）
        print("🔧 GoogleHomeSDKBridge initialized")
        
        // Google Sign-In状態の変更を監視
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleSignInStatusChanged),
            name: .googleSignInStatusChanged,
            object: nil
        )
        
        // 既にサインイン済みの場合は設定を試みる
        if GIDSignIn.sharedInstance.currentUser != nil {
            Task {
                await configureAsync()
            }
        }
    }
    
    @objc private func handleSignInStatusChanged() {
        print("🔔 Sign-in status changed, reconfiguring SDK Bridge...")
        Task {
            await configureAsync()
        }
    }
    
    /// SDKを設定する
    func configure() {
        Task {
            await configureAsync()
        }
    }
    
    /// SDKを非同期で設定する
    private func configureAsync() async {
        print("🔧 Configuring Google Home SDK Bridge...")
        
        // Google Sign-Inのユーザーを確認
        guard let currentUser = GIDSignIn.sharedInstance.currentUser else {
            configurationError = "Google Sign-Inが必要です"
            isConfigured = false
            print("❌ No Google Sign-In user found")
            return
        }
        
        print("✅ Found Google Sign-In user: \(currentUser.profile?.email ?? "unknown")")
        
        // アクセストークンの有効性を確認
        do {
            // トークンをリフレッシュ（必要な場合）
            try await currentUser.refreshTokensIfNeeded()
            print("✅ Token refreshed if needed")
            
            // Google Home SDKのための認証設定
            await setupHomeSDKAuthentication(user: currentUser)
            
            await MainActor.run {
                self.isConfigured = true
                self.configurationError = nil
            }
            
        } catch {
            print("❌ Token refresh failed: \(error)")
            await MainActor.run {
                self.configurationError = "トークンの更新に失敗しました: \(error.localizedDescription)"
                self.isConfigured = false
            }
        }
    }
    
    /// Google Home SDK用の認証設定
    private func setupHomeSDKAuthentication(user: GIDGoogleUser) async {
        print("🔐 Setting up Home SDK authentication...")
        
        // 方法1: UserDefaultsに特定のキーで保存
        let defaults = UserDefaults.standard
        
        // Google Home SDKが期待する可能性のあるキー
        defaults.set(user.accessToken.tokenString, forKey: "com.google.Home.AccessToken")
        defaults.set(user.profile?.email, forKey: "com.google.Home.UserEmail")
        defaults.set(user.userID, forKey: "com.google.Home.UserID")
        
        // GIDSignIn関連のキー
        defaults.set(user.accessToken.tokenString, forKey: "GIDAccessToken")
        defaults.set(user.idToken?.tokenString, forKey: "GIDIDToken")
        
        // Home SDK固有のキー
        defaults.set(user.accessToken.tokenString, forKey: "GoogleHomeAccessToken")
        defaults.set(true, forKey: "GoogleHomeAuthenticated")
        
        defaults.synchronize()
        
        print("✅ Home SDK authentication keys set")
        
        // 方法2: Keychainに保存（より安全）
        await saveToKeychain(token: user.accessToken.tokenString, key: "GoogleHomeSDKToken")
    }
    
    /// Keychainに保存
    private func saveToKeychain(token: String, key: String) async {
        let data = token.data(using: .utf8)!
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
        ]
        
        // 既存のアイテムを削除
        SecItemDelete(query as CFDictionary)
        
        // 新しいアイテムを追加
        let status = SecItemAdd(query as CFDictionary, nil)
        
        if status == errSecSuccess {
            print("✅ Token saved to keychain")
        } else {
            print("❌ Failed to save token to keychain: \(status)")
        }
    }
    
    /// 認証状態を確認
    func checkAuthenticationStatus() -> Bool {
        return GIDSignIn.sharedInstance.currentUser != nil
    }
    
    /// Google Sign-Inを開始
    func initiateSignIn() async throws {
        let signInService = GoogleSignInService.shared
        try await signInService.signIn()
        
        // サインイン後に再設定
        configure()
    }
    
    /// Home SDK用の追加スコープをリクエスト
    /// 注意: Google Home APIs for iOSでは特別なスコープは不要
    /// 基本的なGoogle Sign-In認証のみで動作します
    func requestHomeSDKScopes() async throws {
        print("ℹ️ Google Home APIs for iOS does not require additional scopes")
        print("✅ Using existing Google Sign-In authentication")
        
        // 既存の認証で十分なので、設定を更新するだけ
        await configureAsync()
    }
    
    /// デバッグ情報を取得
    func getDebugInfo() -> String {
        var info = "Google Home SDK Bridge Debug Info:\n"
        info += "- Is Configured: \(isConfigured)\n"
        info += "- Has Google Sign-In User: \(GIDSignIn.sharedInstance.currentUser != nil)\n"
        
        if let user = GIDSignIn.sharedInstance.currentUser {
            info += "- User Email: \(user.profile?.email ?? "unknown")\n"
            info += "- Access Token: \(user.accessToken.tokenString.prefix(20))...\n"
            if let expirationDate = user.accessToken.expirationDate {
                info += "- Token Expiration: \(expirationDate)\n"
            }
            info += "- Has ID Token: \(user.idToken != nil)\n"
            info += "- User ID: \(user.userID ?? "unknown")\n"
        }
        
        // UserDefaultsの確認
        let defaults = UserDefaults.standard
        info += "\nUserDefaults Keys:\n"
        info += "- GoogleHomeAccessToken: \(defaults.object(forKey: "GoogleHomeAccessToken") != nil)\n"
        info += "- GoogleHomeAuthenticated: \(defaults.bool(forKey: "GoogleHomeAuthenticated"))\n"
        
        if let error = configurationError {
            info += "- Configuration Error: \(error)\n"
        }
        
        return info
    }
}

// MARK: - Errors
enum HomeSDKBridgeError: LocalizedError {
    case notSignedIn
    
    var errorDescription: String? {
        switch self {
        case .notSignedIn:
            return "サインインしていません"
        }
    }
}
