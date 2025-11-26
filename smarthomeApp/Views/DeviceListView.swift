import SwiftUI

// MARK: - Device List View
struct DeviceListView: View {
    @StateObject private var googleHomeService = GoogleHomeService()
    @State private var devices: [Device] = []
    @State private var isLoading = false
    @State private var showConnectionTest = false
    @State private var showDebugView = false
    
    var body: some View {
        NavigationView {
            VStack {
                connectionStatusView
                
                if isLoading {
                    loadingView
                } else {
                    deviceList
                }
                
                Spacer()
            }
            .navigationTitle("Smart Home Devices")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button("更新") {
                            Task {
                                await loadDevices()
                            }
                        }
                        
                        Button("接続テスト") {
                            showConnectionTest = true
                        }
                        
                        Divider()
                        
                        Button("🔧 デバッグ画面") {
                            showDebugView = true
                        }
                        
                        Button("設定確認") {
                            showConfigurationAlert()
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .task {
                await loadDevices()
            }
            .alert("接続テスト", isPresented: $showConnectionTest) {
                Button("実行") {
                    Task {
                        await testConnection()
                    }
                }
                Button("キャンセル", role: .cancel) { }
            } message: {
                Text("Google Home APIsとの接続を確認します")
            }
            .sheet(isPresented: $showDebugView) {
                DebugView()
            }
        }
    }
    
    // MARK: - Connection Status View
    private var connectionStatusView: some View {
        VStack(spacing: 8) {
            HStack {
                Circle()
                    .fill(googleHomeService.isConnected ? .green : .red)
                    .frame(width: 10, height: 10)
                
                Text(googleHomeService.isConnected ? "Google Home APIs 接続中" : "Google Home APIs 未接続")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Spacer()
                
                // Connection Status Badge
                connectionStatusBadge
            }
            
            // Structure and Room Info
            if googleHomeService.structures.isEmpty {
                // 家が見つからない場合
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundColor(.orange)
                    Text("家が見つかりません")
                        .font(.caption)
                        .foregroundColor(.orange)
                    Spacer()
                    Button("再読み込み") {
                        Task {
                            await loadDevices()
                        }
                    }
                    .font(.caption2)
                    .buttonStyle(.borderless)
                    .foregroundColor(.blue)
                }
            } else if let structure = googleHomeService.currentStructure {
                // 家が見つかった場合
                VStack(spacing: 4) {
                    HStack {
                        Image(systemName: "house.fill")
                            .font(.caption)
                            .foregroundColor(.blue)
                        Text(structure.name)
                            .font(.caption)
                            .fontWeight(.medium)
                        
                        Spacer()
                        
                        Text("部屋数: \(googleHomeService.rooms.count)")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    
                    // 複数の家がある場合は選択可能に
                    if googleHomeService.structures.count > 1 {
                        HStack {
                            Text("家の数: \(googleHomeService.structures.count)")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                            Spacer()
                            Menu {
                                ForEach(googleHomeService.structures) { house in
                                    Button(house.name) {
                                        Task {
                                            try? await googleHomeService.selectStructure(house)
                                            await loadDevices()
                                        }
                                    }
                                }
                            } label: {
                                HStack(spacing: 2) {
                                    Text("切り替え")
                                    Image(systemName: "chevron.down")
                                }
                                .font(.caption2)
                                .foregroundColor(.blue)
                            }
                        }
                    }
                }
            }
            
            // Device Count and Status
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("デバイス数: \(devices.count)")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    
                    Text("Matter & Google Home対応")
                        .font(.caption2)
                        .foregroundColor(.green)
                }
                
                Spacer()
                
                Button("🔧 Debug") {
                    showDebugView = true
                }
                .font(.caption2)
                .padding(.horizontal, 8)
                .padding(.vertical, 2)
                .background(.blue.opacity(0.1))
                .foregroundColor(.blue)
                .cornerRadius(4)
            }
            
            // Error Message
            if let error = googleHomeService.lastError {
                HStack {
                    Text(error.localizedDescription)
                        .font(.caption2)
                        .foregroundColor(.red)
                        .lineLimit(2)
                    
                    Spacer()
                }
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(.regularMaterial)
        .cornerRadius(8)
        .padding(.horizontal)
    }
    
    private var connectionStatusBadge: some View {
        HStack(spacing: 4) {
            Image(systemName: connectionStatusIcon)
            Text(googleHomeService.connectionStatus.displayName)
        }
        .font(.caption)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(googleHomeService.connectionStatus.color.opacity(0.2))
        .foregroundColor(googleHomeService.connectionStatus.color)
        .cornerRadius(6)
    }
    
    private var connectionStatusIcon: String {
        switch googleHomeService.connectionStatus {
        case .connected:
            return "wifi"
        case .connecting:
            return "wifi.exclamationmark"
        case .disconnected:
            return "wifi.slash"
        case .error:
            return "exclamationmark.triangle"
        }
    }
    
    // MARK: - Loading View
    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.5)
            
            Text("デバイスを検索中...")
                .font(.headline)
                .foregroundColor(.secondary)
            
            Text("750M+ デバイス対応")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    // MARK: - Device List
    private var deviceList: some View {
        List {
            if devices.isEmpty {
                emptyStateView
            } else {
                ForEach(devices) { device in
                    DeviceRowView(
                        device: device,
                        googleHomeService: googleHomeService
                    ) { updatedDevice in
                        updateDevice(updatedDevice)
                    }
                }
            }
        }
        .listStyle(InsetGroupedListStyle())
        .refreshable {
            await loadDevices()
        }
    }
    
    // MARK: - Empty State
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            // シミュレーターエラーの場合
            if let error = googleHomeService.lastError,
               case .unsupportedDevice = error {
                Image(systemName: "iphone.slash")
                    .font(.system(size: 60))
                    .foregroundColor(.orange)
                
                VStack(spacing: 8) {
                    Text("実機での実行が必要")
                        .font(.headline)
                    
                    VStack(spacing: 4) {
                        Text("Google Home SDKはシミュレーターでは動作しません")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        Text("要件:")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .padding(.top, 8)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("• iPhone/iPad（実機）")
                            Text("• iOS 16.4以降")
                            Text("• Apple Developer Program登録")
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)
                    }
                }
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            } else {
                // 通常の空状態
                Image(systemName: "exclamationmark.icloud.fill")
                    .font(.system(size: 60))
                    .foregroundColor(.secondary)
                
                VStack(spacing: 8) {
                    Text("データ取得不可能")
                        .font(.headline)
                    
                    VStack(spacing: 4) {
                        Text("原因:")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("• Google Homeアプリでデバイス登録が必要")
                            Text("• 同じGoogleアカウントでログイン")
                            Text("• SDKの認証設定を確認")
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)
                    }
                }
                .multilineTextAlignment(.center)
                .padding(.horizontal)
                
                VStack(spacing: 8) {
                    Button("再検索") {
                        Task {
                            await loadDevices()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    

                    Button("詳細確認") {
                        showDebugView = true
                    }
                    .buttonStyle(.bordered)
                    .font(.caption)
                }
            }
        }
        .padding()
    }
    
    // MARK: - Methods
    private func loadDevices() async {
        print("📱 Loading devices...")
        isLoading = true
        
        do {
            let discoveredDevices = try await googleHomeService.discoverMatterDevices()
            await MainActor.run {
                devices = discoveredDevices
                isLoading = false
            }
            print("✅ Loaded \(discoveredDevices.count) devices")
        } catch {
            await MainActor.run {
                isLoading = false
                googleHomeService.lastError = HomeServiceError.connectionFailed(error.localizedDescription)
            }
            print("❌ Failed to load devices: \(error)")
        }
    }
    
    private func updateDevice(_ updatedDevice: Device) {
        if let index = devices.firstIndex(where: { $0.id == updatedDevice.id }) {
            devices[index] = updatedDevice
        }
    }
    
    private func testConnection() async {
        let success = await googleHomeService.testConnection()
        print("🔗 Connection test result: \(success)")
    }
    
    private func showConfigurationAlert() {
        let config = googleHomeService.checkConfiguration()
        print("📋 Configuration:\n\(config)")
    }
}

// MARK: - Device Row View
struct DeviceRowView: View {
    let device: Device
    let googleHomeService: GoogleHomeService
    let onDeviceUpdate: (Device) -> Void
    
    @State private var isControlling = false
    @State private var localDevice: Device
    
    init(device: Device, googleHomeService: GoogleHomeService, onDeviceUpdate: @escaping (Device) -> Void) {
        self.device = device
        self.googleHomeService = googleHomeService
        self.onDeviceUpdate = onDeviceUpdate
        self._localDevice = State(initialValue: device)
    }
    
    var body: some View {
        HStack(spacing: 16) {
            // Device Icon
            deviceIcon
            
            // Device Info
            VStack(alignment: .leading, spacing: 4) {
                Text(localDevice.name)
                    .font(.headline)
                
                HStack(spacing: 4) {
                    Text(localDevice.type.displayName)
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    if let roomId = localDevice.roomId,
                       let roomName = googleHomeService.rooms.first(where: { $0.id == roomId })?.name {
                        Text("•")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(roomName)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                if localDevice.googleHomeId != nil {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                            .font(.caption)
                        Text("Google Home 連携済み")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            
            Spacer()
            
            // Controls
            controlSection
        }
        .padding(.vertical, 8)
        .opacity(isControlling ? 0.6 : 1.0)
        .onChange(of: device) { oldValue, newValue in
            localDevice = newValue
        }
    }
    
    // MARK: - Device Icon
    private var deviceIcon: some View {
        ZStack {
            Circle()
                .fill(localDevice.type.color.opacity(0.2))
                .frame(width: 50, height: 50)
            
            Image(systemName: localDevice.type.icon)
                .font(.title2)
                .foregroundColor(localDevice.type.color)
                .symbolVariant(localDevice.isOn ? .fill : .none)
        }
    }
    
    // MARK: - Control Section
    private var controlSection: some View {
        VStack(spacing: 8) {
            switch localDevice.type {
            case .light:
                lightControls
            case .curtain:
                curtainControls
            case .thermostat:
                thermostatControls
            case .switch_:
                switchControls
            case .camera, .vacuum, .unknown:
                unsupportedControls
            }
        }
    }
    
    // MARK: - Light Controls
    private var lightControls: some View {
        VStack(spacing: 8) {
            // ON/OFF Toggle
            Button(action: {
                Task {
                    await toggleDevice()
                }
            }) {
                HStack(spacing: 4) {
                    Image(systemName: localDevice.isOn ? "lightbulb.fill" : "lightbulb")
                    Text(localDevice.isOn ? "ON" : "OFF")
                }
                .font(.caption)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(localDevice.isOn ? .yellow.opacity(0.3) : .gray.opacity(0.2))
                .foregroundColor(localDevice.isOn ? .orange : .primary)
                .cornerRadius(8)
            }
            .disabled(isControlling)
            
            // Brightness Slider (if on)
            if localDevice.isOn {
                VStack(spacing: 4) {
                    Text("明るさ: \(Int(localDevice.brightness))%")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    
                    Slider(value: Binding(
                        get: { localDevice.brightness },
                        set: { newValue in
                            localDevice.brightness = newValue
                            Task {
                                await setBrightness(newValue)
                            }
                        }
                    ), in: 0...100, step: 10)
                    .frame(width: 80)
                }
            }
        }
    }
    
    // MARK: - Curtain Controls
    private var curtainControls: some View {
        VStack(spacing: 8) {
            Button(action: {
                Task {
                    await toggleCurtain()
                }
            }) {
                HStack(spacing: 4) {
                    Image(systemName: localDevice.isOn ? "rectangle.portrait.on.rectangle.portrait.angled" : "rectangle.portrait")
                    Text(localDevice.isOn ? "開" : "閉")
                }
                .font(.caption)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(localDevice.isOn ? .blue.opacity(0.3) : .gray.opacity(0.2))
                .foregroundColor(localDevice.isOn ? .blue : .primary)
                .cornerRadius(8)
            }
            .disabled(isControlling)
            
            Text("位置: \(Int(localDevice.position))%")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
    }
    
    // MARK: - Thermostat Controls
    private var thermostatControls: some View {
        VStack(spacing: 8) {
            Button(action: {
                Task {
                    await toggleDevice()
                }
            }) {
                HStack(spacing: 4) {
                    Image(systemName: localDevice.isOn ? "thermometer.sun.fill" : "thermometer")
                    Text(localDevice.isOn ? "ON" : "OFF")
                }
                .font(.caption)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(localDevice.isOn ? .red.opacity(0.3) : .gray.opacity(0.2))
                .foregroundColor(localDevice.isOn ? .red : .primary)
                .cornerRadius(8)
            }
            .disabled(isControlling)
            
            if localDevice.isOn {
                Text("\(Int(localDevice.position))°C")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
    }
    
    // MARK: - Switch Controls
    private var switchControls: some View {
        Button(action: {
            Task {
                await toggleDevice()
            }
        }) {
            HStack(spacing: 4) {
                Image(systemName: localDevice.isOn ? "power.circle.fill" : "power.circle")
                Text(localDevice.isOn ? "ON" : "OFF")
            }
            .font(.caption)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(localDevice.isOn ? .green.opacity(0.3) : .gray.opacity(0.2))
            .foregroundColor(localDevice.isOn ? .green : .primary)
            .cornerRadius(8)
        }
        .disabled(isControlling)
    }
    
    // MARK: - Unsupported Controls
    private var unsupportedControls: some View {
        VStack(spacing: 4) {
            Image(systemName: "exclamationmark.triangle")
                .foregroundColor(.orange)
            Text("サポート外")
                .font(.caption2)
                .foregroundColor(.orange)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.orange.opacity(0.1))
        .cornerRadius(8)
    }
    
    // MARK: - Control Methods
    private func toggleDevice() async {
        isControlling = true
        
        do {
            let success = try await googleHomeService.toggleLight(localDevice)
            if success {
                localDevice.isOn.toggle()
                onDeviceUpdate(localDevice)
                print("✅ Device toggled: \(localDevice.name)")
            } else {
                print("❌ Failed to toggle device: \(localDevice.name)")
            }
        } catch {
            print("❌ Error toggling device: \(error)")
        }
        
        isControlling = false
    }
    
    private func setBrightness(_ brightness: Double) async {
        isControlling = true
        
        do {
            let success = try await googleHomeService.setBrightness(localDevice, brightness: brightness)
            if success {
                onDeviceUpdate(localDevice)
                print("✅ Brightness set: \(localDevice.name) -> \(brightness)%")
            }
        } catch {
            print("❌ Error setting brightness: \(error)")
        }
        
        isControlling = false
    }
    
    private func toggleCurtain() async {
        isControlling = true
        
        do {
            let newPosition: Double = localDevice.isOn ? 0 : 100
            let success = try await googleHomeService.setCurtainPosition(localDevice, position: newPosition)
            if success {
                localDevice.isOn.toggle()
                localDevice.position = newPosition
                onDeviceUpdate(localDevice)
                print("✅ Curtain toggled: \(localDevice.name)")
            }
        } catch {
            print("❌ Error toggling curtain: \(error)")
        }
        
        isControlling = false
    }
}

// MARK: - Preview
struct DeviceListView_Previews: PreviewProvider {
    static var previews: some View {
        DeviceListView()
    }
}
