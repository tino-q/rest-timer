#!/usr/bin/env bash
# Builds an unsigned RestTimer.ipa for SideStore: xtool build, then the App Intents
# index that the Live Activity buttons need (xtool can't make it on Linux), then zip.
# Usage: apps/restimer/build.sh [TEAM_ID]
#   TEAM_ID: the Apple team SideStore signs with. SideStore appends it to the bundle
#   IDs, and iOS looks the intents up by bundle ID, so the index lists every variant.
set -euo pipefail
cd "$(dirname "$0")"
# Linux Swift toolchain; set SWIFT_BIN to use another one.
export PATH="${SWIFT_BIN:-$HOME/.local/opt/swift-6.4.2-RELEASE-ubuntu24.04/usr/bin}:$HOME/.local/bin:$PATH"
GEN=${APPINTENTS_GEN:-$PWD/../../tools/appintents}
TEAM=${1:-}
APP_ID=com.tinoq.restimer
EXT_ID=$APP_ID.Widget

# xtool 2 (beta): 1.x dead-strips the extension binary down to an empty stub.
xtool2 dev build
APP=xtool/RestTimer.app
EXT=$APP/PlugIns/RestTimerWidget.appex

# iOS refuses an extension whose version differs from the app's, silently.
for key in CFBundleVersion CFBundleShortVersionString; do
  v=$(python3 -c 'import plistlib,sys;print(plistlib.load(open(sys.argv[1],"rb"))[sys.argv[2]])' "$APP/Info.plist" "$key")
  python3 - "$EXT/Info.plist" "$key" "$v" <<'EOF'
import plistlib, sys
p, k, v = sys.argv[1:]
d = plistlib.load(open(p, "rb")); d[k] = v
plistlib.dump(d, open(p, "wb"))
EOF
done

# Stage 1: xtool 2 builds like Xcode, so the compiler already wrote the const values
# of every App Intents type.
mapfile -t CV < <(find xtool/.xtool-tmp -path '*RestShared-t.build*' -name '*.swiftconstvalues')

IDS=("$APP_ID" "$EXT_ID")
[ -n "$TEAM" ] && IDS+=("$APP_ID.$TEAM" "$APP_ID.$TEAM.Widget" "$EXT_ID.$TEAM")
extra() { for id in "${IDS[@]}"; do [ "$id" != "$1" ] && printf -- '--extra-bundle-id\n%s\n' "$id"; done; }

# Stage 2: one index per bundle (app and extension), each listing every bundle ID.
mapfile -t XA < <(extra "$APP_ID")
python3 "$GEN/appintents-gen.py" --module RestShared --bundle-id "$APP_ID" "${XA[@]}" \
  --out "$APP/Metadata.appintents" "${CV[@]}"
mapfile -t XE < <(extra "$EXT_ID")
python3 "$GEN/appintents-gen.py" --module RestShared --bundle-id "$EXT_ID" "${XE[@]}" \
  --out "$EXT/Metadata.appintents" "${CV[@]}"

rm -rf build/Payload && mkdir -p build/Payload
cp -R "$APP" build/Payload/
(cd build && rm -f RestTimer.ipa && zip -qr RestTimer.ipa Payload)
echo "build/RestTimer.ipa"
