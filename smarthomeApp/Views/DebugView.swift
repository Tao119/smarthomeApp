import SwiftUI
import GoogleSignIn

struct DebugView: View {
    @State private var debugText = "デバッグ情報を読み込み中..."
    @State private var isLoading = false
    @StateObject private var tokenManager = GoogleTokenManager()
    @StateObject private var googleHomeService = GoogleHomeService()
    @StateObject private var signInService = GoogleSignInService.shared
    @State private var showAdvancedOptions = false
    @State private var useGoogleSignIn = true
    
    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    authenticationMethodSection
                    configurationSection
                    apiStatusSection
                    tokenStatusSection
                    apiTestSection
                    debugOutputSection
                }
                .padding()
            }
            .navigationTitle("Debug Info")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("更新") {
                        loadDebugInfo()
                    }
                }
            }
            .onAppear {
                loadDebugInfo()
            }
        }
    }
    
    // MARK: - Authentication Method Section
    private var authenticationMethodSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("認証方法")
                .font(.headline)
            
            VStack(spacing: 12) {
                // 認証方法の切り替え
                Picker("認証方法", selection: $useGoogleSignIn) {
                    Text("Google Sign-In (推奨)").tag(true)
                    Text("OAuth 2.0").tag(false)
                }
                .pickerStyle(.segmented)
                .onChange(of: useGoogleSignIn) { oldValue, newValue in
                    loadDebugInfo()
                }
                
                if useGoogleSignIn {
                    // Google Sign-In
                    VStack(spacing: 8) {
                        if signInService.isSignedIn {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("✅ サインイン済み")
                                    .foregroundColor(.green)
                                if let user = signInService.currentUser {
                                    Text(user.profile?.email ?? "unknown")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                            
                            Button("サインアウト") {
                                signInService.signOut()
                                loadDebugInfo()
                            }
                            .buttonStyle(.bordered)
                            .foregroundColor(.red)
                        } else {
                            Button("Google Sign-In") {
                                Task {
                                    await performGoogleSignIn()
                                }
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(isLoading)
                        }
                        
                        if let error = signInService.signInError {
                            Text(error.localizedDescription)
                                .font(.caption)
                                .foregroundColor(.red)
                        }
                        
                        // 追加スコープリクエストボタン
                        if signInService.isSignedIn {
                            Button("Home SDKスコープをリクエスト") {
                                Task {
                                    await requestHomeSDKScopes()
                                }
                            }
                            .buttonStyle(.bordered)
                            .font(.caption)
                        }
                    }
                } else {
                    // OAuth 2.0
                    VStack(spacing: 8) {
                        if tokenManager.isAuthenticated {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("✅ 認証済み")
                                    .foregroundColor(.green)
                                Text(tokenManager.userEmail ?? "unknown")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        } else {
                            Text("❌ 未認証")
                                .foregroundColor(.red)
                            Text("DeviceListViewから認証してください")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                
                // Google Home SDK Bridge状態
                let sdkBridge = GoogleHomeSDKBridge.shared
                configRow("SDK Bridge", sdkBridge.isConfigured ? "✅ 設定済み" : "❌ 未設定")
                if let error = sdkBridge.configurationError {
                    Text(error)
                        .font(.caption)
                        .foregroundColor(.red)
                }
            }
        }
        .padding()
        .background(.regularMaterial)
        .cornerRadius(12)
    }
    
    // MARK: - Configuration Section
    private var configurationSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("設定確認")
                .font(.headline)
            
            VStack(alignment: .leading, spacing: 8) {
                let config = GoogleAuthConfig.shared
                configRow("Client ID", String(config.clientId.prefix(30)) + "...")
                configRow("Base URL", config.homeAPIBaseURL)
                configRow("設定完了", config.isConfigured ? "✅" : "❌")
                configRow("API", "Google Home APIs (2024)")
                configRow("対応デバイス", "750M+ (Matter対応)")
            }
        }
        .padding()
        .background(.regularMaterial)
        .cornerRadius(12)
    }
    
    // MARK: - API Status Section
    private var apiStatusSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("API情報")
                .font(.headline)
            
            VStack(alignment: .leading, spacing: 8) {
                configRow("API種別", "Google Home APIs")
                configRow("SDK状態", "iOS SDK ベータ版")
                configRow("Matter対応", "✅ 完全対応")
                configRow("デバイス数", "\(googleHomeService.devices.count)")
                configRow("接続状態", googleHomeService.connectionStatus.displayName)
                
                if let error = googleHomeService.lastError {
                    VStack(alignment: .leading, spacing: 4) {
                        configRow("最終エラー", error.localizedDescription)
                            .foregroundColor(.red)
                        
                        // GRPCエラーの詳細を表示
                        if case .connectionFailed(let message) = error,
                           message.contains("io.grpc") {
                            Text("⚠️ gRPCエラー: 認証または設定に問題があります")
                                .font(.caption2)
                                .foregroundColor(.orange)
                        }
                    }
                }
            }
        }
        .padding()
        .background(.regularMaterial)
        .cornerRadius(12)
    }
    
    // MARK: - Token Status Section
    private var tokenStatusSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("認証状態詳細")
                .font(.headline)
            
            VStack(alignment: .leading, spacing: 8) {
                if useGoogleSignIn {
                    // Google Sign-In情報
                    configRow("Google Sign-In", signInService.isSignedIn ? "✅" : "❌")
                    if let user = signInService.currentUser {
                        configRow("ユーザー", user.profile?.email ?? "unknown")
                        configRow("アクセストークン", String(user.accessToken.tokenString.prefix(20)) + "...")
                        if let expirationDate = user.accessToken.expirationDate {
                            configRow("有効期限", dateFormatter.string(from: expirationDate))
                        } else {
                            configRow("有効期限", "不明")
                        }
                    }
                } else {
                    // OAuth 2.0情報
                    configRow("OAuth 認証", tokenManager.isAuthenticated ? "✅" : "❌")
                    configRow("アクセストークン", tokenManager.accessToken != nil ? "有り" : "無し")
                    configRow("リフレッシュトークン", tokenManager.refreshToken != nil ? "有り" : "無し")
                    configRow("ユーザーメール", tokenManager.userEmail ?? "未設定")
                    
                    if let expirationDate = tokenManager.expirationDate {
                        let isExpired = expirationDate < Date()
                        configRow("有効期限", 
                                 dateFormatter.string(from: expirationDate) + (isExpired ? " (期限切れ)" : ""))
                    }
                }
            }
            
            HStack {
                Button("トークン更新") {
                    if useGoogleSignIn {
                        Task {
                            if let user = signInService.currentUser {
                                do {
                                    try await user.refreshTokensIfNeeded()
                                } catch {
                                    print("❌ Token refresh failed: \(error)")
                                }
                            }
                        }
                    } else {
                        tokenManager.loadTokens()
                    }
                    loadDebugInfo()
                }
                .buttonStyle(.bordered)
                .font(.caption)
                
                Spacer()
                
                Button("認証リセット") {
                    resetAuthentication()
                }
                .buttonStyle(.bordered)
                .foregroundColor(.red)
                .font(.caption)
            }
        }
        .padding()
        .background(.regularMaterial)
        .cornerRadius(12)
    }
    
    // MARK: - API Test Section
    private var apiTestSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("API テスト")
                .font(.headline)
            
            VStack(spacing: 8) {
                Button("接続テスト") {
                    Task {
                        await testConnection()
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(isLoading || (!useGoogleSignIn && !tokenManager.isAuthenticated) || (useGoogleSignIn && !signInService.isSignedIn))
                
                Button("デバイス検索") {
                    Task {
                        await testDeviceDiscovery()
                    }
                }
                .buttonStyle(.bordered)
                .disabled(isLoading || !googleHomeService.isConnected)
                
                Button("SDK状態確認") {
                    testSDKStatus()
                }
                .buttonStyle(.bordered)
                .disabled(isLoading)
                
                Button("設定検証") {
                    validateConfiguration()
                }
                .buttonStyle(.bordered)
                .disabled(isLoading)
            }
            
            if isLoading {
                ProgressView("テスト中...")
                    .padding()
            }
        }
        .padding()
        .background(.regularMaterial)
        .cornerRadius(12)
    }
    
    // MARK: - Debug Output Section
    private var debugOutputSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("デバッグ出力")
                    .font(.headline)
                
                Spacer()
                
                Button("クリア") {
                    debugText = "ログをクリアしました\n"
                }
                .font(.caption)
            }
            
            ScrollView {
                Text(debugText)
                    .font(.caption)
                    .monospaced()
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(height: 300)
            .padding()
            .background(.gray.opacity(0.1))
            .cornerRadius(8)
        }
        .padding()
        .background(.regularMaterial)
        .cornerRadius(12)
    }
    
    // MARK: - Helper Views
    private func configRow(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title + ":")
                .font(.caption)
                .foregroundColor(.secondary)
            Text(value)
                .font(.caption)
                .textSelection(.enabled)
        }
    }
    
    // MARK: - Methods
    private func performGoogleSignIn() async {
        isLoading = true
        debugText += "\n\n🔐 Google Sign-In開始..."
        
        do {
            try await signInService.signIn()
            
            await MainActor.run {
                debugText += "\n✅ サインイン成功"
                if let user = signInService.currentUser {
                    debugText += "\n📧 ユーザー: \(user.profile?.email ?? "unknown")"
                    
                    // SDK Bridgeを再設定
                    GoogleHomeSDKBridge.shared.configure()
                }
                isLoading = false
                loadDebugInfo()
            }
        } catch {
            await MainActor.run {
                debugText += "\n❌ サインイン失敗: \(error)"
                isLoading = false
            }
        }
    }
    
    private func requestHomeSDKScopes() async {
        debugText += "\n\n🔑 Home SDKスコープをリクエスト..."
        
        do {
            try await GoogleHomeSDKBridge.shared.requestHomeSDKScopes()
            debugText += "\n✅ Home SDKスコープが承認されました"
            loadDebugInfo()
        } catch {
            debugText += "\n❌ スコープリクエスト失敗: \(error)"
        }
    }
    
    private func resetAuthentication() {
        if useGoogleSignIn {
            signInService.signOut()
        } else {
            tokenManager.clearTokens()
            AuthServiceBridge.shared.clearTokens()
        }
        
        debugText += "\n\n🔄 認証情報をリセットしました"
        debugText += "\n💡 再度ログインしてください"
        
        loadDebugInfo()
    }
    
    private func loadDebugInfo() {
        let config = GoogleAuthConfig.shared
        
        debugText = """
        📱 smarthome MVP Debug Information
        ================================
        
        🏠 Google Home APIs (2024年版)
        - SDK: iOS ベータ版
        - 対応デバイス: 750M+
        - Matter対応: ✅
        - 申請: 不要（ベータプログラム）
        
        🔧 設定状態:
        - Client ID: \(config.clientId.prefix(30))...
        - 設定完了: \(config.isConfigured ? "✅" : "❌")
        - 設定検証: \(config.isValidConfiguration ? "✅" : "❌")
        
        🔑 認証状態:
        """
        
        if useGoogleSignIn {
            debugText += """
            
        - 方法: Google Sign-In
        - サインイン済み: \(signInService.isSignedIn ? "✅" : "❌")
        - ユーザー: \(signInService.currentUser?.profile?.email ?? "未認証")
        """
        } else {
            debugText += """
            
        - 方法: OAuth 2.0
        - 認証済み: \(tokenManager.isAuthenticated ? "✅" : "❌")
        - ユーザー: \(tokenManager.userEmail ?? "未認証")
        """
        }
        
        debugText += """
        
        
        📡 接続状態:
        - ステータス: \(googleHomeService.connectionStatus.displayName)
        - デバイス数: \(googleHomeService.devices.count)
        
        ================================
        """
        
        // SDK Bridge情報を追加
        let bridgeInfo = GoogleHomeSDKBridge.shared.getDebugInfo()
        debugText += "\n\n" + bridgeInfo
    }
    
    // MARK: - Test Functions
    
    private func testConnection() async {
        isLoading = true
        debugText += "\n\n🔄 接続テスト開始..."
        
        let success = await googleHomeService.testConnection()
        
        await MainActor.run {
            debugText += "\n📊 接続結果: \(success ? "✅ 成功" : "❌ 失敗")"
            
            if let error = googleHomeService.lastError {
                debugText += "\n🔍 エラー: \(error.localizedDescription)"
            }
            
            if success {
                debugText += "\n✅ Google Home APIsとの接続を確認"
                debugText += "\n💡 デバイス検索を実行できます"
            } else {
                debugText += "\n⚠️ 接続に失敗しました"
                debugText += "\n💡 認証状態を確認してください"
            }
            
            isLoading = false
        }
    }
    
    private func testDeviceDiscovery() async {
        isLoading = true
        debugText += "\n\n🔍 デバイス検索開始..."
        
        do {
            let devices = try await googleHomeService.discoverMatterDevices()
            
            await MainActor.run {
                debugText += "\n✅ 検索完了"
                debugText += "\n📱 発見デバイス数: \(devices.count)"
                
                if devices.isEmpty {
                    debugText += "\n⚠️ デバイスが見つかりません"
                    debugText += "\n💡 確認事項:"
                    debugText += "\n  • Google Homeアプリでデバイス登録済みか"
                    debugText += "\n  • 同じGoogleアカウントか"
                    debugText += "\n  • Matter対応デバイスか"
                } else {
                    debugText += "\n📋 デバイス一覧:"
                    for device in devices {
                        debugText += "\n  • \(device.name) (\(device.type.displayName))"
                    }
                }
                
                isLoading = false
            }
        } catch {
            await MainActor.run {
                debugText += "\n❌ エラー: \(error.localizedDescription)"
                isLoading = false
            }
        }
    }
    
    private func testSDKStatus() {
        debugText += "\n\n🔧 SDK状態確認..."
        
        // SDKのデバッグ情報を出力
        googleHomeService.printSDKDebugInfo()
        
        // SDK状態を取得
        let sdkStatus = googleHomeService.getSDKStatus()
        
        debugText += "\n📊 SDK情報:"
        debugText += "\n  • 初期化: \(sdkStatus.isInitialized ? "✅" : "❌")"
        debugText += "\n  • 接続: \(sdkStatus.isConnected ? "✅" : "❌")"
        debugText += "\n  • 状態: \(sdkStatus.connectionStatus.displayName)"
        
        if let error = sdkStatus.lastError {
            debugText += "\n  • エラー: \(error)"
        }
    }
    
    private func validateConfiguration() {
        debugText += "\n\n🔍 設定検証..."
        
        let config = GoogleAuthConfig.shared
        
        if let error = config.getConfigurationError() {
            debugText += "\n❌ 設定エラー: \(error)"
        } else {
            debugText += "\n✅ 設定は正常です"
        }
        
        debugText += "\n\n" + googleHomeService.checkConfiguration()
    }
}

struct DebugView_Previews: PreviewProvider {
    static var previews: some View {
        DebugView()
    }
}
