# Google Home APIs for iOS 設定確認リスト

## 重要な理解

Google Home APIs for iOS を使用する場合、Google Home Developer Console で Matter や Cloud-to-cloud 統合を作成する必要はありません。
API は既存の Google Home アプリに登録されているデバイスにアクセスします。

## エラー解決のための確認事項

### 1. Google Cloud Console での設定確認

#### OAuth 同意画面

1. https://console.cloud.google.com/apis/credentials/consent にアクセス
2. 以下を確認：
   - アプリケーション名: 設定済み
   - ユーザーサポートメール: 設定済み
   - アプリケーションのプライバシーポリシー: 必要に応じて設定
   - テストユーザー: tao.dama.art@gmail.com が追加されている

#### API の有効化

1. https://console.cloud.google.com/apis/library にアクセス
2. 以下の API が有効になっているか確認：
   - Google Sign-In
   - HomeGraph API（重要）
   - Smart Device Management API（必要に応じて）

#### OAuth 2.0 クライアント ID

1. https://console.cloud.google.com/apis/credentials にアクセス
2. iOS クライアントの設定を確認：
   - Bundle ID: com.tao.test.smarthomeApp（大文字小文字も正確に）
   - Team ID: 正しく設定されている

### 2. Google Home アプリでの確認

1. iPhone で Google Home アプリを開く
2. 同じ Google アカウント（tao.dama.art@gmail.com）でログイン
3. 以下を確認：
   - 少なくとも 1 つの「家」が作成されている
   - その家に少なくとも 1 つのデバイスが登録されている

### 3. プロジェクト ID の確認

Google Cloud Console のプロジェクト ID と Google Home Developer Console のプロジェクト ID が異なる場合があります：

- Google Cloud Console: プロジェクト ID を確認
- Google Home Developer Console: smarthome-mvp-matter

これらは同じである必要はありませんが、OAuth 設定は正しく関連付けられている必要があります。

### 4. Xcode での最終確認

1. Bundle ID: com.tao.test.smarthomeApp（完全一致）
2. App Groups: group.com.tao.test.smarthomeApp が有効
3. プロビジョニングプロファイル: 最新版を使用

## トラブルシューティング

### gRPC Error Code 3 の一般的な原因

1. **HomeGraph API が有効になっていない**

   - Google Cloud Console で HomeGraph API を有効化

2. **Google Home アプリにデバイスがない**

   - Google Home アプリで少なくとも 1 つのデバイスを追加

3. **OAuth スコープの問題**

   - 現在のスコープ: home.platform.selected.devices
   - これは正しいスコープです

4. **アカウントの不一致**
   - Google Sign-In と Google Home アプリで同じアカウントを使用

## 推奨される次のステップ

1. Google Cloud Console で HomeGraph API を有効化
2. Google Home アプリでデバイスが登録されているか確認
3. アプリを完全に削除して再インストール
4. 新しい OAuth トークンで再認証

## デバッグ用コード追加

GoogleHomeService.swift に以下のデバッグコードを追加することを推奨：

```swift
// Home.connect()の前に追加
print("🔍 Pre-connection checklist:")
print("   ✓ OAuth Token: \(tokenManager.getAccessToken() != nil)")
print("   ✓ User Email: \(tokenManager.getUserEmail() ?? "none")")
print("   ✓ App Group: group.com.tao.test.smarthomeApp")
print("   ✓ Bundle ID: \(Bundle.main.bundleIdentifier ?? "none")")
print("   ✓ SDK Version: Google Home APIs for iOS")
```
