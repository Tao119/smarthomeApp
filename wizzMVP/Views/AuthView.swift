import SwiftUI
import GoogleSignIn

// MARK: - Authentication View (Fixed)
struct AuthView: View {
    @StateObject private var oauthService = GoogleOAuthService()
    @StateObject private var tokenManager = GoogleTokenManager()
    @StateObject private var googleSignInService = GoogleSignInService.shared
    @State private var showAlert = false
    @State private var alertMessage = ""
    @State private var showManualInput = false
    @State private var showSetupInstructions = false
    @State private var manualCode = ""
    
    let onAuthSuccess: () -> Void
    
    var body: some View {
        NavigationView {
            VStack(spacing: 30) {
                // Logo & Title
                headerView
                
                // Auth Status
                statusView
                
                // Auth Button
                authButtonView
                
                // Instructions
                instructionsView
                
                Spacer()
                
                // Skip Button (for testing)
                skipButtonView
            }
            .padding()
            .navigationTitle("認証")
            .navigationBarTitleDisplayMode(.inline)
        }
        .alert("認証情報", isPresented: $showAlert) {
            Button("コピー") {
                UIPasteboard.general.string = alertMessage
            }
            Button("OK", role: .cancel) { }
        } message: {
            Text(alertMessage)
        }
        .sheet(isPresented: $showManualInput) {
            manualInputSheet
        }
        .sheet(isPresented: $showSetupInstructions) {
            setupInstructionsSheet
        }
        .onAppear {
            // トークンが既にある場合は自動で進む
            if tokenManager.isAuthenticated {
                onAuthSuccess()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .googleTokenUpdated)) { _ in
            // Google Sign-In完了後、トークンを再読み込み
            tokenManager.loadTokens()
            if tokenManager.isAuthenticated {
                onAuthSuccess()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .oauthCallbackReceived)) { notification in
            print("📡 AuthView: Received OAuth callback notification")
            if let url = notification.object as? URL {
                print("📡 AuthView: Processing callback URL: \(url)")
                handleCallback(url: url)
            } else {
                print("❌ AuthView: Invalid notification object")
            }
        }
    }
    
    // MARK: - Header View
    private var headerView: some View {
        VStack(spacing: 16) {
            Image(systemName: "house.fill")
                .font(.system(size: 80))
                .foregroundColor(.blue)
            
            Text("smarthome MVP")
                .font(.largeTitle)
                .fontWeight(.bold)
            
            Text("Google Home APIs 2024")
                .font(.headline)
                .foregroundColor(.secondary)
        }
    }
    
    // MARK: - Status View
    private var statusView: some View {
        VStack(spacing: 8) {
            HStack {
                Circle()
                    .fill(tokenManager.isAuthenticated ? .green : .orange)
                    .frame(width: 12, height: 12)
                
                Text(tokenManager.isAuthenticated ? "基本認証済み" : "認証準備中")
                    .font(.headline)
                    .foregroundColor(tokenManager.isAuthenticated ? .green : .orange)
                
                Spacer()
            }
            
            // エラーメッセージ表示
            if let errorMessage = oauthService.errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundColor(.red)
                    .multilineTextAlignment(.leading)
            }
            
            // ユーザー情報表示
            if let userEmail = tokenManager.userEmail {
                HStack {
                    Image(systemName: "person.circle.fill")
                        .foregroundColor(.blue)
                    Text(userEmail)
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Spacer()
                }
            }
            
            // ステータス説明
            if tokenManager.isAuthenticated {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                        Text("ユーザー情報: 取得済み")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                    HStack {
                        Image(systemName: "house.circle.fill")
                            .foregroundColor(.orange)
                        Text("Google Home APIs: iOS SDKベータ待ち")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                }
            } else {
                HStack {
                    Image(systemName: "info.circle")
                        .foregroundColor(.blue)
                    Text("認証が必要です")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Spacer()
                }
            }
        }
        .padding()
        .background(.regularMaterial)
        .cornerRadius(12)
    }
    
    // MARK: - Auth Button View
    private var authButtonView: some View {
        VStack(spacing: 16) {
            if tokenManager.isAuthenticated {
                // 認証済みの場合
                authenticatedButtons
            } else {
                // 未認証の場合
                unauthenticatedButtons
            }
        }
    }
    
    private var authenticatedButtons: some View {
        VStack(spacing: 12) {
            Button("デバイス一覧へ") {
                onAuthSuccess()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            
            HStack(spacing: 12) {
                Button("ログアウト") {
                    oauthService.logout()
                    tokenManager.loadTokens()
                }
                .buttonStyle(.bordered)
                
                Button("セットアップ手順") {
                    showSetupInstructions = true
                }
                .buttonStyle(.bordered)
            }
            
            Button("デバッグ情報") {
                tokenManager.printDebugInfo()
                oauthService.printDebugInfo()
            }
            .buttonStyle(.bordered)
            .font(.caption)
        }
    }
    
    private var unauthenticatedButtons: some View {
        VStack(spacing: 12) {
            // Google Sign-Inボタン（推奨）
            Button(action: {
                Task {
                    do {
                        try await googleSignInService.signIn()
                    } catch {
                        oauthService.errorMessage = error.localizedDescription
                    }
                }
            }) {
                HStack(spacing: 12) {
                    Image(systemName: "g.circle.fill")
                        .font(.title2)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Google Sign-In SDK")
                            .font(.headline)
                        Text("推奨: SDKを使用した認証")
                            .font(.caption)
                            .opacity(0.8)
                    }
                    
                    Spacer()
                    
                    if oauthService.isLoading {
                        ProgressView()
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: "arrow.forward.circle.fill")
                    }
                }
                .padding()
                .frame(maxWidth: .infinity)
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(12)
            }
            .disabled(oauthService.isLoading)
            
            Text("または")
                .font(.caption)
                .foregroundColor(.secondary)
            
            // OAuth 2.0ボタン（代替）
            Button(action: {
                startGoogleAuthExternal()
            }) {
                HStack(spacing: 12) {
                    Image(systemName: "globe")
                        .font(.title2)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("基本認証を開始")
                            .font(.headline)
                        Text("ユーザー情報の取得")
                            .font(.caption)
                            .opacity(0.8)
                    }
                    
                    Spacer()
                    
                    if oauthService.isLoading {
                        ProgressView()
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: "arrow.up.right")
                    }
                }
                .padding()
                .frame(maxWidth: .infinity)
                .background(.orange)
                .foregroundColor(.white)
                .cornerRadius(12)
            }
            .disabled(oauthService.isLoading)
            
            HStack(spacing: 8) {
                Button("認証コード入力") {
                    showManualInput = true
                }
                .buttonStyle(.bordered)
                .font(.caption)
                
                Button("セットアップ手順") {
                    showSetupInstructions = true
                }
                .buttonStyle(.bordered)
                .font(.caption)
            }
        }
    }
    
    // MARK: - Setup Instructions Sheet
    private var setupInstructionsSheet: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    setupInstructionsContent
                }
                .padding()
            }
            .navigationTitle("セットアップ手順")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("閉じる") {
                        showSetupInstructions = false
                    }
                }
            }
        }
    }
    
    private var setupInstructionsContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Google Cloud Console設定")
                .font(.headline)
            
            Text(getSetupInstructions())
                .font(.caption)
                .textSelection(.enabled)
            
            Divider()
            
            Text("現在の状況")
                .font(.headline)
            
            VStack(alignment: .leading, spacing: 8) {
                statusRow("✅", "Google Cloud Projectの作成", "完了")
                statusRow("✅", "OAuth 2.0 Clientの設定", "完了")
                statusRow("✅", "基本認証スコープ", "完了")
                statusRow("🔄", "Google Home APIs有効化", "SDK待機中")
                statusRow("⏳", "iOS SDKベータ版", "2024年後半")
                statusRow("⏳", "Matterデバイス制御", "SDKリリース後")
            }
            
            Divider()
            
            Text("次のステップ")
                .font(.headline)
            
            Text("""
            1. 基本認証でユーザー情報取得を確認
            2. Google Home APIs iOS SDKのリリースを待機
            3. SDK統合後、Matterデバイスとの接続
            4. 750M+のデバイスにアクセス可能
            
            現在はUI/UXの確認と基本設計の検証が可能です。
            """)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
    
    private func statusRow(_ icon: String, _ title: String, _ status: String) -> some View {
        HStack {
            Text(icon)
                .frame(width: 20)
            Text(title)
                .font(.caption)
            Spacer()
            Text(status)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
    
    // MARK: - Setup Instructions Method
    private func getSetupInstructions() -> String {
        return """
        Google Home APIs 設定手順:
        
        1. Google Cloud Console (https://console.cloud.google.com/)
        2. APIs & Services > Library
        3. 「HomeGraph API」を有効化（互換性のため）
        4. OAuth同意画面でスコープを設定
        5. Google Home Developer (https://developers.home.google.com/)
        6. iOS SDKベータ版のリリースを待機
        
        必要な設定:
        - Client ID: \(GoogleAuthConfig.shared.clientId.prefix(30))...
        - Redirect URI: \(GoogleAuthConfig.shared.redirectURI)
        - Scopes: \(GoogleAuthConfig.shared.scopes.joined(separator: ", "))
        
        注意: Google Home APIsはiOS SDKがベータ版のため、現在は基本設計の検証段階です。
        """
    }
    
    // MARK: - Manual Input Sheet
    private var manualInputSheet: some View {
        NavigationView {
            VStack(spacing: 20) {
                Text("認証コード入力")
                    .font(.headline)
                
                Text("ブラウザで認証後に表示されたコードを入力してください")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                
                TextField("認証コード", text: $manualCode)
                    .textFieldStyle(.roundedBorder)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                
                Button("認証実行") {
                    if !manualCode.isEmpty {
                        processManualCode(manualCode)
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(manualCode.isEmpty)
                
                Spacer()
            }
            .padding()
            .navigationTitle("手動認証")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("キャンセル") {
                        showManualInput = false
                        manualCode = ""
                    }
                }
            }
        }
    }
    
    // MARK: - Instructions View
    private var instructionsView: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("認証手順")
                .font(.headline)
            
            VStack(alignment: .leading, spacing: 8) {
                instructionRow(number: "1", text: "「基本認証を開始」をタップ")
                instructionRow(number: "2", text: "外部ブラウザで認証を完了")
                instructionRow(number: "3", text: "ユーザー情報取得を確認")
                instructionRow(number: "4", text: "セットアップ手順でAPI設定")
            }
        }
        .padding()
        .background(.regularMaterial)
        .cornerRadius(12)
    }
    
    private func instructionRow(number: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(number)
                .font(.caption)
                .fontWeight(.bold)
                .frame(width: 20, height: 20)
                .background(.blue)
                .foregroundColor(.white)
                .cornerRadius(10)
            
            Text(text)
                .font(.caption)
                .foregroundColor(.secondary)
            
            Spacer()
        }
    }
    
    // MARK: - Skip Button (for testing)
    private var skipButtonView: some View {
        VStack(spacing: 8) {
            Button("スキップ (テスト用)") {
                onAuthSuccess()
            }
            .font(.caption)
            .foregroundColor(.secondary)
            
            Text("実際の認証なしでモックデータを使用")
                .font(.caption2)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
    }
    
    // MARK: - Methods
    private func startGoogleAuthExternal() {
        print("🔑 Starting basic Google Auth...")
        
        guard let url = oauthService.startAuthFlow() else {
            print("❌ Failed to generate auth URL")
            return
        }
        
        print("✅ Auth URL generated, opening in external browser")
        print("🔗 URL: \(url.absoluteString)")
        
        // iOSアプリから外部ブラウザで開く
        UIApplication.shared.open(url)
        
        // URLをアラートで表示（デバッグ用）
        alertMessage = """
        基本認証URL:
        \(url.absoluteString)
        
        外部ブラウザで開いて認証を完了してください。
        ユーザー情報の取得のみ行います。
        """
        showAlert = true
    }
    
    private func processManualCode(_ code: String) {
        print("🔧 Processing manual code: \(code)")
        
        alertMessage = "手動コード処理は次のステップで実装予定です。\nコード: \(code)"
        showAlert = true
        showManualInput = false
        manualCode = ""
    }
    
    private func handleCallback(url: URL) {
        print("📲 AuthView: Handling callback URL: \(url)")
        print("📲 AuthView: URL scheme: \(url.scheme ?? "nil")")
        print("📲 AuthView: URL host: \(url.host ?? "nil")")
        print("📲 AuthView: URL query: \(url.query ?? "nil")")
        
        Task {
            print("📲 AuthView: Starting OAuth callback processing...")
            let success = await oauthService.handleAuthCallback(url: url)
            print("📲 AuthView: OAuth callback result: \(success)")
            
            if success {
                print("📲 AuthView: Reloading tokens and calling success callback...")
                await MainActor.run {
                    // トークンの状態を再読み込み
                    tokenManager.loadTokens()
                    print("📲 AuthView: Token manager isAuthenticated: \(tokenManager.isAuthenticated)")
                    
                    // トークンの状態を再確認
                    print("📲 AuthView: Checking final authentication status...")
                    
                    // 少し遅延してからコールバックを実行
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        // 最新の認証状態を確認
                        if self.tokenManager.isAuthenticated {
                            print("📲 AuthView: Authentication successful, calling onAuthSuccess()")
                            self.onAuthSuccess()
                        } else {
                            print("❌ AuthView: Still not authenticated after delay")
                            // エラーメッセージを表示
                            self.oauthService.errorMessage = "認証は完了しましたが、トークンの保存に失敗しました"
                        }
                    }
                }
            } else {
                print("❌ AuthView: OAuth callback failed")
                await MainActor.run {
                    tokenManager.loadTokens() // 失敗しても一度リロード
                }
            }
        }
    }
}

// MARK: - Preview
struct AuthView_Previews: PreviewProvider {
    static var previews: some View {
        AuthView {
            print("Auth success!")
        }
    }
}
