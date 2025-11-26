# Google Home SDK 接続問題の解決手順

## 現在の状況

- Google Home アプリに「池ノ上」という家が登録済み
- 照明デバイスが 1 つ登録済み
- 同じ Google アカウント（tao.dama.art@gmail.com）でログイン
- gRPC エラー（INVALID_ARGUMENT）が継続

## 解決手順

### 1. Google Home Developer Console の確認

1. [Google Home Developer Console](https://console.home.google.com/)にアクセス
2. 同じ Google アカウント（tao.dama.art@gmail.com）でログイン
3. 「Project」セクションで以下を確認：
   - プロジェクトが作成されているか
   - プロジェクトのステータスが「Active」か

### 2. Matter Integration の設定

Developer Console で：

1. 「Matter Integration」タブを選択
2. 「Set up Matter integration」をクリック
3. 以下の情報を入力：
   - Integration name: smarthomeApp
   - Vendor ID: テスト用の ID を使用（0xFFF1 など）

### 3. OAuth 設定の確認

Google Cloud Console で：

1. プロジェクトを選択
2. 「APIs & Services」→「Credentials」
3. iOS OAuth 2.0 Client ID で以下を確認：
   - Bundle ID: `com.tao.test.smarthomeApp`（大文字小文字も完全一致）
   - URL Scheme: `com.googleusercontent.apps.777529838280-lmhf537jlcm7hkmqe1toc789ppi35jr0`

### 4. API 有効化の確認

Google Cloud Console で以下の API が有効か確認：

- Google Home API
- HomeGraph API（古い API だが念のため）
- Google Sign-In API

### 5. テスト用の設定

もし上記でも解決しない場合、テスト用の設定を試す：

```swift
// GoogleHomeService.swift の connect() メソッドを一時的に変更
func connect() async throws {
    // デバッグ用: APIエンドポイントの確認
    print("🔍 Checking API endpoint...")
    print("🔍 Using production Google Home API")

    // 既存のコード...
}
```

### 6. エラーの詳細確認

gRPC エラーの詳細を確認するため、以下を追加：

```swift
// エラーハンドリング部分に追加
if let grpcError = error as? GRPCStatus {
    print("📍 GRPC Status Code: \(grpcError.code)")
    print("📍 GRPC Message: \(grpcError.message ?? "No message")")
    print("📍 GRPC Details: \(grpcError.details ?? [])")
}
```

## 可能性のある原因

### 1. Developer Program 未参加

Google Home Developer Program への参加が必要な可能性があります。
→ [申請フォーム](https://developers.home.google.com/join)から申請

### 2. プロジェクトの設定不足

Google Home Developer Console でのプロジェクト設定が不完全な可能性。

### 3. テストユーザーの登録

Developer Console でテストユーザーとしてtao.dama.art@gmail.comを登録する必要があるかもしれません。

### 4. API クォータ

無料枠の API クォータを超えている可能性（可能性は低い）。

## 次のステップ

1. まず Google Home Developer Console にアクセスしてプロジェクトの状態を確認
2. Matter Integration の設定を確認・作成
3. それでも解決しない場合は、Google サポートに問い合わせ

## 代替案

もし Google Home SDK の使用が困難な場合：

1. REST API を直接使用する方法を検討
2. Google Assistant SDK を使用する方法
3. SmartHome API（旧 API）の使用を検討

ただし、これらは新しい Google Home APIs for iOS ほど機能が充実していません。
