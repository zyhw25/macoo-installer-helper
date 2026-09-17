#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_NAME="Macoo安装助手"
PRODUCT_NAME="MacooInstallerHelper"
APP_VERSION="1.1.0"
BUILD_NUMBER="3"
ICON_FILE="AppIcon.icns"
ICON_SOURCE="$ROOT_DIR/ico/$ICON_FILE"
LOGO_SOURCE="$ROOT_DIR/Sources/MacooInstallerHelperApp/Resources/logo.png"
LOGO_DARK_SOURCE="$ROOT_DIR/Sources/MacooInstallerHelperApp/Resources/logo_dark.png"
ARM64_TRIPLE="arm64-apple-macosx11.0"
X86_64_TRIPLE="x86_64-apple-macosx11.0"
APP_DIR="$ROOT_DIR/dist/$APP_NAME.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

cd "$ROOT_DIR"

swift package clean
swift build -c release --product "$PRODUCT_NAME" --triple "$ARM64_TRIPLE"
swift build -c release --product "$PRODUCT_NAME" --triple "$X86_64_TRIPLE"
ARM64_BUILD_DIR="$(swift build -c release --triple "$ARM64_TRIPLE" --show-bin-path)"
X86_64_BUILD_DIR="$(swift build -c release --triple "$X86_64_TRIPLE" --show-bin-path)"

/bin/rm -rf "$APP_DIR"
/bin/mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"
/usr/bin/lipo -create \
    "$ARM64_BUILD_DIR/$PRODUCT_NAME" \
    "$X86_64_BUILD_DIR/$PRODUCT_NAME" \
    -output "$MACOS_DIR/$PRODUCT_NAME"
/bin/chmod +x "$MACOS_DIR/$PRODUCT_NAME"
/bin/cp "$ICON_SOURCE" "$RESOURCES_DIR/$ICON_FILE"
/bin/cp "$LOGO_SOURCE" "$RESOURCES_DIR/logo.png"
if [[ -f "$LOGO_DARK_SOURCE" ]]; then
    /bin/cp "$LOGO_DARK_SOURCE" "$RESOURCES_DIR/logo_dark.png"
fi

/usr/bin/plutil -create xml1 "$CONTENTS_DIR/Info.plist"
/usr/bin/plutil -insert CFBundleDevelopmentRegion -string en "$CONTENTS_DIR/Info.plist"
/usr/bin/plutil -insert CFBundleDisplayName -string "$APP_NAME" "$CONTENTS_DIR/Info.plist"
/usr/bin/plutil -insert CFBundleExecutable -string "$PRODUCT_NAME" "$CONTENTS_DIR/Info.plist"
/usr/bin/plutil -insert CFBundleIconFile -string "$ICON_FILE" "$CONTENTS_DIR/Info.plist"
/usr/bin/plutil -insert CFBundleIdentifier -string com.macoo.installer-helper "$CONTENTS_DIR/Info.plist"
/usr/bin/plutil -insert CFBundleInfoDictionaryVersion -string 6.0 "$CONTENTS_DIR/Info.plist"
/usr/bin/plutil -insert CFBundleName -string "$APP_NAME" "$CONTENTS_DIR/Info.plist"
/usr/bin/plutil -insert CFBundlePackageType -string APPL "$CONTENTS_DIR/Info.plist"
/usr/bin/plutil -insert CFBundleShortVersionString -string "$APP_VERSION" "$CONTENTS_DIR/Info.plist"
/usr/bin/plutil -insert CFBundleVersion -string "$BUILD_NUMBER" "$CONTENTS_DIR/Info.plist"
/usr/bin/plutil -insert LSApplicationCategoryType -string public.app-category.utilities "$CONTENTS_DIR/Info.plist"
/usr/bin/plutil -insert LSMinimumSystemVersion -string 11.0 "$CONTENTS_DIR/Info.plist"
/usr/bin/plutil -insert NSHighResolutionCapable -bool YES "$CONTENTS_DIR/Info.plist"
/usr/bin/plutil -insert CFBundleLocalizations -array "$CONTENTS_DIR/Info.plist"
/usr/bin/plutil -insert CFBundleLocalizations.0 -string en "$CONTENTS_DIR/Info.plist"
/usr/bin/plutil -insert CFBundleLocalizations.1 -string zh-Hans "$CONTENTS_DIR/Info.plist"

if [[ ! -f "$RESOURCES_DIR/logo.png" ]]; then
    echo "Missing app logo resource: $RESOURCES_DIR/logo.png" >&2
    exit 1
fi

if /usr/bin/which codesign >/dev/null 2>&1; then
    /usr/bin/codesign --force --sign - "$APP_DIR" >/dev/null
fi

echo "$APP_DIR"
