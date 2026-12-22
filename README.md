# SubscriptionManager（サブスク管理）

[![CI](https://github.com/haino357/SubscriptionManager/actions/workflows/ci.yml/badge.svg)](https://github.com/haino357/SubscriptionManager/actions/workflows/ci.yml)

契約中のサブスクリプション、料金、次回支払日をまとめて確認する iOS / macOS アプリです。
まず自分用の最小版として作ります。

元の Issue: [サブスク管理アプリを作る](https://github.com/haino357/PrivateKnowldgeNote/issues/404)

## 構成

| 項目 | 内容 |
| --- | --- |
| 対象 | iOS 17 以降 / macOS 14 以降（1つのターゲットで両対応） |
| UI | SwiftUI |
| 保存 | SwiftData（端末内のみ） |
| 同期 | iCloud（CloudKit）。ローカル保存で動いてから追加を判断 |
| Bundle ID | `io.github.haino357.subscriptionmanager` |
| 開発環境 | Xcode（バージョンは [.xcode-version](.xcode-version)） |

## 設計の方針

- SwiftData のモデルは、後から CloudKit 同期を足せる形にする。
  - 全プロパティにデフォルト値を付けるか Optional にする
  - `@Attribute(.unique)` は使わない
  - リレーションは Optional にする
- 月額・年額換算と次回支払日の計算は、画面から切り離してテストを付ける。

## 開発

`make` でコマンドの一覧が出ます。PR を出す前に `make check` を実行してください。

| コマンド | 内容 |
| --- | --- |
| `make run` | macOS でアプリを起動 |
| `make test` | macOS でテスト |
| `make test-ios` | iOS シミュレータでテスト |
| `make install-ios` | つながっている iPhone に Release 版を入れる（データは残る） |
| `make format` | コード整形 |
| `make check` | CI と同じ確認をまとめて実行 |

- 開発の流れ: [CONTRIBUTING](.github/CONTRIBUTING.md)
- CI などの仕組みと理由: [docs/development-workflow.md](docs/development-workflow.md)
