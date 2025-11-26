import Foundation

// MARK: - Google Auth Configuration
struct GoogleAuthConfig {
    static let shared = GoogleAuthConfig()
    
    // Google Cloud Project設定
    let clientId = "777529838280-lmhf537jlcm7hkmqe1toc789ppi35jr0.apps.googleusercontent.com"
    let redirectURI = "com.googleusercontent.apps.777529838280-lmhf537jlcm7hkmqe1toc789ppi35jr0:/oauth"
    
    // OAuth2 URLs
    let authURL = "https://accounts.google.com/o/oauth2/v2/auth"
    let tokenURL = "https://oauth2.googleapis.com/token"
    let revokeURL = "https://oauth2.googleapis.com/revoke"
    
    // Google Home APIs (2024年版) エンドポイント
    // 注: 実際のエンドポイントはSDK経由でアクセスされる
    // 現在はプレースホルダー（SDK未リリースのため）
    let homeAPIBaseURL = "https://googlehomeapis.googleapis.com/v1" // 仮のURL
    
    // 必要なスコープ
    let scopes = [
        "openid",                                              // OpenID Connect
        "https://www.googleapis.com/auth/userinfo.email",      // ユーザーメール取得
        "https://www.googleapis.com/auth/userinfo.profile",     // ユーザープロフィール取得
        "https://www.googleapis.com/auth/home.platform.selected.devices" // Google Home APIs - デバイスアクセス、管理、自動化
    ]
    
    // Google Home APIsスコープの説明
    // home.platform.selected.devices: 
    // - 家のデータにアクセス
    // - デバイスや自動化の参照、管理、操作
    // - 新しいデバイスをGoogleアカウントに接続

    
    // API設定
    let apiVersion = "v1"
    let supportedDeviceTypes = ["light", "switch", "curtain", "thermostat", "sensor"]
    
    private init() {}
    
    // MARK: - OAuth URL Generation
    func buildAuthURL() -> URL? {
        var components = URLComponents(string: authURL)
        components?.queryItems = [
            URLQueryItem(name: "client_id", value: clientId),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: scopes.joined(separator: " ")),
            URLQueryItem(name: "access_type", value: "offline"),
            URLQueryItem(name: "prompt", value: "consent"),
            URLQueryItem(name: "include_granted_scopes", value: "true")
        ]
        
        if let url = components?.url {
            print("🔗 Generated OAuth URL: \(url.absoluteString)")
        }
        
        return components?.url
    }
    
    // MARK: - Validation
    var isConfigured: Bool {
        return !clientId.isEmpty && 
               !clientId.contains("YOUR_CLIENT_ID") &&
               clientId.hasSuffix(".apps.googleusercontent.com")
    }
    
    var isValidConfiguration: Bool {
        // クライアントIDの形式チェック
        let clientIdComponents = clientId.split(separator: "-")
        guard clientIdComponents.count >= 2 else { return false }
        
        // リダイレクトURIの形式チェック
        guard redirectURI.hasPrefix("com.googleusercontent.apps.") else { return false }
        
        return true
    }
    
    // MARK: - API Information
    func getAPIInfo() -> String {
        return """
        📡 Google Home APIs (2024)
        - Device and Structure APIs: 750M+ デバイス対応
        - Commissioning API: Matter デバイス設定
        - Automation API: 自動化作成・管理
        - iOS SDK: ベータ版 (2024年後半)
        """
    }
    
    // MARK: - Debug Information
    func printDebugInfo() {
        print("""
        🔧 Google Auth Configuration:
        ========================================
        Client ID: \(clientId.prefix(30))...
        Redirect URI: \(redirectURI)
        API Base URL: \(homeAPIBaseURL)
        API Version: \(apiVersion)
        
        Scopes:
        \(scopes.map { "  - \($0)" }.joined(separator: "\n"))
        
        Validation:
        - Is Configured: \(isConfigured ? "✅" : "❌")
        - Valid Format: \(isValidConfiguration ? "✅" : "❌")
        
        Supported Device Types:
        \(supportedDeviceTypes.map { "  - \($0)" }.joined(separator: "\n"))
        ========================================
        """)
    }
    
    // MARK: - Error Messages
    func getConfigurationError() -> String? {
        if clientId.isEmpty || clientId.contains("YOUR_CLIENT_ID") {
            return "Client IDが設定されていません"
        }
        
        if !isValidConfiguration {
            return "設定フォーマットが無効です"
        }
        
        return nil
    }
}
