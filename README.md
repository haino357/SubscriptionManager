# SubscriptionManager（サブスク管理）

契約中のサブスクリプション、料金、次回支払日をまとめて確認する iOS / macOS アプリです。
まず自分用の最小版として作ります。

元の Issue: [サブスク管理アプリを作る](https://github.com/haino357/PrivateKnowldgeNote/issues/404)

## 構成

| 項目 | 内容 |
| --- | --- |
| 対象 | iOS 17 以降 / macOS 14 以降（1つのターゲットで両対応） |
| UI | SwiftUI |
| 保存 | SwiftData（これから追加） |
| 同期 | iCloud（CloudKit）。ローカル保存で動いてから追加を判断 |
| Bundle ID | `io.github.haino357.subscriptionmanager` |
| 開発環境 | Xcode 27 |

## 設計の方針

- SwiftData のモデルは、後から CloudKit 同期を足せる形にする。
  - 全プロパティにデフォルト値を付けるか Optional にする
  - `@Attribute(.unique)` は使わない
  - リレーションは Optional にする
- 月額・年額換算と次回支払日の計算は、画面から切り離してテストを付ける。

## テスト

```bash
xcodebuild test -project SubscriptionManager.xcodeproj -scheme SubscriptionManager -destination 'platform=macOS'
```
