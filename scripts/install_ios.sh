#!/usr/bin/env bash
# つながっている iPhone に、Release 版を上書きで入れる（登録した契約は残る）
#
# iPhone は自動で選ぶ。2台以上つながっているときは DEVICE=<UDID> で指定する。
set -euo pipefail

cd "$(dirname "$0")/.."

BUNDLE_ID=io.github.haino357.subscriptionmanager
DERIVED_DATA=${DERIVED_DATA:-build/DerivedData}
APP="$DERIVED_DATA/Build/Products/Release-iphoneos/SubscriptionManager.app"
STORE='Library/Application Support/default.store'

step() { printf '\n\033[36m==> %s\033[0m\n' "$1"; }
fail() { printf '\033[31m%s\033[0m\n' "$1" >&2; exit 1; }

find_device() {
  if [ -n "${DEVICE:-}" ]; then
    echo "$DEVICE"
    return
  fi
  local json=build/devices.json
  mkdir -p build
  xcrun devicectl list devices --json-output "$json" >/dev/null 2>&1 || fail '端末の一覧を取得できませんでした'
  python3 - "$json" <<'PY'
import json, sys
devices = json.load(open(sys.argv[1]))['result']['devices']
found = [
    d for d in devices
    if d['hardwareProperties'].get('reality') == 'physical'
    and d['hardwareProperties'].get('deviceType') == 'iPhone'
    and d['connectionProperties'].get('tunnelState') == 'connected'
]
if len(found) != 1:
    names = ', '.join(d['deviceProperties'].get('name', '?') for d in found) or 'なし'
    sys.exit(f'つながっている iPhone が1台ではありません（{names}）。DEVICE=<UDID> で指定してください')
print(found[0]['hardwareProperties']['udid'])
PY
}

# 契約の保存先の大きさと更新日時（アプリが入っていなければ空）
store_info() {
  xcrun devicectl device info files --device "$1" --domain-type appDataContainer \
    --domain-identifier "$BUNDLE_ID" 2>/dev/null | grep -E "$STORE( |\$)" || true
}

step 'iPhone を探す'
device=$(find_device)
echo "$device"

step 'Release 版をビルド'
xcodebuild -project SubscriptionManager.xcodeproj -scheme SubscriptionManager \
  -configuration Release -destination 'generic/platform=iOS' \
  -derivedDataPath "$DERIVED_DATA" -allowProvisioningUpdates -quiet build

plist="$APP/Info.plist"
bundle=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$plist")
[ "$bundle" = "$BUNDLE_ID" ] || fail "ID が違います: ${bundle}（${BUNDLE_ID} のはず）"
echo "$bundle $(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$plist") ($(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$plist"))"

before=$(store_info "$device")

step 'iPhone に入れる（データはそのまま）'
# 失敗したら、set -e によりここで止まる
xcrun devicectl device install app --device "$device" "$APP"

after=$(store_info "$device")
if [ -n "$before" ] && [ "$before" != "$after" ]; then
  printf '入れる前: %s\n入れた後: %s\n' "$before" "${after:-（なし）}"
  fail '契約の保存先が、入れる前と変わりました。アプリを開いて確認してください'
fi

step '完了'
if [ -n "$before" ]; then
  echo '契約のデータ: 入れる前と同じ'
else
  echo '契約のデータ: なし（はじめてのインストール、またはまだ開いていない）'
fi
