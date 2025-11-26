# Google Home SDK 設定チェックリスト

## ✅ 必須確認項目

### 1. Google Cloud Console

- [ ] プロジェクトが存在する
- [ ] Bundle ID が `com.tao.test.smarthomeApp` と完全一致（大文字小文字も）
- [ ] 以下の API が有効:
  - [ ] Google Home API
  - [ ] Google Sign-In API
  - [ ] HomeGraph API（念のため）

### 2. Google Home Developer Console

- [ ] https://console.home.google.com/ にアクセス可能
- [ ] プロジェクトが作成済み
- [ ] Matter Integration 設定済み（必須ではないが推奨）
- [ ] テストユーザーとして tao.dama.art@gmail.com が登録済み

### 3. OAuth 設定

- [ ] Client ID: 777529838280-lmhf537jlcm7hkmqe1toc789ppi35jr0.apps.googleusercontent.com
- [ ] Redirect URI 設定済み
- [ ] iOS URL Scheme が正しい

### 4. Google Home アプリ

- [ ] 同じアカウント（tao.dama.art@gmail.com）でログイン
- [ ] 「池ノ上」という家が存在
- [ ] 照明デバイスが登録済み

## 🔧 トラブルシューティング

### エラー: "Request contains an invalid argument"

このエラーは通常、以下のいずれかを示します：

1. **プロジェクト未作成**: Google Home Developer Console でプロジェクトが作成されていない
2. **API 未有効化**: 必要な API が有効化されていない
3. **権限不足**: Developer Program への参加が必要
4. **設定の不一致**: Bundle ID や Client ID の不一致

### 推奨アクション

1. **Developer Program への参加**

   ```
   https://developers.home.google.com/
   → "Join the Developer Program"
   → 申請フォームを送信
   ```

2. **新しいプロジェクトの作成**

   - Google Cloud Console で新規プロジェクト作成
   - 全ての API を再度有効化
   - 新しい OAuth Client ID を作成

3. **サポートへの問い合わせ**
   - Google Home Developer Support に問い合わせ
   - エラーログを添付

## 📝 デバッグ情報収集

アプリ実行時に以下の情報を収集：

```
Bundle ID: com.tao.test.smarthomeApp
Client ID: 777529838280-lmhf537jlcm7hkmqe1toc789ppi35jr0
User: tao.dama.art@gmail.com
Error: gRPC Code 3 (INVALID_ARGUMENT)
SDK: Google Home APIs for iOS
```

この情報を Google サポートに提供すると、問題解決が早くなります。
