#!/usr/bin/env bash
# Build an unsigned device IPA for SideStore / AltStore re-signing.
#
# CI and a local Mac use the same flow: archive ActionAssistant with
# CODE_SIGNING_ALLOWED=NO (no Apple ID / Development Team on the builder).
# SideStore (or AltStore) re-signs on the phone with the owner's free Apple ID.
#
# Usage (from repo root):
#   scripts/ios/package-unsigned-ipa.sh
#
# Output (gitignored *.ipa; also written under dist/ios/):
#   dist/ios/Jiuxia-unsigned.ipa
#
# Bundle ID: com.jiuxialb.AiAssistant · Display name: 九夏 · Scheme: ActionAssistant
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/../.." && pwd)
PROJECT="$ROOT/ActionAssistant.xcodeproj"
SCHEME=ActionAssistant
OUT_DIR="$ROOT/dist/ios"
BUILD_DIR="$ROOT/build/ios-unsigned"
ARCHIVE_PATH="$BUILD_DIR/ActionAssistant.xcarchive"
IPA_NAME=Jiuxia-unsigned.ipa

cd "$ROOT"
mkdir -p "$BUILD_DIR" "$OUT_DIR"
rm -rf "$ARCHIVE_PATH" "$BUILD_DIR/Payload" "$BUILD_DIR/$IPA_NAME"

echo "==> Unsigned device archive (no Apple ID; SideStore will re-sign)"
set -o pipefail
xcodebuild \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath "$ARCHIVE_PATH" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  DEVELOPMENT_TEAM="" \
  PROVISIONING_PROFILE_SPECIFIER="" \
  archive 2>&1 | tee "$BUILD_DIR/archive.log" | grep -E "error:|warning: .*(ActionAssistant/|Swift)|BUILD|ARCHIVE" || true

APP="$ARCHIVE_PATH/Products/Applications/ActionAssistant.app"
test -d "$APP" || {
  echo "archive did not produce ActionAssistant.app; see $BUILD_DIR/archive.log" >&2
  exit 1
}

BID=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP/Info.plist" 2>/dev/null || true)
echo "archived CFBundleIdentifier=$BID"
if [ -n "$BID" ] && [ "$BID" != "com.jiuxialb.AiAssistant" ]; then
  echo "unexpected bundle id (want com.jiuxialb.AiAssistant)" >&2
  exit 1
fi

echo "==> Package Payload IPA"
mkdir -p "$BUILD_DIR/Payload"
cp -R "$APP" "$BUILD_DIR/Payload/ActionAssistant.app"
(
  cd "$BUILD_DIR"
  echo "${GITHUB_SHA:-$(git -C "$ROOT" rev-parse HEAD)}" > ci-commit.txt
  rm -f "$IPA_NAME"
  zip -qry "$IPA_NAME" Payload ci-commit.txt
  ls -la "$IPA_NAME"
)

cp "$BUILD_DIR/$IPA_NAME" "$OUT_DIR/$IPA_NAME"
ls -la "$OUT_DIR/$IPA_NAME"
echo "Wrote $OUT_DIR/$IPA_NAME (unsigned; import into SideStore)"
