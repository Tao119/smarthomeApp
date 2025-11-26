# Google Home APIs for iOS 実装ガイド

## 目次

1. [概要](#概要)
2. [前提条件](#前提条件)
3. [セットアップ手順](#セットアップ手順)
4. [SDK 統合](#sdk統合)
5. [データモデル](#データモデル)
6. [API 実装詳細](#api実装詳細)
7. [デバイス制御](#デバイス制御)
8. [Matter デバイスのコミッショニング](#matterデバイスのコミッショニング)
9. [オートメーション](#オートメーション)
10. [エラーハンドリング](#エラーハンドリング)
11. [接続性と制限事項](#接続性と制限事項)
12. [トラブルシューティング](#トラブルシューティング)

## 概要

Google Home APIs for iOS は、2024 年 5 月に発表された新しい API セットで、開発者が iOS アプリから直接 Google Home エコシステムにアクセスできるようにします。これにより、750M 以上の Matter、Cloud-to-cloud、Google Nest デバイスへのアクセスが可能になります。

### 主な特徴

- **統一された API**: Matter と Cloud-to-cloud デバイスの両方を単一の API で制御
- **ローカル制御**: ハブ経由で Matter デバイスの高速なローカル制御を実現
- **Swift 対応**: ネイティブ Swift で書かれた SDK で、iOS アプリとの自然な統合
- **オートメーション**: Google Intelligence を活用した高度なオートメーション機能

### アーキテクチャ

```
┌─────────────────────────────────────────────────────┐
│                    iOS App                          │
│  ┌─────────────────────────────────────────────┐  │
│  │           Google Home SDK                     │  │
│  │  ┌──────────┐  ┌──────────┐  ┌───────────┐ │  │
│  │  │ Structure│  │  Device  │  │Automation │ │  │
│  │  │   API    │  │   API    │  │    API    │ │  │
│  │  └──────────┘  └──────────┘  └───────────┘ │  │
│  └─────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────┘
                            │
                            ▼
         ┌──────────────────────────────────┐
         │      Google Home Platform        │
         │  ┌────────┐      ┌────────────┐ │
         │  │  Hub   │      │   Cloud    │ │
         │  └────────┘      └────────────┘ │
         └──────────────────────────────────┘
                    │              │
                    ▼              ▼
         ┌──────────────┐  ┌──────────────┐
         │Matter Devices│  │ Cloud-to-    │
         │              │  │cloud Devices │
         └──────────────┘  └──────────────┘
```

## 前提条件

### 開発環境

- **macOS**: 最新バージョン推奨
- **Xcode**: 15.3 以降
- **iOS**: 16.4 以降（実機必須）
- **Swift**: 5.9 以降

### アカウント要件

- **Google Account**: 少なくとも 1 つの structure（家）が設定済み
- **Apple Developer Program**: 登録済み（プロビジョニングプロファイル作成用）
- **Google Cloud Project**: OAuth 認証用に設定済み

### ハードウェア要件

- **Google Home Hub**: Home APIs 対応のハブ
- **Thread Border Router**: Thread デバイスを使用する場合（ハブに Thread 機能がない場合）
- **iOS デバイス**: iOS 16.4 以降を実行する実機（シミュレータ不可）

## セットアップ手順

### 1. Google Cloud Project 設定

#### OAuth 2.0 クライアント ID 作成

```
1. Google Cloud Consoleにアクセス
2. APIs & Services > Credentialsに移動
3. "Create Credentials" > "OAuth client ID"を選択
4. Application type: "iOS"を選択
5. Bundle IDを入力（例: com.company.smarthomeApp）
6. Team IDを入力（Apple Developer Portalから取得）
7. Client IDを保存
```

#### Home API 有効化

```
1. APIs & Services > Enabled APIs & Servicesに移動
2. "ENABLE APIS AND SERVICES"をクリック
3. "HOME API"を検索して選択
4. "ENABLE"をクリック
```

### 2. Apple Developer 設定

#### App Group 作成

```
1. Apple Developer Portalにサインイン
2. Identifiers > App Groupsに移動
3. 新しいApp Groupを作成（例: group.com.company.smarthomeApp.commissioning）
```

#### App ID 設定

```
1. Identifiersに移動
2. 新しいApp IDを作成
3. Capabilitiesで以下を有効化:
   - App Attest
   - App Groups（作成したグループを選択）
```

#### プロビジョニングプロファイル作成

```
1. 開発用プロビジョニングプロファイルを作成
2. App IDとテストデバイスを関連付け
3. MatterAddDeviceExtension用に別のプロファイルも作成
```

### 3. Xcode Project 設定

#### Info.plist 設定

```xml
<key>GIDClientID</key>
<string>YOUR_IOS_CLIENT_ID</string>

<key>CFBundleURLTypes</key>
<array>
    <dict>
        <key>CFBundleURLSchemes</key>
        <array>
            <string>com.googleusercontent.apps.YOUR_CLIENT_ID</string>
        </array>
    </dict>
</array>

<!-- App Groups -->
<key>com.apple.security.application-groups</key>
<array>
    <string>group.com.company.smarthomeApp.commissioning</string>
</array>
```

## SDK 統合

### 1. SDK ダウンロード

Google Home Developer Center にサインイン後、iOS SDK をダウンロード:

- GoogleHomeSDK.xcframework
- GoogleHomeTypes.xcframework
- GoogleHomeMatterCommissionerSDK.xcframework

### 2. フレームワーク追加

#### Swift Package Manager（推奨）

```swift
// Package.swift
dependencies: [
    .package(url: "https://github.com/google-home/home-ios-sdk", from: "1.0.0")
]
```

#### 手動インストール

1. ダウンロードした XCFrameworks をプロジェクトにドラッグ&ドロップ
2. "Embed & Sign"を選択（GoogleHomeSDK.xcframework のみ）
3. GoogleHomeTypes.xcframework は"Do Not Embed"

### 3. 初期化

```swift
import GoogleHomeSDK
import GoogleHomeTypes

@main
struct SmartHomeApp: App {
    init() {
        // App Group設定
        Home.configure {
            $0.sharedAppGroup = "group.com.company.smarthomeApp.commissioning"
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
```

## データモデル

### 基本エンティティ

#### Structure（家）

```swift
struct Structure {
    let id: String          // 一意の識別子
    let name: String        // ユーザーが設定した名前

    // API
    func rooms() -> Query<Room>
    func devices() -> Query<Device>
    func createRoom(name: String) async throws -> Room
    func deleteRoom(_ room: Room) async throws
    func move(device: Device, to room: Room) async throws
}
```

#### Room（部屋）

```swift
struct Room {
    let id: String
    let name: String
    let structureID: String

    // API
    func setName(_ name: String) async throws -> Room
}
```

#### Device（デバイス）

```swift
protocol HomeDevice {
    var id: String { get }
    var name: String { get }
    var roomID: String? { get }
    var type: DeviceType { get }
    var traits: [Trait] { get }
}
```

### デバイスタイプと Trait

#### デバイスタイプの例

```swift
// Matter由来
typealias LightBulb = Matter.ExtendedColorLightDeviceType
typealias Fan = Matter.FanDeviceType
typealias DoorLock = Matter.DoorLockDeviceType

// Google由来
typealias Camera = Google.CameraDeviceType
typealias Vacuum = Google.VacuumDeviceType
```

#### Trait の例

```swift
// Matter traits
typealias OnOffTrait = Matter.OnOffTrait
typealias LevelControlTrait = Matter.LevelControlTrait
typealias ColorControlTrait = Matter.ColorControlTrait

// Google traits
typealias OpenCloseTrait = Google.OpenCloseTrait
typealias FanSpeedTrait = Google.ExtendedFanControlTrait
```

## API 実装詳細

### Home 接続と初期化

```swift
class HomeManager: ObservableObject {
    @Published var isConnected = false
    @Published var structures: [Structure] = []

    private var home: Home?
    private var cancellables = Set<AnyCancellable>()

    func connect() async throws {
        // Home SDKに接続
        home = try await Home.connect()

        // 接続状態を監視
        home?.connectionState
            .sink { [weak self] state in
                self?.isConnected = (state == .connected)
            }
            .store(in: &cancellables)

        // Structure一覧を取得
        await fetchStructures()
    }

    func fetchStructures() async {
        guard let home = home else { return }

        // ストリーミングで変更を監視
        home.structures()
            .batched()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] structureSet in
                self?.structures = Array(structureSet)
            }
            .store(in: &cancellables)
    }
}
```

### デバイス取得と管理

```swift
extension HomeManager {
    func fetchDevices(for structure: Structure) async throws -> [HomeDevice] {
        // 全デバイスを取得
        let allDevices = try await home?.devices().list() ?? []

        // 特定のstructureのデバイスのみフィルタ
        let structureDevices = allDevices.filter { device in
            // デバイスが属するroomのstructureIDを確認
            if let roomID = device.roomID,
               let room = try? await home?.room(id: roomID).first {
                return room.structureID == structure.id
            }
            return false
        }

        return structureDevices
    }

    func fetchRoomsWithDevices(for structure: Structure) async throws -> [Room: [HomeDevice]] {
        var roomDeviceMap: [Room: [HomeDevice]] = [:]

        // 部屋とデバイスを同時に取得
        let rooms = try await home?.rooms().list() ?? []
        let devices = try await home?.devices().list() ?? []

        // structureに属する部屋のみフィルタ
        let structureRooms = rooms.filter { $0.structureID == structure.id }

        // 各部屋にデバイスを割り当て
        for room in structureRooms {
            let roomDevices = devices.filter { $0.roomID == room.id }
            roomDeviceMap[room] = roomDevices
        }

        return roomDeviceMap
    }
}
```

## デバイス制御

### 基本的なデバイス制御

```swift
class DeviceController {
    // ライトのON/OFF制御
    func toggleLight(_ device: HomeDevice) async throws {
        guard let light = device as? LightBulb else { return }

        // OnOffTraitを取得
        if let onOffTrait = light.trait(OnOffTrait.self) {
            let currentState = try await onOffTrait.read(\.onOff)
            try await onOffTrait.toggle()
        }
    }

    // 明るさ調整
    func setLightBrightness(_ device: HomeDevice, level: Int) async throws {
        guard let light = device as? LightBulb else { return }

        // LevelControlTraitを取得
        if let levelTrait = light.trait(LevelControlTrait.self) {
            try await levelTrait.moveToLevel(withOnOff: UInt8(level))
        }
    }

    // 色温度設定
    func setColorTemperature(_ device: HomeDevice, mireds: Int) async throws {
        guard let light = device as? LightBulb else { return }

        if let colorTrait = light.trait(ColorControlTrait.self) {
            try await colorTrait.moveToColorTemperature(colorTemperatureMireds: UInt16(mireds))
        }
    }
}
```

### 高度なデバイス制御

```swift
extension DeviceController {
    // ファン速度制御
    func setFanSpeed(_ device: HomeDevice, speed: Int) async throws {
        guard let fan = device as? Fan else { return }

        // Google拡張トレイトを使用
        if let fanSpeedTrait = fan.trait(ExtendedFanControlTrait.self) {
            try await fanSpeedTrait.setFanSpeed(speed)
        }
    }

    // カーテン制御
    func setCurtainPosition(_ device: HomeDevice, position: Int) async throws {
        if let openCloseTrait = device.trait(OpenCloseTrait.self) {
            try await openCloseTrait.setPosition(position)
        }
    }

    // サーモスタット制御
    func setThermostatTemperature(_ device: HomeDevice, temperature: Double) async throws {
        if let thermostatTrait = device.trait(ThermostatTrait.self) {
            let tempInCelsius = Int16(temperature * 100) // 0.01°C単位
            try await thermostatTrait.setTargetTemperature(tempInCelsius)
        }
    }
}
```

### バッチ制御

```swift
extension DeviceController {
    // 複数デバイスの一括制御
    func turnOffAllLights(in room: Room) async throws {
        let devices = try await fetchDevices(for: room)
        let lights = devices.compactMap { $0 as? LightBulb }

        // 並列実行
        try await withThrowingTaskGroup(of: Void.self) { group in
            for light in lights {
                group.addTask {
                    if let onOffTrait = light.trait(OnOffTrait.self) {
                        try await onOffTrait.off()
                    }
                }
            }
        }
    }
}
```

## Matter デバイスのコミッショニング

### コミッショニングフロー実装

```swift
class MatterCommissioner {
    private let structure: Structure

    init(structure: Structure) {
        self.structure = structure
    }

    func commissionNewDevice() async throws {
        // 1. コミッショニング準備
        try await structure.prepareForMatterCommissioning()

        // 2. MatterAddDeviceRequestを作成
        let topology = MatterAddDeviceRequest.Topology(
            ecosystemName: "Google Home",
            homes: [MatterAddDeviceRequest.Home(displayName: structure.name)]
        )
        let request = MatterAddDeviceRequest(topology: topology)

        do {
            // 3. AppleのMatterサポートフローを開始
            try await request.perform()

            // 4. コミッショニング完了
            let commissionedDeviceIDs = try await structure.completeMatterCommissioning()
            print("コミッショニング完了: \(commissionedDeviceIDs)")

        } catch {
            // エラー時はキャンセル
            structure.cancelMatterCommissioning()
            throw error
        }
    }
}
```

### Matter Extension 実装

```swift
import MatterSupport
import GoogleHomeMatterCommissionerSDK

final class MatterExtensionHandler: MatterAddDeviceExtensionRequestHandler {
    private static let appGroup = "group.com.company.smarthomeApp.commissioning"

    // デバイスコミッショニング
    override func commissionDevice(
        in home: MatterAddDeviceRequest.Home?,
        onboardingPayload: String,
        commissioningID: UUID
    ) async throws {
        let commissioner = try HomeMatterCommissioner(appGroup: Self.appGroup)
        try await commissioner.commissionMatterDevice(onboardingPayload: onboardingPayload)
    }

    // 部屋一覧取得
    override func rooms(in home: MatterAddDeviceRequest.Home?) async -> [MatterAddDeviceRequest.Room] {
        do {
            let commissioner = try HomeMatterCommissioner(appGroup: Self.appGroup)
            return try commissioner.fetchRooms()
        } catch {
            return []
        }
    }

    // デバイス設定
    override func configureDevice(named name: String, in room: MatterAddDeviceRequest.Room?) async {
        do {
            let commissioner = try HomeMatterCommissioner(appGroup: Self.appGroup)
            await commissioner.configureMatterDevice(
                deviceName: name,
                roomName: room?.displayName
            )
        } catch {
            print("デバイス設定エラー: \(error)")
        }
    }
}
```

## オートメーション

### オートメーション作成

```swift
class AutomationManager {
    // 基本的なオートメーション
    func createLightAutomation(structure: Structure) async throws {
        let automation = try await structure.createAutomation { automation in
            automation.name = "夜間照明"
            automation.description = "日没後に玄関の照明を自動点灯"

            // トリガー: 日没
            automation.starters = [
                .time(
                    .sunset(offset: .init(hour: 0, minute: 0))
                )
            ]

            // アクション: ライトをON
            automation.actions = automation.devices
                .compactMap { $0 as? LightBulb }
                .filter { $0.name.contains("玄関") }
                .map { light in
                    DeviceAction(device: light) {
                        if let onOffTrait = light.trait(OnOffTrait.self) {
                            try await onOffTrait.on()
                        }
                    }
                }
        }
    }

    // 高度なオートメーション（条件付き）
    func createConditionalAutomation(structure: Structure) async throws {
        let automation = try await structure.createAutomation { automation in
            automation.name = "在宅時の自動制御"

            // トリガー: モーションセンサー
            let motionSensor = automation.devices.first { device in
                device.type == .motionSensor
            }

            automation.starters = [
                .device(motionSensor, event: .motionDetected)
            ]

            // 条件: 夜間のみ
            automation.conditions = [
                .time(after: .sunset, before: .sunrise)
            ]

            // アクション: 照明を点灯
            automation.sequential {
                for light in automation.devices.compactMap({ $0 as? LightBulb }) {
                    action(light, LightBulb.self) {
                        OnOffTrait.on()
                        LevelControlTrait.moveToLevel(withOnOff: 80)
                    }
                }

                // 5分後に消灯
                wait(for: .minutes(5))

                for light in automation.devices.compactMap({ $0 as? LightBulb }) {
                    action(light, LightBulb.self) {
                        OnOffTrait.off()
                    }
                }
            }
        }
    }
}
```

### Google Intelligence 活用

```swift
extension AutomationManager {
    // Home/Away検出を使用
    func createPresenceAutomation(structure: Structure) async throws {
        let automation = try await structure.createAutomation { automation in
            automation.name = "外出時の自動設定"

            // Google Intelligenceによる在宅/外出検出
            automation.starters = [
                .homeAway(state: .away)
            ]

            automation.actions = automation.parallel {
                // すべての照明をOFF
                for light in automation.devices.compactMap({ $0 as? LightBulb }) {
                    action(light, LightBulb.self) {
                        OnOffTrait.off()
                    }
                }

                // サーモスタットをエコモードに
                if let thermostat = automation.devices.first(where: { $0.type == .thermostat }) {
                    action(thermostat, Thermostat.self) {
                        ThermostatTrait.setSystemMode(.eco)
                    }
                }

                // セキュリティカメラを有効化
                for camera in automation.devices.filter({ $0.type == .camera }) {
                    action(camera, Camera.self) {
                        CameraStreamTrait.enable()
                    }
                }
            }
        }
    }
}
```

## エラーハンドリング

### HomeError 処理

```swift
enum HomeError: Error {
    case aborted              // 同時実行の問題
    case alreadyExists       // リソースが既に存在
    case cancelled           // 操作がキャンセルされた
    case dataLoss           // データ損失
    case deadlineExceeded   // タイムアウト
    case failedPrecondition // 前提条件を満たしていない
    case internal           // 内部エラー
    case invalidArgument    // 無効な引数
    case notFound          // リソースが見つからない
    case outOfRange        // 範囲外
    case permissionDenied  // 権限なし
    case resourceExhausted // リソース枯渇
    case unauthenticated   // 認証なし
    case unavailable       // サービス利用不可
    case unimplemented     // 未実装
    case unknown           // 不明なエラー
}

// エラーハンドリング例
func handleDeviceControl() async {
    do {
        try await device.control()
    } catch let error as HomeError {
        switch error {
        case .permissionDenied:
            // 権限を再要求
            await requestPermissions()
        case .unavailable:
            // オフライン通知を表示
            showOfflineAlert()
        case .resourceExhausted:
            // リトライ処理
            await retryWithBackoff()
        default:
            // 一般的なエラー処理
            showErrorAlert(error.localizedDescription)
        }
    }
}
```

## 接続性と制限事項

### ネットワーク条件による機能制限

| 操作                 | Matter (ローカル) | Matter (リモート) | Cloud (ローカル) | Cloud (リモート) |
| -------------------- | ----------------- | ----------------- | ---------------- | ---------------- |
| デバイス表示         | ✅                | ✅\*              | ✅               | ✅               |
| デバイス制御         | ✅                | ✅\*              | ✅               | ✅               |
| コミッショニング     | ✅                | ❌                | N/A              | N/A              |
| オートメーション作成 | ✅                | ✅                | ✅               | ✅               |
| オートメーション実行 | ✅                | ✅\*              | ✅               | ✅               |
| 部屋割り当て         | ✅                | ❌\*              | ✅               | ✅               |
| デバイス削除         | ✅                | ❌\*              | ✅               | ✅               |

\*ハブ経由で可能

### パフォーマンス最適化

```swift
class PerformanceOptimizedController {
    // バッチ処理で効率化
    func updateMultipleDevices(_ updates: [(device: HomeDevice, action: () async throws -> Void)]) async {
        await withTaskGroup(of: Void.self) { group in
            for (_, action) in updates {
                group.addTask {
                    try? await action()
                }
            }
        }
    }

    // キャッシュ活用
    private var deviceCache: [String: HomeDevice] = [:]

    func getCachedDevice(id: String) async -> HomeDevice? {
        if let cached = deviceCache[id] {
            return cached
        }

        let device = try? await home?.device(id: id).first
        if let device = device {
            deviceCache[id] = device
        }
        return device
    }
}
```

## トラブルシューティング

### よくある問題と解決方法

#### 1. App Attest エラー

```
問題: "App Attest is required"エラー
解決:
- 実機でのみテスト（シミュレータ不可）
- プロビジョニングプロファイルにApp Attest権限を追加
- Capabilitiesで有効化
```

#### 2. コミッショニング失敗

```
問題: Matterデバイスのコミッショニングが失敗
解決:
- ハブがオンラインか確認
- 既存のコミッショニングセッションがないか確認
- structure.prepareForMatterCommissioning()を呼び出しているか確認
```

#### 3. 権限エラー

```
問題: "Permission denied"エラー
解決:
- Google Home appで権限を確認
- OAuth scopeが正しいか確認
- Home.connect()が成功しているか確認
```

### デバッグ方法

```swift
// ログレベル設定
Home.configure {
    $0.logLevel = .debug
}

// ネットワーク状態監視
home?.connectionState
    .sink { state in
        print("接続状態: \(state)")
    }
    .store(in: &cancellables)

// デバイス状態変更監視
device.statePublisher
    .sink { newState in
        print("デバイス状態更新: \(newState)")
    }
    .store(in: &cancellables)
```

## ベストプラクティス

### 1. 非同期処理

```swift
// 良い例: 並列処理
func updateAllDevices() async throws {
    try await withThrowingTaskGroup(of: Void.self) { group in
        for device in devices {
            group.addTask {
                try await self.updateDevice(device)
            }
        }
    }
}
```

### 2. エラーリカバリー

```swift
// リトライ機構
func controlDeviceWithRetry(_ device: HomeDevice, maxRetries: Int = 3) async throws {
    for attempt in 1...maxRetries {
        do {
            try await device.control()
            return
        } catch {
            if attempt == maxRetries { throw error }
            await Task.sleep(nanoseconds: UInt64(attempt * 1_000_000_000))
        }
    }
}
```

### 3. メモリ管理

```swift
// 弱参照でメモリリークを防ぐ
class DeviceObserver {
    private weak var device: HomeDevice?
    private var cancellables = Set<AnyCancellable>()

    init(device: HomeDevice) {
        self.device = device
        observeChanges()
    }
}
```

## まとめ

Google Home APIs for iOS は、スマートホームアプリ開発に革新的なアプローチを提供します。統一された API インターフェース、高速なローカル制御、Google Intelligence を活用したオートメーションにより、開発者は複雑な統合作業から解放され、優れたユーザー体験の創造に集中できます。

### 重要なポイント

- **実機テスト必須**: App Attest のためシミュレータでは動作しない
- **権限管理**: ユーザーの明示的な許可が必要
- **ネットワーク対応**: ローカル/リモート両方の状況を考慮
- **エラーハンドリング**: 適切な復旧処理を実装

このドキュメントは継続的に更新されます。最新情報は[Google Home Developer Center](https://developers.home.google.com/)を参照してください。
