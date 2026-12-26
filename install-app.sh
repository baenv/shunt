#!/bin/sh
# Builds the shunt app and puts Shunt.app in ~/Applications, or in the folder given.
set -eu
cd "$(dirname "$0")"
[ "$(uname)" = Darwin ] || { echo "the app is for a Mac. the shunt command works here" >&2; exit 1; }
xcrun --find clang >/dev/null 2>&1 || { echo "install Apple's command line tools first: xcode-select --install" >&2; exit 1; }
PATH="$HOME/.blood/bin:$PATH"
command -v blood >/dev/null || { echo "install the Blood compiler first, see README.md" >&2; exit 1; }
blood pkg fetch
mkdir -p out
blood build shunt.app.main -o out/shunt-app
bundle="${1:-$HOME/Applications}/Shunt.app"
mkdir -p "$bundle/Contents/MacOS" "$bundle/Contents/Resources/fonts"
cp app/fonts/* "$bundle/Contents/Resources/fonts/"
cp app/Shunt.icns "$bundle/Contents/Resources/"
# A program that is replaced while it runs is killed. A new file leaves the old one to it.
cp out/shunt-app "$bundle/Contents/MacOS/.new"
mv "$bundle/Contents/MacOS/.new" "$bundle/Contents/MacOS/shunt-app"
# An app opened from Finder has a short PATH, and git hooks often need what Homebrew brings.
cat > "$bundle/Contents/Info.plist" <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Shunt</string>
<key>CFBundleIdentifier</key><string>local.shunt</string>
<key>CFBundleExecutable</key><string>shunt-app</string>
<key>CFBundleIconFile</key><string>Shunt</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.1.0</string>
<key>NSHighResolutionCapable</key><true/>
<key>LSEnvironment</key><dict><key>PATH</key><string>/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin</string></dict>
</dict></plist>
P
codesign --force --sign - "$bundle"
touch "$bundle" # So Finder and the Dock read the icon again.
echo "done. open it with: open $bundle"
