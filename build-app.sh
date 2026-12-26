#!/bin/sh
set -eu

cd "$(dirname "$0")"
mkdir -p .build/clang-module-cache
CLANG_MODULE_CACHE_PATH="$(pwd)/.build/clang-module-cache" swift build --disable-sandbox --cache-path .build/cache --manifest-cache local --scratch-path .build
APP="$(pwd)/build/NetScanner.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/out/Products/Debug/NetScanner "$APP/Contents/MacOS/NetScanner"
cp AppInfo.plist "$APP/Contents/Info.plist"
cp -R .build/out/Products/Debug/NetScanner_NetScanner.bundle "$APP/Contents/Resources/NetScanner_NetScanner.bundle"
printf 'Built %s\n' "$APP"
