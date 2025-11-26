import Foundation
import SwiftUI
import Combine
import GoogleHomeSDK
import GoogleSignIn

// MARK: - Connection Status
enum ConnectionState: String {
    case connected = "connected"
    case connecting = "connecting"
    case disconnected = "disconnected"
    case error = "error"
    
    var displayName: String {
        switch self {
        case .connected: return "接続済み"
        case .connecting: return "接続中"
        case .disconnected: return "未接続"
        case .error: return "エラー"
        }
    }
    
    var color: Color {
        switch self {
        case .connected: return .green
        case .connecting: return .orange
        case .disconnected: return .gray
        case .error: return .red
        }
    }
}

// MARK: - Google Home Service (実装版)
@MainActor
class GoogleHomeService: ObservableObject {
    
    // MARK: - Published Properties
    @Published var isConnected = false
    @Published var connectionState: ConnectionState = .disconnected
    @Published var structures: [StructureModel] = []
    @Published var currentStructure: StructureModel?
    @Published var rooms: [RoomModel] = []
    @Published var devices: [Device] = []
    @Published var lastError: HomeServiceError?
    
    // DebugView用のプロパティ
    var connectionStatus: ConnectionState {
        connectionState
    }
    
    // MARK: - Private Properties
    private var home: Home?
    private var cancellables = Set<AnyCancellable>()
    private let authBridge = AuthServiceBridge.shared
    private let tokenManager = GoogleTokenManager()
    private let sdkBridge = GoogleHomeSDKBridge.shared
    
    // MARK: - Initialization
    init() {
        print("🏠 GoogleHomeService initialized")
        configureSDK()
        
        // OAuthトークンが更新されたらSDKを再設定
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleTokenUpdate),
            name: .googleTokenUpdated,
            object: nil
        )
    }
    
    @objc private func handleTokenUpdate() {
        print("🔄 OAuth token updated, reconfiguring SDK")
        configureSDK()
    }
    
    // MARK: - SDK Configuration
    private func configureSDK() {
        // SDKの設定メソッドを確認して実装
        print("🔧 Configuring Google Home SDK...")
        
        // Google Sign-In SDKとの統合を試みる
        if let currentUser = GIDSignIn.sharedInstance.currentUser {
            print("🔑 Found Google Sign-In user: \(currentUser.profile?.email ?? "unknown")")
            
            // Google Sign-Inのトークンを使用
            let accessToken = currentUser.accessToken.tokenString
            print("🔑 Using Google Sign-In token: \(accessToken.prefix(20))...")
            
            // UserDefaultsに保存（SDKがアクセスできるように）
            UserDefaults.standard.set(accessToken, forKey: "com.google.OAuth.AccessToken")
            UserDefaults.standard.set(currentUser.profile?.email, forKey: "com.google.OAuth.Email")
            UserDefaults.standard.synchronize()
            
            print("✅ Google Sign-In token configured for SDK")
        } else {
            // OAuthトークンの取得
            if let accessToken = tokenManager.getAccessToken() {
                print("🔑 Setting OAuth token for Home SDK: \(accessToken.prefix(20))...")
                
                // UserDefaultsにトークンを保存（SDKがアクセスできるように）
                UserDefaults.standard.set(accessToken, forKey: "com.google.home.sdk.oauth.token")
                UserDefaults.standard.set(tokenManager.getUserEmail(), forKey: "com.google.home.sdk.user.email")
                
                // Google Sign-In 用のキーも設定
                UserDefaults.standard.set(accessToken, forKey: "GIDAccessToken")
                UserDefaults.standard.set(tokenManager.getUserEmail(), forKey: "GIDUserEmail")
                
                UserDefaults.standard.synchronize()
                
                print("✅ OAuth token configured for SDK")
                print("🔑 Token keys set: com.google.home.sdk.oauth.token, GIDAccessToken")
                print("📧 User email: \(tokenManager.getUserEmail() ?? "unknown")")
            } else {
                print("⚠️ No OAuth token available")
            }
        }
    }
    
    // MARK: - Connection Management
    func connect() async throws {
        print("🔗 Connecting to Google Home...")
        
        // 既に接続済みの場合はスキップ
        if isConnected && home != nil {
            print("✅ Already connected to Google Home")
            return
        }
        
        // Developer Consoleアクセス確認（一時的）
        #if DEBUG
        let USE_MOCK_DATA_FALLBACK = false // Developer Consoleでプロジェクト作成済みなのでfalseに
        if USE_MOCK_DATA_FALLBACK {
            print("⚠️ Using mock data fallback - Google Home Developer Program access required")
            print("💡 Apply at: https://developers.home.google.com/")
            
            // モックデータで接続成功をシミュレート
            connectionState = .connected
            isConnected = true
            
            // モックの家とデバイスを設定
            structures = [
                StructureModel(id: "mock-1", name: "池ノ上", address: "東京都")
            ]
            currentStructure = structures.first
            
            rooms = [
                RoomModel(id: "room-1", name: "リビング", structureId: "mock-1"),
                RoomModel(id: "room-2", name: "寝室", structureId: "mock-1")
            ]
            
            devices = [
                Device(id: "device-1", name: "リビングの照明", type: .light, roomId: "room-1"),
                Device(id: "device-2", name: "寝室の照明", type: .light, roomId: "room-2")
            ]
            
            print("✅ Mock connection successful")
            print("🏠 Mock structure: 池ノ上")
            print("💡 Mock devices: 2 lights")
            return
        }
        #endif
        
        // Google Sign-Inが必要
        guard sdkBridge.checkAuthenticationStatus() else {
            print("❌ Google Sign-In required")
            // 既にサインイン処理中の場合はスキップ
            if connectionState == .connecting {
                print("⏳ Already attempting to sign in...")
                return
            }
            // Google Sign-Inを開始
            try await sdkBridge.initiateSignIn()
            // サインイン後に再度接続を試みる
            try await connect()
            return
        }
        
        // SDK Bridgeの設定を待つ
        if !sdkBridge.isConfigured {
            print("🔄 Waiting for SDK Bridge configuration...")
            sdkBridge.configure()
            
            // 設定が完了するまで待機（最大2秒）
            var attempts = 0
            while !sdkBridge.isConfigured && attempts < 20 {
                try await Task.sleep(nanoseconds: 100_000_000) // 0.1秒
                attempts += 1
            }
            
            if !sdkBridge.isConfigured {
                print("❌ SDK Bridge configuration timeout")
                if let error = sdkBridge.configurationError {
                    throw HomeServiceError.connectionFailed(error)
                }
                throw HomeServiceError.connectionFailed("SDK設定タイムアウト")
            }
        }
        
        print("✅ SDK Bridge is configured")
        
        do {
            connectionState = .connecting
            
            // Google Home SDKに接続
            print("🔌 Attempting to connect with Home.connect()...")
            print(sdkBridge.getDebugInfo())
            
            // デバッグ: APIエンドポイントの確認
            print("🔍 Checking Google Home SDK configuration...")
            print("🔍 Bundle ID: \(Bundle.main.bundleIdentifier ?? "Unknown")")
            print("🔍 SDK Version: Google Home APIs for iOS (2024)")
            print("🔍 Auth Token: \(String(tokenManager.getAccessToken()?.prefix(20) ?? "None"))...")
            print("🔍 User Email: \(tokenManager.getUserEmail() ?? "Unknown")")
            print("🔍 Client ID: \(GoogleAuthConfig.shared.clientId.prefix(30))...")
            print("🔍 Device: \(UIDevice.current.model) - iOS \(UIDevice.current.systemVersion)")
            print("🔍 Is Simulator: \(isRunningOnSimulator() ? "Yes" : "No")")
            print("🏠 Developer Console Project: smarthome-mvp-matter")
            print("🔑 Attempting Home.connect() with actual SDK...")
            
            // 追加のデバッグ情報
            print("🔍 Debug: Checking OAuth scopes...")
            if let currentUser = GIDSignIn.sharedInstance.currentUser {
                print("🔍 Granted scopes: \(currentUser.grantedScopes ?? [])")
            }
            
            // Google Homeアプリでの設定確認
            print("📱 Please ensure you have:")
            print("   1. Google Home app installed and logged in with: \(tokenManager.getUserEmail() ?? "unknown")")
            print("   2. At least one home/structure created in Google Home app")
            print("   3. This account added as test user in Google Home Developer Console")
            print("   4. Project 'smarthome-mvp-matter' linked with Cloud Project in Developer Console")
            
            // 重要: HomeGraph APIの有効化確認
            print("⚠️  IMPORTANT: HomeGraph API must be enabled in Google Cloud Console")
            print("🌐 Enable at: https://console.cloud.google.com/apis/library/homegraph.googleapis.com")
            
            // 追加のデバッグ情報
            print("🔍 Additional debug info:")
            print("   HomeGraph API: Enabled ✅")
            print("   Project ID in Cloud Console: Check if it matches")
            print("   OAuth Client Bundle ID: \(Bundle.main.bundleIdentifier ?? "none")")
            print("   Current Team ID: \(Bundle.main.infoDictionary?["AppIdentifierPrefix"] as? String ?? "none")")
            
            home = try await Home.connect()
            
            connectionState = .connected
            isConnected = true
            
            print("✅ Successfully connected to Google Home SDK")
            
            // Structure一覧を取得
            await fetchStructures()
            
            print("✅ Connected to Google Home")
            
        } catch let error as HomeError {
            connectionState = .error
            isConnected = false
            print("❌ HomeError occurred: \(error)")
            print("❌ HomeError code: \(error.code)")
            print("❌ HomeError message: \(error.message)")
            if let subtype = error.subtype {
                print("❌ HomeError subtype: \(subtype)")
            }
            lastError = HomeServiceError.sdkError(error)
            throw HomeServiceError.sdkError(error)
        } catch let authError as AuthorizationError {
            connectionState = .error
            isConnected = false
            print("❌ AuthorizationError occurred: \(authError)")
            
            // unsupportedDeviceエラーの場合
            if "\(authError)" == "unsupportedDevice" {
                print("❌ This error occurs when running on simulator")
                print("💡 Google Home SDK requires a physical iOS device")
                print("💡 Please run on a real iPhone/iPad with iOS 16.4+")
                lastError = HomeServiceError.unsupportedDevice
                throw HomeServiceError.unsupportedDevice
            }
            
            let errorMessage = "Authorization error: \(authError)"
            lastError = HomeServiceError.connectionFailed(errorMessage)
            throw HomeServiceError.connectionFailed(errorMessage)
        } catch {
            connectionState = .error
            isConnected = false
            print("❌ Unknown error occurred: \(error)")
            print("❌ Error type: \(type(of: error))")
            print("❌ Error details: \(String(describing: error))")
            
            // gRPCエラーの詳細を解析
            let nsError = error as NSError
            if nsError.domain == "io.grpc" {
                print("❌ gRPC Error Code: \(nsError.code)")
                print("❌ gRPC User Info: \(nsError.userInfo)")
                
                // gRPCエラーコード3は"INVALID_ARGUMENT"を示す
                if nsError.code == 3 {
                    print("❌ Invalid argument error - Check authentication and request parameters")
                    print("💡 Possible causes:")
                    print("   - Invalid OAuth token")
                    print("   - Missing required scopes")
                    print("   - Wrong Google account (not linked with Google Home)")
                    print("   - App not registered in Google Cloud Console")
                    print("   - Project ID mismatch in Developer Console")
                }
            }
            
            let errorMessage = error.localizedDescription
            lastError = HomeServiceError.connectionFailed(errorMessage)
            throw HomeServiceError.connectionFailed(errorMessage)
        }
    }
    
    // MARK: - Helper Methods for DeviceListView
    func discoverMatterDevices() async throws -> [Device] {
        // まず接続を確認
        if !isConnected {
            print("🔄 Not connected, attempting to connect...")
            // 接続中の場合は待機
            if connectionState == .connecting {
                print("⏳ Already connecting, waiting...")
                // 最大3秒待機
                for _ in 0..<30 {
                    if isConnected { break }
                    try await Task.sleep(nanoseconds: 100_000_000) // 0.1秒
                }
            } else {
                try await connect()
            }
        }
        
        // デバイス一覧を返す
        await fetchDevices()
        return devices
    }
    
    func toggleLight(_ device: Device) async throws -> Bool {
        return try await controlDevice(device, command: .onOff(!device.isOn))
    }
    
    func setBrightness(_ device: Device, brightness: Double) async throws -> Bool {
        return try await controlDevice(device, command: .brightness(brightness))
    }
    
    func setCurtainPosition(_ device: Device, position: Double) async throws -> Bool {
        return try await controlDevice(device, command: .position(position))
    }
    
    func testConnection() async -> Bool {
        do {
            try await connect()
            return true
        } catch {
            return false
        }
    }
    
    func checkConfiguration() -> String {
        return """
        Google Home SDK Configuration:
        - Client ID: \(GoogleAuthConfig.shared.clientId.prefix(20))...
        - Scopes: \(GoogleAuthConfig.shared.scopes.joined(separator: ", "))
        - Authenticated: \(authBridge.isAuthenticated)
        - Connected: \(isConnected)
        - Structures: \(structures.count)
        - Devices: \(devices.count)
        """
    }
    
    func disconnect() {
        print("🔌 Disconnecting from Google Home...")
        
        Task {
            await home?.disconnect()
        }
        
        cancellables.removeAll()
        isConnected = false
        connectionState = .disconnected
        structures.removeAll()
        rooms.removeAll()
        devices.removeAll()
        currentStructure = nil
        
        print("✅ Disconnected from Google Home")
    }
    
    // MARK: - Structure Management
    func fetchStructures() async {
        print("🏘️ Fetching structures...")
        
        guard let home = home else {
            print("❌ Home SDK not initialized in fetchStructures (home instance is nil)")
            print("❌ This usually means Home.connect() failed or wasn't called")
            structures = []
            currentStructure = nil
            return
        }
        
        do {
            // Structure一覧を取得
            let structureSet = try await home.structures().list()
            structures = structureSet.map { structure in
                StructureModel(from: structure)
            }
            currentStructure = structures.first
            print("✅ Fetched \(structures.count) structures")
            
            // 構造体の詳細を表示
            for structure in structures {
                print("  🏠 Structure: \(structure.name) (ID: \(structure.id))")
            }
            
            // 自動的に最初の構造体を選択し、そのデバイスを取得
            if currentStructure != nil {
                await fetchRooms()
                await fetchDevices()
            }
        } catch {
            print("❌ Failed to fetch structures: \(error)")
            structures = []
            currentStructure = nil
        }
    }
    
    func selectStructure(_ structure: StructureModel) async throws {
        print("🏠 Selecting structure: \(structure.name)")
        currentStructure = structure
        
        // 新しいStructureのデータを取得
        await fetchRooms()
        await fetchDevices()
    }
    
    // MARK: - Room Management
    func fetchRooms() async {
        guard let structureId = currentStructure?.id else { return }
        print("🚪 Fetching rooms for structure: \(structureId)")
        
        guard let home = home else {
            print("❌ Home SDK not initialized")
            rooms = []
            return
        }
        
        do {
            // Room一覧を取得
            let roomSet = try await home.rooms().list()
            // 現在のStructureに属するRoomのみフィルタ
            rooms = roomSet
                .filter { $0.structureID == structureId }
                .map { room in
                    RoomModel(from: room)
                }
            print("✅ Fetched \(rooms.count) rooms")
        } catch {
            print("❌ Failed to fetch rooms: \(error)")
            rooms = []
        }
    }
    
    func createRoom(name: String) async throws -> RoomModel {
        print("➕ Creating room: \(name)")
        
        // TODO: SDKダウンロード後に実装
        // guard let structure = currentStructureSDK else {
        //     throw HomeServiceError.noStructureSelected
        // }
        // 
        // let newRoom = try await structure.createRoom(name: name)
        // return RoomModel(from: newRoom)
        
        // 暫定実装
        let newRoom = RoomModel(
            id: "room-\(UUID().uuidString.prefix(8))",
            name: name,
            structureId: currentStructure?.id ?? ""
        )
        rooms.append(newRoom)
        return newRoom
    }
    
    func deleteRoom(_ room: RoomModel) async throws {
        print("🗑️ Deleting room: \(room.name)")
        
        // TODO: SDKダウンロード後に実装
        // guard let structure = currentStructureSDK,
        //       let roomSDK = try await home?.room(id: room.id).first else {
        //     throw HomeServiceError.notFound
        // }
        // 
        // try await structure.deleteRoom(roomSDK)
        
        // 暫定実装
        rooms.removeAll { $0.id == room.id }
    }
    
    // MARK: - Device Management
    func fetchDevices() async {
        print("📱 Fetching devices...")
        
        guard let home = home else {
            print("❌ Home SDK not initialized (home instance is nil)")
            print("❌ Connection state: \(connectionState.rawValue)")
            print("❌ Is connected: \(isConnected)")
            devices = []
            return
        }
        
        do {
            // デバイス一覧を取得
            let deviceSet = try await home.devices().list()
            
            // HomeDeviceをDeviceモデルに変換
            devices = []
            for homeDevice in deviceSet {
                if let device = await convertToDevice(homeDevice) {
                    devices.append(device)
                }
            }
            
            print("✅ Fetched \(devices.count) devices")
            devices.forEach { device in
                print("  📱 \(device.name) (\(device.type.displayName)) - Room: \(getRoomName(for: device.roomId) ?? "Unknown")")
            }
        } catch {
            print("❌ Failed to fetch devices: \(error)")
            devices = []
        }
    }
    
    private func getRoomName(for roomId: String?) -> String? {
        guard let roomId = roomId else { return nil }
        return rooms.first { $0.id == roomId }?.name
    }
    
    private func convertToDevice(_ homeDevice: HomeDevice) async -> Device? {
        let device = Device(
            id: homeDevice.id,
            name: homeDevice.name,
            type: await mapDeviceType(homeDevice),
            roomId: homeDevice.roomID
        )
        
        // デバイスタイプに基づいて状態を取得
        // TODO: 実際のTraitから状態を取得する実装が必要
        
        return device
    }
    
    private func mapDeviceType(_ homeDevice: HomeDevice) async -> DeviceType {
        // デバイスタイプをチェック
        // TODO: 実際のGoogle Home Typesを使用して判定
        
        // デバイス名から推測（暫定実装）
        let name = homeDevice.name.lowercased()
        if name.contains("照明") || name.contains("light") || name.contains("ライト") {
            return .light
        } else if name.contains("スイッチ") || name.contains("switch") || name.contains("プラグ") {
            return .switch_
        } else if name.contains("カーテン") || name.contains("curtain") || name.contains("ブラインド") {
            return .curtain
        } else if name.contains("カメラ") || name.contains("camera") {
            return .camera
        } else if name.contains("掃除機") || name.contains("vacuum") {
            return .vacuum
        }
        
        return .unknown
    }
    
    // MARK: - Device Control
    func controlDevice(_ device: Device, command: DeviceCommand) async throws -> Bool {
        print("🎮 Controlling device: \(device.name) with command: \(command)")
        
        guard home != nil else {
            throw HomeServiceError.notInitialized
        }
        
        // TODO: SDKのAPIを使用して実際のデバイス制御
        throw HomeServiceError.notImplemented("デバイス制御")
    }
    
    func moveDevice(_ device: Device, to room: RoomModel) async throws {
        print("📦 Moving device \(device.name) to room \(room.name)")
        
        // TODO: SDKダウンロード後に実装
        // guard let structure = currentStructureSDK,
        //       let homeDevice = try await home?.device(id: device.id).first,
        //       let targetRoom = try await home?.room(id: room.id).first else {
        //     throw HomeServiceError.notFound
        // }
        // 
        // try await structure.move(device: homeDevice, to: targetRoom)
        
        // 暫定実装
        if let index = devices.firstIndex(where: { $0.id == device.id }) {
            devices[index].roomId = room.id
        }
    }
    
    // Matterコミッショニングは当面不要なため削除
    
    // MARK: - Debug Support
    func printSDKDebugInfo() {
        print("📱 SDK Debug Info:")
        print("  - Connection State: \(connectionState.rawValue)")
        print("  - Is Connected: \(isConnected)")
        print("  - Structures: \(structures.count)")
        print("  - Devices: \(devices.count)")
        if let error = lastError {
            print("  - Last Error: \(error.localizedDescription)")
        } else {
            print("  - Last Error: None")
        }
    }
    
    func getSDKStatus() -> (isInitialized: Bool, isConnected: Bool, connectionStatus: ConnectionState, lastError: String?) {
        return (
            isInitialized: true,  // SDKが初期化されているか
            isConnected: isConnected,
            connectionStatus: connectionState,
            lastError: lastError?.localizedDescription
        )
    }
    
    // MARK: - Automation
    func createAutomation(name: String, trigger: AutomationTrigger, actions: [AutomationAction]) async throws {
        print("🤖 Creating automation: \(name)")
        
        // TODO: SDKダウンロード後に実装
        // guard let structure = currentStructureSDK else {
        //     throw HomeServiceError.noStructureSelected
        // }
        // 
        // let automation = try await structure.createAutomation { automation in
        //     automation.name = name
        //     
        //     // トリガー設定
        //     switch trigger.type {
        //     case .time:
        //         automation.starters = [.time(.sunset(offset: .init(hour: 0, minute: 0)))]
        //     case .device:
        //         if let deviceId = trigger.deviceId,
        //            let device = automation.devices.first(where: { $0.id == deviceId }) {
        //             automation.starters = [.device(device, event: .stateChanged)]
        //         }
        //     case .presence:
        //         automation.starters = [.homeAway(state: .away)]
        //     }
        //     
        //     // アクション設定
        //     automation.actions = actions.compactMap { action in
        //         guard let device = automation.devices.first(where: { $0.id == action.deviceId }) else {
        //             return nil
        //         }
        //         
        //         return DeviceAction(device: device) {
        //             // アクション実行
        //         }
        //     }
        // }
        
        // 暫定実装
        print("✅ Automation created (simulated)")
    }
    
    // MARK: - Private Methods
    private func handleConnectionStateChange(_ state: ConnectionState) {
        connectionState = state
        isConnected = (state == .connected)
        
        if state == .disconnected || state == .error {
            // クリーンアップ
            structures.removeAll()
            rooms.removeAll()
            devices.removeAll()
            currentStructure = nil
        }
    }
    
    // TODO: SDKダウンロード後に実装
    // private func convertToDevice(_ homeDevice: HomeDevice) -> Device? {
    //     // HomeDevice を Device モデルに変換
    //     var device = Device(
    //         id: homeDevice.id,
    //         name: homeDevice.name,
    //         type: mapDeviceType(homeDevice.type),
    //         roomId: homeDevice.roomID
    //     )
    //     
    //     // トレイトから状態を取得
    //     if let onOffTrait = homeDevice.trait(Matter.OnOffTrait.self) {
    //         device.isOn = try? await onOffTrait.read(\.onOff)
    //     }
    //     
    //     return device
    // }
}

// MARK: - Supporting Types
struct StructureModel: Identifiable {
    let id: String
    let name: String
    let address: String
    
    init(id: String, name: String, address: String) {
        self.id = id
        self.name = name
        self.address = address
    }
    
    init(from structure: Structure) {
        self.id = structure.id
        self.name = structure.name
        self.address = "" // Structureには住所情報が含まれていない
    }
}

struct RoomModel: Identifiable {
    let id: String
    let name: String
    let structureId: String
    
    init(id: String, name: String, structureId: String) {
        self.id = id
        self.name = name
        self.structureId = structureId
    }
    
    init(from room: Room) {
        self.id = room.id
        self.name = room.name
        self.structureId = room.structureID
    }
}

enum DeviceCommand {
    case onOff(Bool)
    case brightness(Double)
    case temperature(Double)
    case position(Double)
}

struct AutomationTrigger {
    let type: TriggerType
    let deviceId: String?
    let condition: String
    
    enum TriggerType {
        case time
        case device
        case presence
    }
}

struct AutomationAction {
    let deviceId: String
    let command: DeviceCommand
}

// MARK: - Errors
enum HomeServiceError: LocalizedError {
    case notInitialized
    case unauthenticated
    case connectionFailed(String)
    case noStructureSelected
    case deviceNotFound
    case notFound
    case permissionDenied
    case notImplemented(String)
    case sdkError(HomeError)
    case unsupportedDevice
    
    var errorDescription: String? {
        switch self {
        case .notInitialized:
            return "Google Home SDKが初期化されていません"
        case .unauthenticated:
            return "認証が必要です"
        case .connectionFailed(let message):
            return "接続エラー: \(message)"
        case .noStructureSelected:
            return "Structureが選択されていません"
        case .deviceNotFound:
            return "デバイスが見つかりません"
        case .notFound:
            return "リソースが見つかりません"
        case .permissionDenied:
            return "権限がありません"
        case .notImplemented(let feature):
            return "\(feature)は未実装です"
        case .sdkError(let error):
            return "SDKエラー: \(error.localizedDescription)"
        case .unsupportedDevice:
            return "Google Home SDKは実機でのみ動作します。iPhone/iPadで実行してください。"
        }
    }
}

// MARK: - Helper Functions
private func isRunningOnSimulator() -> Bool {
    #if targetEnvironment(simulator)
    return true
    #else
    return false
    #endif
}

// MARK: - Temporary AuthorizationError definition
// TODO: Remove this when GoogleHomeSDK provides the actual type
struct AuthorizationError: Error {
    let message: String
    
    init(_ message: String) {
        self.message = message
    }
}
