#!/bin/bash
# SPEC-326 v2 — Compila el arnés de capturas y lo corre en un simulador.
# Uso: build.sh <UDID del simulador> <carpeta de salida>
set -euo pipefail
UDID="$1"; OUT="$2"
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../../../.." && pwd)"
W="$(mktemp -d)/Harness.app"; mkdir -p "$W" "$OUT"
SRC="$ROOT/ios/ElenaWidget"
# ElenaWidget.swift lleva el @main del widget: se copia sin él.
sed 's/^@main$//' "$SRC/ElenaWidget.swift" > "$W/../ElenaWidgetNoMain.swift"
SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
xcrun swiftc -parse-as-library -sdk "$SDK" -target arm64-apple-ios16.0-simulator -O \
  -o "$W/Harness" "$HERE/Harness.swift" "$W/../ElenaWidgetNoMain.swift" \
  "$SRC/WidgetViews.swift" "$SRC/WidgetSnapshot.swift" "$SRC/WidgetDisplayLogic.swift" \
  "$SRC/WidgetPresentation.swift" "$ROOT/ios/Shared/WidgetStorage.swift"
xcrun actool --compile "$W" --platform iphonesimulator --minimum-deployment-target 16.0 \
  --app-icon "" --output-partial-info-plist /dev/null "$SRC/Assets.xcassets" >/dev/null 2>&1 || true
cat > "$W/Info.plist" <<PL
<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>CFBundleIdentifier</key><string>com.example.widgetharness</string>
<key>CFBundleExecutable</key><string>Harness</string><key>CFBundleName</key><string>Harness</string>
<key>CFBundlePackageType</key><string>APPL</string><key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1</string><key>MinimumOSVersion</key><string>16.0</string>
<key>UIDeviceFamily</key><array><integer>1</integer></array></dict></plist>
PL
codesign --force --sign - "$W"
xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" -b >/dev/null
xcrun simctl install "$UDID" "$W"
xcrun simctl launch --console-pty --terminate-running-process "$UDID" com.example.widgetharness || true
C="$(xcrun simctl get_app_container "$UDID" com.example.widgetharness data)/Documents/caps"
cp "$C"/*.png "$OUT"/
