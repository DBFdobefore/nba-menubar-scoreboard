#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="NBAScoreboard"
BUNDLE="$ROOT/dist/$APP_NAME.app"

rm -rf "$BUNDLE"
mkdir -p "$BUNDLE/Contents/MacOS"

SDK="$(xcrun --sdk macosx --show-sdk-path)"
TARGET="macosx13.0"

SOURCES=()
while IFS= read -r file; do
  SOURCES+=("$file")
done < <(find "$ROOT/Sources" -name '*.swift' -type f | sort)

if [ "${#SOURCES[@]}" -eq 0 ]; then
  echo "No Swift sources found under $ROOT/Sources" >&2
  exit 1
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

# Universal binary: Apple Silicon + Intel, both targeting macOS 13+.
for ARCH in arm64 x86_64; do
  echo "Compiling $ARCH..."
  swiftc -O \
    -target "$ARCH-apple-$TARGET" \
    -sdk "$SDK" \
    "${SOURCES[@]}" \
    -o "$TMP_DIR/$APP_NAME-$ARCH"
done

lipo -create \
  "$TMP_DIR/$APP_NAME-arm64" \
  "$TMP_DIR/$APP_NAME-x86_64" \
  -output "$BUNDLE/Contents/MacOS/$APP_NAME"

mkdir -p "$BUNDLE/Contents/Resources/Logos"
cp "$ROOT/Resources/Info.plist" "$BUNDLE/Contents/Info.plist"
cp "$ROOT/Resources/Logos/"*.png "$BUNDLE/Contents/Resources/Logos/"
cp "$ROOT/Resources/AppIcon.icns" "$BUNDLE/Contents/Resources/AppIcon.icns"
chmod +x "$BUNDLE/Contents/MacOS/$APP_NAME"

codesign --force --deep --sign - "$BUNDLE" >/dev/null 2>&1 || true

echo "Built: $BUNDLE"
lipo -archs "$BUNDLE/Contents/MacOS/$APP_NAME" | sed 's/^/Architectures: /'
