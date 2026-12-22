#!/bin/bash
#
# TestFlight へアップロードする（テスト → archive → 署名してアップロード）。
#
# 使い方:
#   scripts/testflight-upload.sh            # テスト → archive → アップロード
#   scripts/testflight-upload.sh --dry-run  # テスト → archive まで（アップロードしない）
#
# 前提:
#   - CURRENT_PROJECT_VERSION を前回アップロードした番号より上げて、コミット済みであること
#   - 署名とアップロードに App Store Connect の API キー（アクセス: Admin）を使う。
#     ~/.private_keys/asc-upload.env（リポの外。権限 600）に次の 3 行を置く:
#       ASC_KEY_PATH=<AuthKey_XXXX.p8 の絶対パス>
#       ASC_KEY_ID=<キー ID>
#       ASC_ISSUER_ID=<ASC の「統合」の Issuer ID>
#     App Manager のキーでは Cloud signing permission error で失敗した（2026-11-23）。
#     Admin のキーで、Xcode にログインせずに通った（2026-12-06、1.0 (4)）。
#   - キーが無いときは、Xcode → Settings → Accounts の Apple ID を使う
#     （この Mac ではログインの 24 分後に壊れていたことがある。2026-12-05）
#
# 環境変数:
#   WORK  ログと archive を置くディレクトリ（既定: 一時ディレクトリ）
#   SIM   テストに使うシミュレータの UDID（必須。ほかのセッションが使っていないものを選ぶ）
#   ASC_ENV  API キーの設定ファイル（既定: ~/.private_keys/asc-upload.env）

set -uo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
PROJ="$ROOT/app/RipiKin.xcodeproj"
PBX="$PROJ/project.pbxproj"
SCHEME=RipiKin
TEAM_ID=UUD4WPFJTD
ASC_URL=https://appstoreconnect.apple.com/apps/6850678453/testflight/ios
WORK=${WORK:-$(mktemp -d -t ripikin-upload)}
SIM=${SIM:?テストに使うシミュレータの UDID を SIM=... で渡してください}
DRY_RUN=0
[ "${1:-}" = "--dry-run" ] && DRY_RUN=1

fail() { echo "NG: $*" >&2; echo "ログ: $WORK" >&2; exit 1; }

# 0. 署名に使う API キー（無ければ Xcode のアカウント）
ASC_ENV=${ASC_ENV:-$HOME/.private_keys/asc-upload.env}
AUTH=()
if [ -f "${ASC_ENV}" ]; then
    # shellcheck disable=SC1090
    . "${ASC_ENV}"
    [ -n "${ASC_KEY_PATH:-}" ] && [ -n "${ASC_KEY_ID:-}" ] && [ -n "${ASC_ISSUER_ID:-}" ] \
        || fail "${ASC_ENV} に ASC_KEY_PATH・ASC_KEY_ID・ASC_ISSUER_ID の 3 つがそろっていません"
    [ -r "${ASC_KEY_PATH}" ] || fail "API キーのファイルが読めません: ${ASC_KEY_PATH}"
    AUTH=(-authenticationKeyPath "${ASC_KEY_PATH}" -authenticationKeyID "$ASC_KEY_ID" -authenticationKeyIssuerID "$ASC_ISSUER_ID")
    echo "署名: API キー（${ASC_ENV}）"
else
    echo "署名: Xcode のアカウント（${ASC_ENV} が無いため）"
fi

# 1. バージョンとビルド番号
version=$(grep -m1 'MARKETING_VERSION = ' "$PBX" | sed -E 's/.*= ([^;]+);/\1/')
builds=$(grep 'CURRENT_PROJECT_VERSION = ' "$PBX" | sed -E 's/.*= ([^;]+);/\1/' | sort -u)
[ "$(echo "$builds" | wc -l | tr -d ' ')" = "1" ] || fail "CURRENT_PROJECT_VERSION がターゲットごとに違います: $(echo $builds)"
echo "== $version ($builds) をアップロードします（ログ: ${WORK}）"

# 2. 未コミットの変更（アップロードしたビルドのソースを git に残すため）
if [ -n "$(git -C "$ROOT" status --porcelain)" ]; then
    if [ $DRY_RUN -eq 1 ]; then
        echo "注意: 未コミットの変更があります（dry-run なので続けます）"
    else
        fail "未コミットの変更があります。コミットしてから実行してください"
    fi
fi

# 3. テスト（0 件でも SUCCEEDED になることがあるので、件数も見る）
echo "-- テスト（${SIM}）"
xcodebuild test -project "$PROJ" -scheme "$SCHEME" -destination "platform=iOS Simulator,id=$SIM" \
    -derivedDataPath "$WORK/dd-test" -resultBundlePath "$WORK/test.xcresult" > "$WORK/test.log" 2>&1 \
    || fail "テストが通りません（test.log）"
count=$(xcrun xcresulttool get test-results summary --path "$WORK/test.xcresult" \
    | python3 -I -c "import json,sys; print(json.load(sys.stdin)['passedTests'])")
[ "${count:-0}" -gt 0 ] || fail "テストが 1 件も走っていません（test.log）"
echo "テスト $count 件が通りました"

# 4. archive
echo "-- archive"
xcodebuild -project "$PROJ" -scheme "$SCHEME" -destination 'generic/platform=iOS' \
    -derivedDataPath "$WORK/dd-archive" -archivePath "$WORK/app.xcarchive" -allowProvisioningUpdates ${AUTH[@]+"${AUTH[@]}"} archive \
    > "$WORK/archive.log" 2>&1 || fail "archive に失敗しました（archive.log）"
grep -E 'ARCHIVE SUCCEEDED' "$WORK/archive.log" | tail -1

# 4.5. アイコンと申告がアプリに入っているか（警告なしで抜けていたことがある。#14）
APP="$WORK/app.xcarchive/Products/Applications/RipiKin.app"
[ -f "$APP/Assets.car" ] || fail "アイコンの画像（Assets.car）がアプリに入っていません"
[ -f "$APP/PrivacyInfo.xcprivacy" ] || fail "PrivacyInfo.xcprivacy がアプリに入っていません"
plutil -extract CFBundleIcons json -o /dev/null "$APP/Info.plist" || fail "Info.plist に CFBundleIcons がありません"
[ "$(plutil -extract ITSAppUsesNonExemptEncryption raw "$APP/Info.plist" 2>/dev/null)" = "false" ] \
    || fail "ITSAppUsesNonExemptEncryption が false ではありません"
echo "アプリの中身: OK"

if [ $DRY_RUN -eq 1 ]; then
    echo "dry-run のため、アップロードはしません（archive: $WORK/app.xcarchive）"
    exit 0
fi

# 5. 署名してアップロード
echo "-- アップロード"
cat > "$WORK/export.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>method</key><string>app-store-connect</string>
<key>destination</key><string>upload</string>
<key>signingStyle</key><string>automatic</string>
<key>teamID</key><string>$TEAM_ID</string>
</dict></plist>
EOF
if ! xcodebuild -exportArchive -archivePath "$WORK/app.xcarchive" -exportOptionsPlist "$WORK/export.plist" \
    -exportPath "$WORK/export" -allowProvisioningUpdates ${AUTH[@]+"${AUTH[@]}"} > "$WORK/export.log" 2>&1; then
    if grep -q 'Failed to Use Accounts' "$WORK/export.log"; then
        fail "Xcode のアカウントが使えません。${ASC_ENV} に Admin の API キーを置くと、ログインせずに上げられます（上の「前提」を参照）"
    fi
    grep -q 'Cloud signing permission error' "$WORK/export.log" \
        && fail "API キーの権限が足りません（Cloud signing permission error）。アクセスが Admin のキーを使ってください"
    fail "アップロードに失敗しました（export.log）"
fi
grep -E 'Upload succeeded' "$WORK/export.log" | tail -1
grep -E 'warning:' "$WORK/export.log" | cut -c1-200

echo "OK: $version ($builds) をアップロードしました。Apple 側の処理（10 分前後）が終わると、内部グループ「shinya」に自動で配信されます"
echo "確認: $ASC_URL"
echo "次: CURRENT_PROJECT_VERSION を $((builds + 1)) に上げておくと、次のアップロードで番号の重複を防げます"
