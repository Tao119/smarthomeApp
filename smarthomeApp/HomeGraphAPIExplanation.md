# Google Home API vs HomeGraph API の違い

## 概要

Google Home関連のAPIは複数あり、それぞれ異なる目的で使用されます：

## 1. Google Home APIs for iOS
- **用途**: iOSアプリからGoogle Homeデバイスを制御
- **提供元**: Google Home SDK（ローカルSDK）
- **特徴**: 
  - ネイティブiOS SDK
  - ローカルネットワーク経由でデバイスを制御
  - Home.connect()などのAPIを提供

## 2. HomeGraph API
- **用途**: Google Homeのデバイスグラフ（構造）にアクセス
- **提供元**: Google Cloud API
- **特徴**:
  - RESTful Web API
  - 家、部屋、デバイスの構造情報を管理
  - デバイスの状態を同期

## なぜHomeGraph APIが必要なのか

Google Home APIs for iOSは内部的にHomeGraph APIを使用しています：

```
[iOSアプリ] 
    ↓ Google Home SDK
[Google Home APIs for iOS]
    ↓ 内部的に呼び出し
[HomeGraph API] ← これが有効である必要がある
    ↓
[Google Homeのデバイス情報]
```

### 具体的な理由：

1. **デバイス構造の取得**
   - home.structures() → HomeGraph APIを使用
   - home.rooms() → HomeGraph APIを使用
   - home.devices() → HomeGraph APIを使用

2. **認証と権限**
   - HomeGraph APIが有効でないと、SDKは正しく認証できない
   - gRPC Error Code 3はこの認証エラーを示している

3. **データ同期**
   - Google Homeアプリのデバイス情報はHomeGraphに保存
   - SDKはこのデータにアクセスする必要がある

## 実際の流れ

1. アプリが `Home.connect()` を呼び出す
2. SDKが内部的にHomeGraph APIにアクセスしようとする
3. HomeGraph APIが無効だと「Invalid argument」エラーが返る
4. これがgRPC Code 3として表示される

## 結論

Google Home APIs for iOSを使用するには、バックエンドのHomeGraph APIが有効である必要があります。これは建物に例えると：

- Google Home APIs for iOS = 建物への入り口（SDK）
- HomeGraph API = 建物の中の部屋や設備（実際のデータ）

入り口があっても、中の設備（API）が使えなければ、建物は機能しません。

## 対処法

1. Google Cloud Consoleで「HomeGraph API」を検索
2. 「有効にする」をクリック
3. 数分待つ（APIの有効化には時間がかかる場合がある）
4. アプリを再実行

これでgRPC Error Code 3は解決するはずです。
