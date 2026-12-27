# 開発の仕組みの記録

開発の手間を減らすために入れた仕組みと、その理由の記録。[book_manager](https://github.com/haino357/book_manager) の構成を、Swift / Xcode に合わせて取り入れた。仕組みを足したり変えたりしたら、ここも直す。

## CI（`.github/workflows/ci.yml`）

`main` への PR と push のたびに実行する。文書など、ビルドに関わらないファイルだけの変更では実行しない（PR に CI の結果が出ない）。

| 確認 | コマンド |
|---|---|
| 整形漏れと書き方 | `make format-check` |
| テスト（macOS） | `make test` |
| iOS のビルド | `make build-ios` |
| macOS の Release ビルド | `make build-release` |

- **Xcode のバージョン**は `.xcode-version` から読み、手元と CI でそろえる。整形の結果も Xcode のバージョンで変わるため。上げるときは、[`xcode-27` の一覧](https://github.com/actions/runner-images/blob/main/images/macos/xcode-27-arm64-Readme.md)にあるバージョンを書く
- **iOS のテストは CI で実行しない**。公開リポジトリの `xcode-27` では、起動したシミュレータが重いまま戻らず、テストが止まることがある（[runner-images#15553](https://github.com/actions/runner-images/issues/15553)）。テストの対象は iOS・macOS で共通のコードなので、macOS のテストと iOS のビルドで代える。iOS だけの処理を変えたときは、手元で `make test-ios` を実行する
- **マシンの割り当て待ち**: 処理は約2分で終わるが、`xcode-27` のマシンの割り当てに10分以上かかることがある（2026-12-23 までの12回のうち、5分以上待ったのが5回。うち2回は15分で打ち切られて失敗）。`macos-26` には Xcode 27 がないので移せない。待つ回数を減らすため、ジョブは分けずに1つにまとめている
- **自動のやり直し**（`.github/workflows/ci-retry.yml`）: マシンが割り当てられず、何も実行されないまま失敗したときだけ、CI をやり直す。テストやビルドの失敗はやり直さない
- **Release ビルド**は、Debug でだけ通るコードを見つけるために入れている

## Makefile

`make` と打つと一覧が出る。CI も同じコマンドを使うので、`make check` が通れば CI も通る見込みになる。

## iPhone に入れる（`make install-ios`）

つながっている iPhone に、Release 版を上書きで入れる。手順は `scripts/install_ios.sh` にだけ書く。

- つながっている iPhone が1台なら自動で選ぶ（2台以上なら `DEVICE=<UDID>`）
- `devicectl` で上書きするので、登録した契約は残る。入れる前と後で保存先のファイルを比べ、変わっていたら知らせる
- 署名は開発チームを使った自動署名。別の Apple アカウントで入れるときは、`project.pbxproj` の `DEVELOPMENT_TEAM` と Bundle ID を変える
- macOS のビルドは開発チームを使わず、手元だけで動く署名のまま（CI には証明書がないため）

## マージ後の作業（`make after-merge`）

`main` を最新にし、マージ済みのローカルブランチを消す。Claude Code からは `/after-merge` で実行できる。手順は `scripts/after_merge.sh` にだけ書く。コミットしていない変更があるとき、今のブランチの PR がマージされていないときは、何もせずに止まる。

## GitHub

- **Dependabot**（`.github/dependabot.yml`）: GitHub Actions の更新の PR を毎週作る
- **Issue・PR のテンプレート**: 空の Issue は作れないようにし、バグ報告・機能リクエストの型を使う
- **CODEOWNERS**: PR のレビュアーを自動で付ける

## Issue とプロジェクトの運用

Issue は、プロジェクト「[subscription manager project](https://github.com/users/haino357/projects/5)」（非公開）で管理する。項目・表示・自動化は、book_manager のプロジェクトを複製してそろえた。

- **Status**: Backlog → Ready → In progress → In review → Done。追加すると Backlog、Issue を閉じると Done になる
- **Priority**（重要さ）: P0 = すぐに直す不具合・データが消えるおそれ / P1 = 使う人がよく困るもの・次のリリースに要るもの / P2 = あると良いもの
- **Size**（手間）: XS = 1か所の小さな直し / S = 1機能の中の直し / M = 複数のファイルやモデルの変更 / L = 複数の画面・新しい仕組み / XL = 段階に分けるべき大きさ
- **期限のラベル**: いつまでに手を付けるかで選ぶ。Priority の P1・P2 とは別のもの

  | ラベル | 期限 |
  |---|---|
  | `priority:P1` | 本日中 |
  | `priority:P2` | 3日以内 |
  | `priority:P3` | 1週間以内 |
  | `priority:P4` | 2週間以内 |
  | `priority:P5` | 1ヶ月以内 |
  | `priority:long-term` | 期限なし |

- **Issue の本文**は「概要」「背景」「やること（チェックリスト）」「検討したが入れないもの」「関連Issue」の形にそろえ、判断の理由を後から追えるようにする
- **PR を作ったら**、閉じる Issue を「In review」にする

## AI 向けのルール

規約は `CLAUDE.md` にだけ書く。`.github/copilot-instructions.md` は、それを読むよう案内するだけにする（2か所に書くとずれていくため）。

## book_manager にあって、まだ入れていないもの

| 仕組み | 理由 |
|---|---|
| 開発用と本番のアプリの分離 | 普段使いを始め、試しのビルドとデータを分けたくなったら入れる |
| GitHub Pages（紹介・プライバシーポリシーなど） | ストアに出すと決めてから作る |
