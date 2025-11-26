# 個人開発者（無料）での Google Home APIs 使用方法

## 現在の状況

- Apple Developer Program 未登録（年間$99 の有料プログラムに未加入）
- 個人の無料開発者アカウントを使用
- App Groups などの機能に制限がある

## 制限事項

### 無料アカウントで使用できない機能

1. **App Groups** - 複数のアプリ間でデータを共有する機能
2. **Push Notifications**
3. **Apple Pay**
4. **その他の高度な機能**

### Google Home SDK への影響

- Google Home SDK は内部的に App Groups を使用している
- App Groups が使えないと、SDK 初期化時にエラーが発生

## 解決策

### 方法 1: Apple Developer Program に登録（推奨）

- 年間$99 でフル機能が使用可能
- App Groups を含むすべての機能にアクセス可能
- App Store への配布も可能

### 方法 2: 代替実装を使用

Google Home SDK が使用できない場合の代替案：

#### A. REST API を直接使用

すでに実装済みの`GoogleHomeRESTService`を使用：

```swift
// GoogleHomeServiceの代わりにGoogleHomeRESTServiceを使用
let restService = GoogleHomeRESTService()
let devices = try await restService.fetchDevicesViaREST()
```

#### B. Smart Device Management API を使用

Google Nest 製品に限定されますが、REST API で制御可能：

- https://developers.google.com/nest/device-access

### 方法 3: 開発用の回避策（非推奨）

一時的な開発用として、App Groups をコメントアウト：

```swift
// smarthomeAppApp.swift
private func configureGoogleHomeSDK() {
    // App Groupsを使用しない設定
    // Home.configure {
    //     $0.sharedAppGroup = "group.com.tao.test.smarthomeApp"
    // }

    // 基本的な初期化のみ試す
    print("🏠 Google Home SDK initialized without App Groups")
}
```

ただし、これでも SDK が正常に動作しない可能性が高いです。

## 推奨される開発アプローチ

### 1. REST API ベースの実装に切り替え

- `GoogleHomeRESTService`を拡張
- HomeGraph REST API を直接使用
- デバイス制御も REST API 経由で実装

### 2. 必要な REST API エンドポイント

```
// デバイス一覧取得
GET https://homegraph.googleapis.com/v1/devices

// デバイス状態取得
GET https://homegraph.googleapis.com/v1/devices/{deviceId}

// デバイス制御
POST https://homegraph.googleapis.com/v1/devices/{deviceId}:execute
```

### 3. 実装の優先順位

1. OAuth 認証（すでに完了）
2. HomeGraph API を使用したデバイス一覧取得
3. 基本的なデバイス制御（ON/OFF）
4. 高度な機能（明るさ調整など）

## まとめ

無料の個人開発者アカウントでは、Google Home SDK の完全な機能は使用できません。以下のオプションがあります：

1. **Apple Developer Program に登録**（$99/年） - 最も簡単で確実
2. **REST API を使用した代替実装** - 現在の GoogleHomeRESTService を活用
3. **別のスマートホームプラットフォームを検討** - HomeKit など

開発を続ける場合は、REST API ベースの実装をお勧めします。
