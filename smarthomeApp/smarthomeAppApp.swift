import SwiftUI
import GoogleHomeSDK
import GoogleSignIn

@main
struct smarthomeAppApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    init() {
        // Google Home SDK設定
        configureGoogleHomeSDK()
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .onAppear {
                    print("🏠 Smart Home App started")
                }
                .onOpenURL { url in
                    print("📱 SceneDelegate: onOpenURL called")
                    print("📱 SceneDelegate: URL: \(url.absoluteString)")
                    
                    // Google Sign-Inのコールバック処理
                    if GIDSignIn.sharedInstance.handle(url) {
                        print("✅ Google Sign-In handled URL")
                        return
                    }
                    
                    // OAuthコールバック処理
                    if url.scheme == "com.googleusercontent.apps.777529838280-lmhf537jlcm7hkmqe1toc789ppi35jr0" {
                        print("✅ SceneDelegate: OAuth callback detected")
                        NotificationCenter.default.post(
                            name: .oauthCallbackReceived,
                            object: url
                        )
                    }
                }
        }
    }
    
    private func configureGoogleHomeSDK() {
        // SDK設定の確認とログ出力
        print("🔧 Google Home SDK configuration started")
        
        // Google Home SDK の設定
        // App GroupsはSDKが内部的に必要とするため設定
        Home.configure {
            $0.sharedAppGroup = "group.com.tao.test.smarthomeApp"
        }
        
        print("🏠 Google Home SDK initialized with App Group")
        
        // Google Sign-In SDKの設定
        // Info.plistから直接Client IDを取得
        let clientId = "777529838280-lmhf537jlcm7hkmqe1toc789ppi35jr0.apps.googleusercontent.com"
        
        // スコープを含む設定を作成
        let config = GIDConfiguration(clientID: clientId)
        GIDSignIn.sharedInstance.configuration = config
        
        // 注: Google Sign-In SDKの新しいバージョンでは、スコープは
        // signInメソッドのパラメータとして渡す
        
        print("✅ Google Home SDK configured")
        print("✅ Google Sign-In SDK configured with client ID: \(clientId.prefix(30))...")
    }
}

// MARK: - App Delegate
class AppDelegate: NSObject, UIApplicationDelegate {
    
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        
        print("📱 App launched")
        
        // Google Cloud Console設定の確認
        print("🌐 Checking Google Cloud Console settings...")
        print("🌐 Bundle ID: \(Bundle.main.bundleIdentifier ?? "Unknown")")
        print("🌐 Client ID: 777529838280-lmhf537jlcm7hkmqe1toc789ppi35jr0.apps.googleusercontent.com")
        print("🌐 Make sure the Bundle ID matches in Google Cloud Console")
        
        return true
    }
    
    func application(_ app: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey : Any] = [:]) -> Bool {
        print("📱 AppDelegate: application(_:open:options:) called")
        print("📱 AppDelegate: URL received: \(url.absoluteString)")
        print("📱 AppDelegate: URL scheme: \(url.scheme ?? "nil")")
        print("📱 AppDelegate: Options: \(options)")
        
        // OAuth コールバック処理
        return handleOAuthCallback(url: url)
    }
    
    private func handleOAuthCallback(url: URL) -> Bool {
        print("📱 AppDelegate: Received URL: \(url)")
        print("📱 AppDelegate: URL scheme: \(url.scheme ?? "nil")")
        print("📱 AppDelegate: URL host: \(url.host ?? "nil")")
        print("📱 AppDelegate: URL path: \(url.path)")
        print("📱 AppDelegate: URL query: \(url.query ?? "nil")")
        
        // URL スキームの確認
        let expectedScheme = "com.googleusercontent.apps.777529838280-lmhf537jlcm7hkmqe1toc789ppi35jr0"
        guard url.scheme == expectedScheme else {
            print("❌ AppDelegate: Invalid URL scheme: \(url.scheme ?? "nil")")
            print("❌ AppDelegate: Expected: \(expectedScheme)")
            return false
        }
        
        print("✅ AppDelegate: URL scheme validated")
        
        // OAuth処理をNotificationで通知（AppConfig.swiftで定義された通知名を使用）
        print("📱 AppDelegate: Posting OAuth callback notification...")
        NotificationCenter.default.post(
            name: .oauthCallbackReceived,
            object: url
        )
        
        print("✅ AppDelegate: OAuth callback notification posted")
        return true
    }
}
