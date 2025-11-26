# プロビジョニングプロファイル更新手順

## 1. Apple Developer Portal での作業

### App ID の確認と更新

1. https://developer.apple.com にログイン
2. "Certificates, Identifiers & Profiles" をクリック
3. 左メニューから "Identifiers" を選択
4. "com.tao.test.smarthomeApp" を見つけてクリック
5. "Capabilities" タブで以下を確認：
   - ✓ App Groups が有効になっている
   - App Groups をクリックして "Configure" ボタンを押す
   - "group.com.tao.test.smarthomeApp" を選択または作成
6. "Save" をクリック

### プロビジョニングプロファイルの再生成

1. 左メニューから "Profiles" を選択
2. 既存のプロファイルを見つける（開発用）
3. プロファイルをクリックして "Edit" を選択
4. 何も変更せずに "Generate" をクリック（これで App Groups 設定が反映される）
5. "Download" をクリックしてダウンロード

## 2. Xcode での作業

### プロビジョニングプロファイルの更新

1. ダウンロードしたプロファイルをダブルクリック（自動的に Xcode にインストールされる）
2. Xcode でプロジェクトを開く
3. プロジェクトナビゲーターで "smarthomeApp" を選択
4. "Signing & Capabilities" タブを開く
5. "Provisioning Profile" のドロップダウンから新しいプロファイルを選択

### 別の方法（自動管理）

1. "Signing & Capabilities" タブで
2. "Automatically manage signing" のチェックを外す
3. 再度チェックを入れる
4. Xcode が自動的に新しいプロファイルを取得

### クリーンビルド

1. Product → Clean Build Folder (Shift+Cmd+K)
2. Product → Build (Cmd+B)

## トラブルシューティング

### エラーが出る場合

1. Xcode を再起動
2. ~/Library/MobileDevice/Provisioning Profiles/ の古いプロファイルを削除
3. Xcode → Preferences → Accounts → Download Manual Profiles

### App Groups エラーが続く場合

1. 実機を Mac に接続
2. Window → Devices and Simulators
3. 実機を選択して "Delete App" でアプリを削除
4. 再度ビルド＆実行
