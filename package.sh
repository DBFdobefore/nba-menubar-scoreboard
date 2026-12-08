#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
APP="$ROOT/dist/NBAScoreboard.app"
DMG="$ROOT/dist/NBAScoreboard-1.1.0-universal.dmg"
ZIP="$ROOT/dist/NBAScoreboard-1.1.0-universal.zip"
PYBIN="${PYBIN:-$(command -v python3 || true)}"
TEMPS=()
cleanup() { for d in "${TEMPS[@]}"; do [ -n "$d" ] && rm -rf "$d"; done; }
trap cleanup EXIT

if [ ! -d "$APP" ]; then
  echo "App not found, building first..." >&2
  bash "$ROOT/build.sh"
fi

rm -f "$DMG" "$ZIP"

# DMG：用 dmgbuild 生成带安装引导背景 + /Applications 快捷方式的拖拽安装盘
if [ -x "$PYBIN" ] && "$PYBIN" -c "import dmgbuild" 2>/dev/null; then
  (
    cd "$ROOT"
    "$PYBIN" -m dmgbuild -s dmg_settings.py -D "volume_name=NBA比分" "NBA比分" "$DMG"
  )
  echo "DMG (dmgbuild, with Applications shortcut): $DMG"
else
  # 降级：dmgbuild 不可用时，仍把 /Applications 快捷方式放进普通 DMG
  STAGING="$(mktemp -d)"
  TEMPS+=("$STAGING")
  cp -R "$APP" "$STAGING/"
  cp "$ROOT/分发说明.txt" "$STAGING/使用说明.txt"
  cp "$ROOT/Resources/安装提示.txt" "$STAGING/安装提示.txt"
  ln -s /Applications "$STAGING/应用程序"
  hdiutil create -volname "NBA比分" -srcfolder "$STAGING" -ov -format UDZO "$DMG"
  echo "DMG (fallback, with Applications shortcut): $DMG"
fi

# ZIP：App + 说明 + 安装提示（zip 里 symlink 意义不大，只放普通文件）
STAGING_ZIP="$(mktemp -d)"
TEMPS+=("$STAGING_ZIP")
cp -R "$APP" "$STAGING_ZIP/"
cp "$ROOT/分发说明.txt" "$STAGING_ZIP/使用说明.txt"
cp "$ROOT/Resources/安装提示.txt" "$STAGING_ZIP/安装提示.txt"
(
  cd "$STAGING_ZIP"
  ditto -c -k . "$ZIP"
)
echo "ZIP: $ZIP"

ls -lh "$DMG" "$ZIP"
