# gRPC エラー (INVALID_ARGUMENT) トラブルシューティング

## エラー詳細

```
Error Domain=io.grpc Code=3 "UNKNOWN:Error received from peer {grpc_message:"Request contains an invalid argument.", grpc_status:3}"
```

このエラーは、Google Home SDK への認証情報が正しく設定されていない場合に発生します。

## 確認事項

### 1. Google Cloud Console の設定

1. [Google Cloud Console](https://console.cloud.google.com/)にアクセス
2. 正しいプロジェクトが選択されているか確認
3. **APIs & Services > Credentials**で以下を確認：
   - iOS OAuth 2.0 Client ID が作成されている
   - Bundle ID が`com.tao.test.smarthomeApp`と完全に一致
   - Team ID が正しく設定されている

### 2. Google Home API の有効化

1. **APIs & Services > Enabled APIs**で以下を確認：
   - "HOME API"が有効になっている
   - 他の必要な API（Google Sign-In API 等）も有効

### 3. Google Home アプリの設定

1. 同じ Google アカウント（tao.dama.art@gmail.com）でサインイン
2. 少なくとも 1 つの「家」が作成されている
3. 少なくとも 1 つのデバイスが登録されている

### 4. 実機での実行

- App Groups エラーが出ているため、実機での実行が必須
- Xcode で実機を選択してビルド

### 5. Bundle ID の確認

アプリ起動時のログで以下を確認：

```
🌐 Bundle ID: com.tao.test.smarthomeApp
```

これが Google Cloud Console の iOS Client 設定と完全に一致している必要があります。

## デバッグ手順

1. **アプリを完全に終了**
   - マルチタスクからアプリを削除
2. **Xcode で再ビルド**

   - Product > Clean Build Folder
   - 実機を選択して Run

3. **DebugView で確認**

   - 接続テストを実行
   - エラーメッセージの詳細を確認

4. **Google Sign-In の再実行**
   - 一度サインアウト
   - 再度サインイン

## よくある原因と解決策

### 原因 1: 異なる Google アカウント

- **解決**: Google Home アプリと同じアカウントでサインイン

### 原因 2: Bundle ID の不一致

- **解決**: Xcode と Google Cloud Console で Bundle ID を統一

### 原因 3: API が有効化されていない

- **解決**: Google Cloud Console で HOME API を有効化

### 原因 4: デバイスが登録されていない

- **解決**: Google Home アプリで少なくとも 1 つのデバイスを追加

### 原因 5: 開発者プログラムへの未参加

- **解決**: [Google Home Developer Program](https://developers.home.google.com/)に参加申請

## 次のステップ

上記を確認しても解決しない場合：

1. Google Cloud Console で新しい OAuth Client ID を作成
2. Info.plist の GIDClientID を更新
3. アプリを再ビルド

それでも解決しない場合は、Google Home SDK のサポートに問い合わせる必要があります。
