# CLAUDE.md

このファイルは Claude Code がプロジェクトを理解するためのガイドです。

## プロジェクト概要

契約中のサブスク、料金、次回支払日をまとめて確認する SwiftUI アプリ。1つのターゲットで iOS 17 以降と macOS 14 以降に対応する。保存は SwiftData で、端末の中だけに置く。

## 開発環境

- Xcode のバージョンは `.xcode-version` に従う
- 外部パッケージや追加のツールは使わない。整形は Xcode 付属の swift-format（設定は `.swift-format`）

## よく使うコマンド

```bash
make check         # CI と同じ確認（整形・macOS のテスト・iOS のビルド・Release ビルド）
make format        # コード整形（CI で整形漏れがあると失敗）
make test          # macOS でテスト（個別: TARGET=PaymentScheduleTests）
make test-ios      # iOS シミュレータでテスト（CI では実行しない）
make run           # macOS でアプリを起動
make install-ios   # つながっている iPhone に Release 版を上書きで入れる（普段使いのデータが入っているので、明示されたときだけ使う）
make after-merge   # PR のマージ後: main を最新に・マージ済みブランチ削除
```

仕組みと理由は `docs/development-workflow.md` に記録している。仕組みを足したり変えたりしたら、そこも直す。

## 構成

```
SubscriptionManager/
├── Models/            → SwiftData のモデルと、請求周期・通貨
├── Logic/             → 計算・表示の書式・入力の検証（画面に依存しない）
├── Notifications/     → 通知の設定・許可・OS への予約（何をいつ知らせるかは Logic/NotificationPlan）
├── Views/             → 一覧の行、登録・編集フォーム、通知の設定画面、プレビュー用データ
├── ContentView.swift  → 一覧画面
└── SubscriptionManagerApp.swift
```

フォルダに置いたファイルは自動でターゲットに入る（`project.pbxproj` に書き足さない）。

## 守ること

### モデル（後から CloudKit 同期を足せる形にする）

- 全プロパティにデフォルト値を付けるか Optional にする
- `@Attribute(.unique)` は使わない
- リレーションは Optional にする
- 公開後は、保存済みのデータが読めなくなる変更（プロパティ名や型の変更）に注意する

### 計算

- 計算と検証は `Logic/` に置き、テストを付ける。「今日」・暦・地域は引数で受け取り、テストで固定できるようにする
- 金額は `Decimal` を使う（`Double` は使わない）。丸めるのは表示するときだけ
- 次回支払日は、登録した支払日から数える。前回の支払日から数えたり、登録した支払日を次の日付で上書きしたりしない（31日払いが28日払いに変わってしまうため）
- 通貨は換算せず、通貨別に合計する

### 画面

- iOS と macOS の両方で確かめる。片方にしかない API は `#if os(iOS)` などで分ける
- プレビュー用のデータは `#if DEBUG` の中に置き、使う側の `#Preview` も `#if DEBUG` で囲む（囲まないと Release ビルドが失敗する）

## Git 規約

- ベースブランチ: `main`
- ブランチ命名: `feature/機能名`, `fix/バグ内容`, `refactor/対象`, `docs/内容`, `chore/内容`
- コミットメッセージ・PR のタイトル: `種別: 変更内容の要約`（feat / fix / docs / refactor / test / chore）

## 言語

- コード（変数名・関数名・型名）: 英語
- UI テキスト・コメント・ドキュメント・PR レビュー: 日本語
