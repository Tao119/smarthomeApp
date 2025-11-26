# Home APIs（Beta）移行手順

## 🚀 Home APIs（Beta）とは

Google Home APIs（Beta）は 2025 年 1 月にパブリックベータを開始した最新のスマートホーム API 群です。
HomeGraph API よりも高速で、より多くのデバイスに対応し、申請不要で開発できます。

## ✅ 利点

- **申請不要**: Beta 期間中は審査・申請不要
- **750M+デバイス**: HomeGraph より広範囲のデバイス対応
- **高速制御**: ローカル制御で 3 倍高速化
- **Matter 対応**: Matter 標準の直接サポート
- **100 ユーザーテスト**: ベータ期間中の制限
- **iOS 対応**: 近日中に iOS 版もリリース

## 📋 設定手順

### 1. Google Cloud Console 設定

現在のプロジェクト設定をそのまま使用可能：

- プロジェクト ID: `smarthome-mvp-project`
- OAuth Client ID: 既存の設定を使用
- 追加の API 有効化は不要

### 2. OAuth 設定

```bash
# 必要なスコープ（Home APIs用）
https://www.googleapis.com/auth/assistant-sdk-prototype
```

**注意**: HomeGraph API スコープから変更されます。

### 3. iOS SDK 統合

```swift
// Home APIs iOS SDK（近日リリース）
import GoogleHomeAPI

class HomeAPIService {
    private let client = GoogleHomeAPIClient()

    func authenticateWithHomeAPI() async {
        // Home APIs専用の認証フロー
        // 詳細はiOS SDK リリース時に提供
    }

    func discoverDevices() async throws -> [HomeDevice] {
        // 750M+デバイスへのアクセス
        return try await client.devices.list()
    }
}
```

## 🔧 現在のプロジェクトでの準備

### すぐにできること：

1. **OAuth 同意画面の準備**

   - 現在の HomeGraph 設定をそのまま使用
   - テストユーザーは継続利用可能

2. **プロジェクト構造の準備**

   - 現在のアーキテクチャを Home APIs 対応に準備
   - HomeGraphService の代わりに HomeAPIService を準備

3. **iOS SDK 待機**
   - Home APIs iOS SDK のリリースを待つ
   - 2025 年春リリース予定

## 📱 移行スケジュール

### Phase 1: 準備（現在）

- ✅ プロジェクト構造整備
- ✅ OAuth 設定維持
- ✅ Home APIs 情報収集

### Phase 2: SDK 統合（iOS SDK リリース後）

- 🔄 Home APIs iOS SDK 導入
- 🔄 認証フローを Home APIs 対応に変更
- 🔄 デバイス制御を Home APIs 使用に変更

### Phase 3: テスト（移行完了後）

- 🔄 100 ユーザーでのベータテスト
- 🔄 750M+デバイスへのアクセステスト
- 🔄 パフォーマンス向上の確認

## 📞 現在の判断

### オプション 1: Home APIs 待機（推奨）

- **メリット**: 最新技術、最高のパフォーマンス、申請不要
- **デメリット**: iOS SDK リリース待ち（数ヶ月）

### オプション 2: HomeGraph + テストユーザー（即座）

- **メリット**: 今すぐ開発開始可能、100 ユーザーテスト
- **デメリット**: 制限付きスコープ、将来的な移行必要

## 💡 推奨アプローチ

1. **今すぐ**: HomeGraph + テストユーザーで開発開始
2. **短期**: Home APIs iOS SDK リリースまで機能開発継続
3. **移行**: iOS SDK 準備完了後に Home APIs に移行

これにより開発の遅延なく、最終的に最新の Home API を使用できます。
