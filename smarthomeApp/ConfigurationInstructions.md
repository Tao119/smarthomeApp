# smarthomeApp 設定手順

## Xcode での設定

### 1. App Groups Capability の追加

1. Xcode でプロジェクトを開く
2. プロジェクトナビゲーターで "smarthomeApp" プロジェクトを選択
3. "Signing & Capabilities" タブを開く
4. "+ Capability" ボタンをクリック
5. "App Groups" を検索して追加
6. App Groups セクションで以下を設定：
   - ✓ group.com.tao.test.smarthomeApp

### 2. プロビジョニングプロファイルの更新

1. Apple Developer Portal にアクセス
2. Identifiers セクションで "com.tao.test.smarthomeApp" を確認
3. App Groups capability が有効になっていることを確認
4. Provisioning Profiles セクションで新しいプロファイルを作成
5. Xcode で新しいプロファイルをダウンロード

## Google Home Developer Console での設定

### 1. プロジェクトの確認

URL: https://console.home.google.com/projects/smarthome-mvp-matter

1. プロジェクトが正しく作成されているか確認
2. プロジェクトステータスが "Active" であることを確認

### 2. Google Cloud Project との連携

1. Settings > Cloud Project Integration
2. "Link Cloud Project" をクリック
3. Project ID: smarthome-mvp-matter を入力
4. OAuth 設定を確認：
   - Client ID: 777529838280-lmhf537jlcm7hkmqe1toc789ppi35jr0.apps.googleusercontent.com
   - iOS Bundle ID: com.tao.test.smarthomeApp

### 3. テストアカウントの追加

1. Settings > Test Users
2. "Add Test User" をクリック
3. tao.dama.art@gmail.com を追加
4. 権限を付与

### 4. API の有効化確認

1. APIs & Services セクション
2. 以下が有効になっているか確認：
   - Google Home API
   - Device Access API

## Google Cloud Console での確認

URL: https://console.cloud.google.com/

### 1. OAuth 同意画面の設定

1. APIs & Services > OAuth consent screen
2. 以下を確認：
   - App name: smarthome-mvp
   - User support email: 設定済み
   - Authorized domains: 必要に応じて追加
   - Test users: tao.dama.art@gmail.com

### 2. API の有効化

1. APIs & Services > Enabled APIs
2. 以下が有効か確認：
   - Google Home API
   - Google Sign-In

### 3. OAuth 2.0 Client ID の確認

1. APIs & Services > Credentials
2. iOS client ID の設定を確認：
   - Bundle ID: com.tao.test.smarthomeApp
   - Team ID: 正しく設定されているか

## トラブルシューティング

### gRPC Error Code 3 の解決

このエラーは通常、以下のいずれかが原因です：

1. **Google Home Developer Console でプロジェクトが正しく設定されていない**

   - プロジェクトが作成されているか確認
   - Cloud Project との連携が完了しているか確認

2. **テストユーザーとして登録されていない**

   - Developer Console でテストユーザーとして追加されているか確認

3. **Google Home アプリでの設定**

   - iPhone の Google Home アプリで同じアカウントでログインしているか確認
   - 少なくとも 1 つの「家」が設定されているか確認

4. **Bundle ID の不一致**
   - すべての場所で同じ Bundle ID（com.tao.test.smarthomeApp）が使用されているか確認

### App Groups エラーの解決

1. Xcode で正しく Capability が追加されているか確認
2. プロビジョニングプロファイルが最新か確認
3. 実機で実行する際、正しい開発者証明書が使用されているか確認

## 次のステップ

1. 上記の設定をすべて完了する
2. Xcode でクリーンビルド（Product > Clean Build Folder）
3. 実機でアプリを再実行
4. エラーログを確認し、問題が解決したか確認
