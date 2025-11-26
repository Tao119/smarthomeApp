# Google Home Developer Program 参加手順

## 現在の状況

- ✅ Google Cloud Console 設定完了
- ✅ OAuth 設定完了（スコープ: home.platform.selected.devices）
- ✅ テストユーザー登録済み
- ❌ Google Home Developer Console にアクセスできない

## Google Home Developer Program への参加

### 1. 申請ページへアクセス

[https://developers.home.google.com/](https://developers.home.google.com/)

### 2. "Request access to preview"をクリック

### 3. 申請フォームに記入

以下の情報を入力：

- **Email**: tao.dama.art@gmail.com
- **Company/Organization**: 個人開発の場合は自分の名前
- **Project Description**:
  ```
  Building an iOS app to control Google Home devices using the new Google Home APIs for iOS SDK.
  The app will allow users to view and control their smart home devices.
  ```
- **Use Case**: Smart Home Control
- **Timeline**: Immediate development

### 4. 承認を待つ

- 通常 1-3 営業日で承認されます
- 承認メールが届きます

## 承認後の手順

### 1. Google Home Developer Console にアクセス

承認後、[https://console.home.google.com/](https://console.home.google.com/) にアクセスできるようになります。

### 2. プロジェクトを作成

```
1. "Create Project"をクリック
2. Project Name: smarthomeApp
3. Project Type: Development
4. "Create"をクリック
```

### 3. プロジェクト設定

```
1. Project Settings > OAuth
2. Client ID: 777529838280-lmhf537jlcm7hkmqe1toc789ppi35jr0
3. Bundle ID: com.tao.test.smarthomeApp
4. Save
```

## 一時的な回避策

Developer Program 承認待ちの間：

### 1. REST API を使用

```swift
// GoogleHomeService.swift を一時的に修正
func connect() async throws {
    print("⚠️ Using REST API fallback due to Developer Console access")
    // REST APIを使用した実装に切り替え
    let restService = GoogleHomeRESTService()
    // ... REST API実装
}
```

### 2. モックデータで開発継続

```swift
// 開発中はモックデータを使用
#if DEBUG
let useMockData = !isGoogleHomeDeveloperProgramApproved
#endif
```

### 3. Smart Home API（旧 API）を試す

Google Assistant SDK や旧 Smart Home API を使用する方法もありますが、機能が制限されます。

## エラーの原因

`gRPC Code=3 (INVALID_ARGUMENT)` エラーは、以下の理由で発生しています：

1. **Google Home Developer Console でプロジェクトが未作成**

   - Google Cloud Console の設定だけでは不十分
   - Home Developer Console での追加設定が必要

2. **Developer Program への未参加**
   - ベータ版の SDK を使用するには参加が必須
   - 承認プロセスが必要

## 推奨アクション

1. **今すぐ**: Developer Program に申請
2. **承認待ちの間**: REST API またはモックデータで開発継続
3. **承認後**: Developer Console でプロジェクト作成

これで問題が解決するはずです。
