import Foundation
import GoogleSignIn
import SwiftUI

/// Google Sign-In Service for Google Home SDK authentication
@MainActor
class GoogleSignInService: ObservableObject {
    static let shared = GoogleSignInService()
    
    @Published var currentUser: GIDGoogleUser?
    @Published var isSignedIn = false
    @Published var signInError: Error?
    
    private init() {
        // 既存のサインイン状態を復元
        restorePreviousSignIn()
    }
    
    /// 以前のサインイン状態を復元
    private func restorePreviousSignIn() {
        print("🔄 Restoring previous Google Sign-In...")
        
        if GIDSignIn.sharedInstance.hasPreviousSignIn() {
            GIDSignIn.sharedInstance.restorePreviousSignIn { [weak self] user, error in
                if let error = error {
                    print("❌ Failed to restore sign-in: \(error)")
                    self?.signInError = error
                } else if let user = user {
                    print("✅ Restored sign-in for: \(user.profile?.email ?? "unknown")")
                    self?.handleSignInSuccess(user: user)
                }
            }
        }
    }
    
    /// Google Sign-Inを実行
    func signIn() async throws {
        print("🔐 Starting Google Sign-In...")
        
        // ルートビューコントローラを取得
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootViewController = windowScene.windows.first?.rootViewController else {
            throw GoogleSignInError.noRootViewController
        }
        
        do {
            // Google Sign-Inを実行
            let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: rootViewController)
            
            print("✅ Google Sign-In successful: \(result.user.profile?.email ?? "unknown")")
            handleSignInSuccess(user: result.user)
            
        } catch {
            print("❌ Google Sign-In failed: \(error)")
            signInError = error
            throw error
        }
    }
    
    /// サインアウト
    func signOut() {
        print("🔓 Signing out from Google...")
        GIDSignIn.sharedInstance.signOut()
        
        currentUser = nil
        isSignedIn = false
        signInError = nil
        
        // OAuthトークンもクリア
        GoogleTokenManager().clearTokens()
        
        print("✅ Signed out successfully")
    }
    
    /// サインイン成功処理
    private func handleSignInSuccess(user: GIDGoogleUser) {
        currentUser = user
        isSignedIn = true
        signInError = nil
        
        // トークンをGoogleTokenManagerに保存（互換性のため）
        let tokenManager = GoogleTokenManager()
        
        // expirationDateが存在する場合のみexpiresInを計算
        let expiresIn: Int
        if let expirationDate = user.accessToken.expirationDate {
            expiresIn = Int(expirationDate.timeIntervalSinceNow)
        } else {
            expiresIn = 3600 // デフォルト1時間
        }
        
        tokenManager.saveTokens(
            accessToken: user.accessToken.tokenString,
            refreshToken: user.refreshToken.tokenString,
            expiresIn: expiresIn,
            userEmail: user.profile?.email
        )
        
        // ユーザー情報も保存
        if let profile = user.profile {
            UserDefaults.standard.set(profile.email, forKey: "userEmail")
            UserDefaults.standard.set(profile.name, forKey: "userName")
            if let imageUrl = profile.imageURL(withDimension: 200) {
                UserDefaults.standard.set(imageUrl.absoluteString, forKey: "userProfileImageUrl")
            }
        }
        
        // 通知を送信
        NotificationCenter.default.post(name: .googleSignInStatusChanged, object: nil)
        NotificationCenter.default.post(name: .googleTokenUpdated, object: nil)
    }
    
    /// スコープを追加してリクエスト
    func addScopes(_ scopes: [String]) async throws {
        guard let currentUser = currentUser else {
            throw GoogleSignInError.notSignedIn
        }
        
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootViewController = windowScene.windows.first?.rootViewController else {
            throw GoogleSignInError.noRootViewController
        }
        
        do {
            // addScopesはBool値を返さない、成功時は何も返さない
            try await currentUser.addScopes(scopes, presenting: rootViewController)
            print("✅ Additional scopes granted")
            // トークンを再取得
            try await currentUser.refreshTokensIfNeeded()
            handleSignInSuccess(user: currentUser)
        } catch {
            print("❌ Failed to add scopes: \(error)")
            throw error
        }
    }
}

// MARK: - Errors
enum GoogleSignInError: LocalizedError {
    case noRootViewController
    case notSignedIn
    
    var errorDescription: String? {
        switch self {
        case .noRootViewController:
            return "ルートビューコントローラが見つかりません"
        case .notSignedIn:
            return "サインインしていません"
        }
    }
}

// MARK: - Notifications
extension Notification.Name {
    static let googleSignInStatusChanged = Notification.Name("googleSignInStatusChanged")
}
