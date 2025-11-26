# Google Home SDK 認証エラー解決ガイド（実機版）

## 実機でも認証エラーが発生する場合の対処法

### 1. Google Home Developer Console の確認

**重要**: Google Home SDK を使用するには、Developer Console でプロジェクトを作成する必要があります。

1. [Google Home Developer Console](https://console.home.google.com/) にアクセス
2. tao.dama.art@gmail.com でログイン
3. 以下を確認：
   - プロジェクトが存在するか？
   - 存在しない場合は「Create Project」をクリック

### 2. プロジェクトの作成手順

Developer Console でプロジェクトを作成する場合：

```
1. "Create Project" をクリック
2. Project Name: smarthomeApp
3. Company Name: 任意（個人開発の場合は自分の名前）
4. Project Type: "Development" を選択
5. "Create" をクリック
```

### 3. OAuth 設定の確認

Google Cloud Console で：

1. 正しいプロジェクトが選択されているか確認
2. OAuth 2.0 Client ID の設定を確認：
   - Bundle ID: `com.tao.test.smarthomeApp` （大文字小文字も完全一致）
   - Team ID: 正しく設定されているか

### 4. API の有効化確認

Google Cloud Console で以下の API が有効か確認：

```
APIs & Services > Library で検索して有効化：
- Google Home API
- Google Sign-In API
- HomeGraph API（念のため）
```

### 5. テストユーザーの追加

Google Home Developer Console で：

1. プロジェクトを選択
2. "Settings" または "Users" タブ
3. "Add Test User" で tao.dama.art@gmail.com を追加

### 6. デバッグ用の追加コード

一時的に以下のコードを追加して、詳細なエラー情報を取得：

```swift
// GoogleHomeService.swift の connect() メソッドに追加
print("🔍 Debug: Bundle ID = \(Bundle.main.bundleIdentifier ?? "nil")")
print("🔍 Debug: Client ID = \(GoogleAuthConfig.shared.clientId)")
print("🔍 Debug: User = \(tokenManager.getUserEmail() ?? "nil")")
```

## エラー別の対処法

### gRPC Code=3 (INVALID_ARGUMENT)

- **原因**: プロジェクト未作成、またはプロジェクト設定の不備
- **対処**: 上記の手順 1-5 を確認

### Permission Denied

- **原因**: テストユーザーとして登録されていない
- **対処**: 手順 5 でユーザーを追加

### Unauthenticated

- **原因**: トークンの期限切れ
- **対処**: サインアウトして再度サインイン

## 代替案

もし Developer Console にアクセスできない、またはプロジェクトを作成できない場合：

1. **Developer Program への参加申請**

   - https://developers.home.google.com/ から申請
   - 承認まで数日かかる場合があります

2. **REST API の使用**

   - 既に作成した GoogleHomeRESTService.swift を使用
   - ただし、機能は制限されます

3. **旧 API の使用**
   - Smart Home API（非推奨）を試す
   - ただし、新機能は使用できません

## 確認事項チェックリスト

- [ ] Google Home Developer Console にアクセスできる
- [ ] プロジェクトが作成されている
- [ ] Bundle ID が正確に一致している
- [ ] 必要な API が有効化されている
- [ ] テストユーザーが登録されている
- [ ] Google Home アプリと同じアカウントでログイン

これらをすべて確認しても解決しない場合は、Google サポートへの問い合わせが必要です。
