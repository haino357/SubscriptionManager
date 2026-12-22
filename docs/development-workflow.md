# 開発の仕組みの記録

開発の手間を減らすために入れた仕組みと、その理由の記録。[book_manager](https://github.com/haino357/book_manager) の構成を、Swift / Xcode に合わせて取り入れた。仕組みを足したり変えたりしたら、ここも直す。

## CI（`.github/workflows/ci.yml`）

`main` への PR と push のたびに実行する。

| 確認 | コマンド |
|---|---|
| 整形漏れと書き方 | `make format-check` |
| テスト（macOS） | `make test` |
| iOS のビルド | `make build-ios` |
| macOS の Release ビルド | `make build-release` |

- **Xcode のバージョン**は `.xcode-version` から読み、手元と CI でそろえる。整形の結果も Xcode のバージョンで変わるため。上げるときは、[`xcode-27` の一覧](https://github.com/actions/runner-images/blob/main/images/macos/xcode-27-arm64-Readme.md)にあるバージョンを書く
- **iOS のテストは CI で実行しない**。公開リポジトリの `xcode-27` では、起動したシミュレータが重いまま戻らず、テストが止まることがある（[runner-images#15553](https://github.com/actions/runner-images/issues/15553)）。テストの対象は iOS・macOS で共通のコードなので、macOS のテストと iOS のビルドで代える。iOS だけの処理を変えたときは、手元で `make test-ios` を実行する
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

## AI 向けのルール

規約は `CLAUDE.md` にだけ書く。`.github/copilot-instructions.md` は、それを読むよう案内するだけにする（2か所に書くとずれていくため）。

## book_manager にあって、まだ入れていないもの

| 仕組み | 理由 |
|---|---|
| 開発用と本番のアプリの分離 | 普段使いを始め、試しのビルドとデータを分けたくなったら入れる |
| GitHub Pages（紹介・プライバシーポリシーなど） | ストアに出すと決めてから作る |
