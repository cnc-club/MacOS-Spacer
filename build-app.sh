#!/bin/zsh
set -eu
cd "$(dirname "$0")"
configuration="${1:-release}"
export CLANG_MODULE_CACHE_PATH="${CLANG_MODULE_CACHE_PATH:-$PWD/.build/ModuleCache}"
export SWIFTPM_MODULECACHE_OVERRIDE="$CLANG_MODULE_CACHE_PATH"
swift build --disable-sandbox --cache-path "$PWD/.build/cache" -c "$configuration" -j 2
mkdir -p dist/Spacer.app/Contents/MacOS
cp .build/"$configuration"/Spacer dist/Spacer.app/Contents/MacOS/Spacer
mkdir -p dist/Spacer.app/Contents/Resources
cp -R .build/"$configuration"/Spacer_Spacer.bundle dist/Spacer.app/Contents/Resources/
cp LICENSE dist/Spacer.app/Contents/Resources/LICENSE.txt
cat > dist/Spacer.app/Contents/Info.plist <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Spacer</string>
<key>CFBundleIdentifier</key><string>local.spacer.app</string>
<key>CFBundleName</key><string>Spacer</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.4.0</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleLocalizations</key><array><string>en</string><string>ru</string><string>zh-Hans</string><string>hi</string><string>es</string><string>ar</string><string>fr</string></array>
<key>NSHumanReadableCopyright</key><string>Copyright © 2026 Nick. MIT License.</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
# Build the optional closed-lid helper and its isolated XPC client.
architecture=$(uname -m)
compiler_options=(-target "$architecture-apple-macosx14.0" -module-cache-path "$CLANG_MODULE_CACHE_PATH" -swift-version 5 -O)
swiftc "${compiler_options[@]}" Sources/Spacer/LidProtocol.swift Helpers/LidState.swift Helpers/LidDaemon.swift -o .build/local.spacer.lid
codesign --force --sign - --options runtime --identifier local.spacer.lid .build/local.spacer.lid
cp .build/local.spacer.lid dist/Spacer.app/Contents/Resources/
helper_sha=$(shasum -a 256 .build/local.spacer.lid | cut -d ' ' -f1)
helper_hash=$(codesign -dvvv .build/local.spacer.lid 2>&1 | sed -n 's/^CDHash=//p')
link_path="dist/Spacer.app/Contents/XPCServices/PowerLink.xpc"
mkdir -p "$link_path/Contents/MacOS"
cp Helpers/PowerLink.plist "$link_path/Contents/Info.plist"
printf 'let helperCDHash = "%s"\n' "$helper_hash" > .build/helper-identity.swift
swiftc "${compiler_options[@]}" Sources/Spacer/LidProtocol.swift Helpers/PowerLink.swift .build/helper-identity.swift -o "$link_path/Contents/MacOS/PowerLink"
codesign --force --sign - --options runtime "$link_path"
link_hash=$(codesign -dvvv "$link_path" 2>&1 | sed -n 's/^CDHash=//p')
test ${#helper_sha} -eq 64 && test ${#helper_hash} -eq 40 && test ${#link_hash} -eq 40
cat > dist/Spacer.app/Contents/Resources/PowerIdentity.plist <<IDENTITY
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>helperSHA256</key><string>$helper_sha</string>
<key>helperCDHash</key><string>$helper_hash</string>
<key>linkCDHash</key><string>$link_hash</string>
</dict></plist>
IDENTITY
codesign --force --deep --sign - dist/Spacer.app
codesign --verify --deep --strict dist/Spacer.app
