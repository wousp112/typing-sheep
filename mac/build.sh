#!/bin/zsh
# 编出“桌面小羊.app”，双击就能开。只用苹果自带的 swiftc（先装过 Xcode 命令行工具：xcode-select --install）。
set -e; cd "$(dirname "$0")"; A="${1:-桌面小羊.app}"; T=$(mktemp -d)/桌面小羊.app
mkdir -p $T/Contents/MacOS $T/Contents/Resources; cp -cR ../art $T/Contents/Resources/art; cp icon.icns $T/Contents/Resources/
cat > $T/Contents/Info.plist <<P
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>CFBundleIdentifier</key><string>local.desktop.sheep</string><key>CFBundleName</key><string>桌面小羊</string><key>CFBundleExecutable</key><string>sheep</string>
<key>CFBundlePackageType</key><string>APPL</string><key>CFBundleShortVersionString</key><string>1.0.0</string><key>LSUIElement</key><true/><key>NSHighResolutionCapable</key><true/><key>LSMinimumSystemVersion</key><string>13.0</string><key>CFBundleIconFile</key><string>icon</string></dict></plist>
P
D=$(mktemp -d); cp Sheep.swift $D/main.swift; cp Pet.swift Test.swift $D/
for c in arm64 x86_64; do nice swiftc -O -swift-version 5 -file-prefix-map $D=. -target $c-apple-macos13 $D/main.swift $D/Pet.swift $D/Test.swift -o $D/$c & done; wait; lipo -create $D/arm64 $D/x86_64 -o $T/Contents/MacOS/sheep; strip -S $T/Contents/MacOS/sheep
codesign --force -s - $T 2>/dev/null; rm -rf "$A"; mv $T "$A"; echo "好了：$A"; du -sh "$A"
