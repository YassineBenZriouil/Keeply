#!/bin/bash
# Builds an unsigned Keeply.ipa for sideloading with AltStore or Sideloadly,
# which re-sign it with the installer's own Apple ID. Nothing is installed.
#
# Usage: scripts/build_unsigned_ipa.sh [output.ipa]   (default: build/Keeply.ipa)
set -euo pipefail

cd "$(dirname "$0")/.."
ROOT="$(pwd)"

OUT="${1:-build/Keeply.ipa}"
case "$OUT" in
  /*) ;;
  *) OUT="$ROOT/$OUT" ;;
esac
mkdir -p "$(dirname "$OUT")"

# project.yml is the source of truth; regenerate when XcodeGen is available.
if command -v xcodegen >/dev/null 2>&1; then
  xcodegen generate --quiet
fi

ARCHIVE="$ROOT/build/Keeply.xcarchive"
rm -rf "$ARCHIVE"

xcodebuild archive \
  -project Keeply.xcodeproj \
  -scheme Keeply \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath "$ARCHIVE" \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY=""

APP="$ARCHIVE/Products/Applications/Keeply.app"
if [ ! -d "$APP" ]; then
  echo "error: $APP not found after archive" >&2
  exit 1
fi

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
mkdir "$STAGE/Payload"
ditto "$APP" "$STAGE/Payload/Keeply.app"

rm -f "$OUT"
(cd "$STAGE" && zip -qryX "$OUT" Payload)

echo "Wrote $OUT ($(du -h "$OUT" | cut -f1))"
