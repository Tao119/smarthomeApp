# Apple Developer Program 登録後の設定手順

## 1. Apple Developer Portal での作業

### 登録完了後すぐに行うこと

1. **App ID の作成/更新**

   - Identifiers → App IDs
   - Bundle ID: com.tao.test.smarthomeApp
   - Capabilities:
     - ✓ App Groups
     - ✓ Associated Domains（必要に応じて）

2. **App Group の作成**

   - Identifiers → App Groups
   - グループ ID: group.com.tao.test.smarthomeApp
   - 名前: smarthome MVP App Group

3. **プロビジョニングプロファイルの作成**
   - Profiles → Development
   - App ID: com.tao.test.smarthomeApp を選択
   - 証明書とデバイスを選択
   - ダウンロード

## 2. Xcode での作業

### プロジェクト設定

1. Signing & Capabilities

   - Team: 有料アカウントのチームを選択
   - Bundle Identifier: com.tao.test.smarthomeApp
   - Automatically manage signing を ON

2. App Groups 追加

   - - Capability → App Groups
   - ✓ group.com.tao.test.smarthomeApp

3. クリーンビルド
   - Product → Clean Build Folder
   - DerivedData の削除（必要に応じて）

## 3. Google 関連の最終確認

### Google Cloud Console

1. OAuth 2.0 Client ID の確認

   - Bundle ID: com.tao.test.smarthomeApp（大文字小文字も完全一致）
   - Team ID: 新しい Team ID に更新

2. OAuth 同意画面
   - テストユーザー: tao.dama.art@gmail.com

### Google Home アプリ

1. 同じアカウントでログイン確認
2. 少なくとも 1 つの家とデバイスが存在

## 4. アプリの再実行

1. 実機を Mac に接続
2. スキーム選択で実機を選択
3. ビルド＆実行

## 5. 期待される結果

App Groups 設定後は以下のエラーが解消されるはず：

- `container_create_or_lookup_app_group_path_by_app_group_identifier: client is not entitled`
- `Shared App Groups unavailable`

その後、正常に接続できれば：

- Home.connect()が成功
- Structure（家）の一覧が取得できる
- デバイス一覧が表示される

## トラブルシューティング

### それでも gRPC Error Code=3 が出る場合

1. **Bundle ID の完全一致確認**

   - Xcode: com.tao.test.smarthomeApp
   - Google Cloud: com.tao.test.smarthomeApp
   - 大文字小文字も含めて完全一致が必要

2. **アカウントの確認**

   - Google Sign-In: tao.dama.art@gmail.com
   - Google Home アプリ: 同じアカウント

3. **トークンのリフレッシュ**

   - アプリを完全に削除
   - 再インストール
   - 新規で Google Sign-In

4. **API 有効化の確認**
   - HomeGraph API: 有効 ✅
   - Google Sign-In: 有効か確認

## デバッグ用ログ追加

問題が続く場合は、以下のログを追加して原因を特定：

```swift
// GoogleHomeService.swift
print("🔍 Debug Info:")
print("   Bundle ID: \(Bundle.main.bundleIdentifier ?? "none")")
print("   Team ID: \(Bundle.main.infoDictionary?["TeamIdentifierPrefix"] as? String ?? "none")")
print("   App Groups: \(FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.com.tao.test.smarthomeApp") != nil)")
```
