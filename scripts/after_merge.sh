#!/usr/bin/env bash
# PR をマージしたあとに、main を最新にし、マージ済みのローカルブランチを消す
set -euo pipefail

cd "$(dirname "$0")/.."

step() { printf '\n\033[36m==> %s\033[0m\n' "$1"; }
fail() { printf '\033[31m%s\033[0m\n' "$1" >&2; exit 1; }

if [ -n "$(git status --porcelain)" ]; then
  fail 'コミットしていない変更があります。コミットするか片付けてから実行してください'
fi

branch=$(git branch --show-current)
if [ "$branch" != main ]; then
  step "今のブランチ（${branch}）の PR がマージ済みか確認"
  state=$(gh pr view "$branch" --json state -q .state 2>/dev/null || true)
  if [ "$state" != MERGED ]; then
    fail "${branch} の PR はマージされていません（${state:-PR なし}）"
  fi
  echo 'マージ済み'
fi

step 'main に切り替えて最新を取り込む'
git checkout -q main
git fetch -q --prune origin
git merge --ff-only origin/main
git log --oneline -1

step 'マージ済みのローカルブランチを消す'
merged=$(git branch --merged origin/main --format='%(refname:short)' | grep -vxE 'main|develop' || true)
if [ -z "$merged" ]; then
  echo '消すブランチはありません'
else
  echo "$merged" | xargs git branch -d
fi

step '完了'
