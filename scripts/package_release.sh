#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_NAME="Macoo安装助手"
VERSION="1.1.0"
APP_DIR="$ROOT_DIR/dist/$APP_NAME.app"
RELEASE_DIR="$ROOT_DIR/output/release"
DIST_DIR="$ROOT_DIR/dist"

if [[ ! -d "$APP_DIR" ]]; then
    echo "App bundle not found at $APP_DIR. Run build_app.sh first." >&2
    exit 1
fi

mkdir -p "$RELEASE_DIR" "$DIST_DIR"

# 1. Package DMG
echo "Creating DMG..."
STAGING_DIR="$(mktemp -d)"
cp -R "$APP_DIR" "$STAGING_DIR/"
ln -s /Applications "$STAGING_DIR/Applications"
rm -f "$RELEASE_DIR/$APP_NAME.dmg" "$DIST_DIR/$APP_NAME.dmg"
hdiutil create -volname "$APP_NAME" -srcfolder "$STAGING_DIR" -ov -format UDZO "$RELEASE_DIR/$APP_NAME.dmg"
cp "$RELEASE_DIR/$APP_NAME.dmg" "$DIST_DIR/$APP_NAME.dmg"
rm -rf "$STAGING_DIR"

# 2. Package ZIPs
echo "Creating ZIP archives..."
UNIVERSAL_ZIP="$RELEASE_DIR/MacooInstallerHelper-v${VERSION}-macOS-universal.zip"
NORMAL_ZIP="$RELEASE_DIR/$APP_NAME.zip"
rm -f "$UNIVERSAL_ZIP" "$NORMAL_ZIP" "$DIST_DIR/$APP_NAME.zip"
ditto -c -k --sequesterRsrc --keepParent "$APP_DIR" "$UNIVERSAL_ZIP"
ditto -c -k --sequesterRsrc --keepParent "$APP_DIR" "$NORMAL_ZIP"
cp "$NORMAL_ZIP" "$DIST_DIR/$APP_NAME.zip"

echo "Release packaging completed successfully:"
ls -lh "$RELEASE_DIR"/*${VERSION}* "$RELEASE_DIR/$APP_NAME.dmg"
