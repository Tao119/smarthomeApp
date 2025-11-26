# 現在できる確認事項

## 1. Google Cloud Console での確認

### OAuth 2.0 Client ID の詳細確認

1. https://console.cloud.google.com/apis/credentials
2. iOS クライアント ID をクリック
3. 以下を確認：
   - Bundle ID: `com.tao.test.smarthomeApp`（大文字小文字も完全一致）
   - Team ID: 現在の Team ID（無料アカウントのもの）

### Team ID の確認方法

Xcode で確認：

1. プロジェクト設定 → Signing & Capabilities
2. Team 欄に表示されているチーム名の下にある ID

または、ターミナルで：

```bash
security find-identity -p codesigning -v
```

## 2. Google Home アプリの確認

1. iPhone で Google Home アプリを開く
2. アカウント: tao.dama.art@gmail.com
3. 確認事項：
   - 家が作成されているか
   - デバイスが登録されているか
   - デバイスの種類（Matter/Google 製品/サードパーティ）

## 3. エラーの詳細分析

gRPC Error Code=3 の具体的な原因を特定するため：

### A. プロジェクト ID の確認

- Google Cloud Console: プロジェクト ID
- Google Home Developer Console: smarthome-mvp-matter

これらは同じである必要はありませんが、関連付けが必要な場合があります。

### B. API キーの制限

Google Cloud Console → APIs & Services → Credentials

- API キーに制限がかかっていないか確認
- Bundle ID 制限が正しく設定されているか

### C. サービスアカウントの確認

もしサービスアカウントを使用している場合：

- 適切な権限が付与されているか
- HomeGraph API へのアクセス権限があるか

## 4. 代替テスト方法

### REST API での直接テスト

cURL や Postman を使用して、REST API が動作するか確認：

```bash
# アクセストークンを取得後
curl -X GET \
  'https://homegraph.googleapis.com/v1/devices' \
  -H 'Authorization: Bearer YOUR_ACCESS_TOKEN' \
  -H 'Content-Type: application/json'
```

これが動作すれば、認証と API 有効化は正しく設定されています。

## 5. 予想される問題

現在のエラーは以下の組み合わせと思われます：

1. **App Groups エラー**: 無料開発者アカウントの制限
2. **gRPC Error Code=3**: 以下のいずれか
   - Bundle ID/Team ID の不一致
   - Google Home アプリにデバイスがない
   - SDK が期待する設定が不足

Apple Developer Program 登録後、App Groups エラーが解消されれば、
gRPC Error Code=3 も解決する可能性が高いです。
