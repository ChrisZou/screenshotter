#!/bin/bash
set -euo pipefail

APP_NAME="AutoScreenshot.app"
VOL_NAME="AutoScreenshot"
VERSION="1.0"

echo "🔨 构建 $APP_NAME..."

# 清理之前的构建产物
rm -rf .build/release/AutoScreenshot.app dist "$VOL_NAME-$VERSION.dmg" || true
mkdir -p dist

# 编译 Swift 包（Release）
swift build -c release

# 创建 .app 目录结构
APP_DIR=".build/release/$APP_NAME"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

# 复制可执行文件
cp .build/release/AutoScreenshot "$MACOS_DIR/"

# 复制应用图标（如果存在）
if [ -f "Sources/AutoScreenshot/Resources/AppIcon.icns" ]; then
  cp "Sources/AutoScreenshot/Resources/AppIcon.icns" "$RESOURCES_DIR/"
fi

# 生成 Info.plist（带图标与菜单栏应用设置）
cat > "$CONTENTS_DIR/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>AutoScreenshot</string>
    <key>CFBundleIdentifier</key>
    <string>com.example.AutoScreenshot</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>AutoScreenshot</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSAppleEventsUsageDescription</key>
    <string>此应用需要屏幕录制权限来截取屏幕截图。</string>
    <key>NSAppTransportSecurity</key>
    <dict>
        <key>NSAllowsArbitraryLoads</key>
        <true/>
    </dict>
</dict>
</plist>
EOF

# 校验 .app 是否可运行
if [ ! -x "$MACOS_DIR/AutoScreenshot" ]; then
  echo "❌ 可执行文件缺失或不可执行"
  exit 1
fi

echo "✅ App 构建完成: $APP_DIR"

# --- 打包 DMG，包含 Applications 快捷方式（拖拽安装） ---
STAGE="dist/$VOL_NAME-stage"
rm -rf "$STAGE" && mkdir -p "$STAGE"
cp -R "$APP_DIR" "$STAGE/"
ln -s /Applications "$STAGE/Applications"

DMG_PATH="dist/$VOL_NAME-$VERSION.dmg"

echo "📦 创建 DMG: $DMG_PATH"
hdiutil create -volname "$VOL_NAME" -srcfolder "$STAGE" -ov -format UDZO "$DMG_PATH" >/dev/null

echo "🎉 完成：\n- App: $APP_DIR\n- DMG: $DMG_PATH\n"
echo "安装方式：打开 DMG 后拖拽 $APP_NAME 到 Applications 即可。"
