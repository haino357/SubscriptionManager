---
description: PR のマージ後に main を最新にし、マージ済みのローカルブランチを消して報告する
allowed-tools: Bash(make after-merge), Bash(git log:*), Bash(git status:*), Bash(gh pr list:*), Bash(gh pr view:*)
---

`make after-merge` を実行して結果を報告する。手順そのものは `scripts/after_merge.sh` に任せ、ここで手順を増やしたり、別の方法で同じことをしたりしない。

## 報告すること（日本語）

うまくいったとき:
- 取り込んだ PR の番号とタイトル、今の main のコミット（`git log --oneline -1`）
- 消したブランチ
- 取り込んだ PR の内容から、アプリで試すとよいこと（1〜3個）

止まったとき（スクリプトが赤い文字で理由を出して終わる）:
- **コミットしていない変更がある**: `git status` で何が変わっているかを見せる。勝手にコミット・破棄しない
- **今のブランチの PR がマージされていない**: `gh pr view` で PR の状態を見せる

## してはいけないこと

- PR をマージする、push する
- 止まった原因を直すために、ユーザーに聞かずにファイルを変える・コミットする・ブランチを消す
