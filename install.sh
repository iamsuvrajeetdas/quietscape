#!/bin/sh
# Builds and tests Quietscape, then installs and starts it. The app brings its own screen saver.
# Only test, install nothing:              ./install.sh --check [folder for pictures]
# Test the real notch windows:            ./install.sh --live [--fullscreen]
# Publish a new version to everyone:       ./install.sh --release <file with the release notes>
# Only make Quietscape.dmg for other Macs:  ./install.sh --dmg (also draws the icon and the picture for the README again)
set -e
case "$1" in ""|--check|--live|--dmg|--release) ;; *) echo "I do not know $1. Nothing was changed."; exit 1 ;; esac
[ "$1" = --check ] && out=${2:+$(mkdir -p "$2" && cd "$2" && pwd)}
cd "$(dirname "$0")"
if [ "$1" = --release ]; then
    [ -s "$2" ] || { echo "Which file holds the release notes? Nothing was published."; exit 1; }
    git fetch -q --tags
    [ -z "$(git status --porcelain)" ] && [ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] || { echo "Commit and push everything first. Nothing was published."; exit 1; }
    grep -q 'static let key = ""' Base/Update.swift && { echo "There is no update key yet, see Share/Key.swift. Nothing was published."; exit 1; }
fi
id=io.github.iamsuvrajeetdas.quietscape
version=1.5
if [ "$1" = --release ] && git rev-parse -q --verify "refs/tags/v$version" >/dev/null; then echo "Version $version is out already. Raise the number in install.sh. Nothing was published."; exit 1; fi
rm -rf build
trap 'rm -rf build' EXIT # nothing is left behind
new=build/Quietscape.app
saver=$new/Contents/PlugIns/Quietscape.saver
mkdir -p $new/Contents/MacOS $new/Contents/Resources $saver/Contents/MacOS

plist() { # bundle, identifier, kind, extra keys
cat > "$1/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Quietscape</string>
<key>CFBundleIdentifier</key><string>$2</string>
<key>CFBundleName</key><string>Quietscape</string>
<key>CFBundlePackageType</key><string>$3</string>
<key>CFBundleShortVersionString</key><string>$version</string>
<key>CFBundleVersion</key><string>$version</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
$4
</dict></plist>
P
}
plist $new "$id" APPL '<key>LSUIElement</key><true/><key>CFBundleIconFile</key><string>Icon</string><key>NSDesktopFolderUsageDescription</key><string>Quietscape shows your newest screenshots when you rest the mouse on the notch.</string><key>LSEnvironment</key><dict><key>MallocSpaceEfficient</key><string>1</string></dict>'
plist $saver io.github.iamsuvrajeetdas.quietscape.saver BNDL '<key>NSPrincipalClass</key><string>QuietscapeSaver</string>'

shared="Base/Theme.swift Base/SceneView.swift Style/*.swift Themes/*.swift Themes/*/*.swift"
notch="Notch/Notch.swift Notch/Rim.swift Notch/Art.swift Notch/Shelf.swift Notch/Screenshots.swift Notch/Picture.swift Notch/Place.swift"
app="$shared $notch Base/Library.swift Base/SaverSetting.swift Base/Setup.swift Base/Update.swift Base/main.swift"
small="-Osize -wmo -swift-version 5 -Xlinker -dead_strip -Xfrontend -disable-reflection-metadata"
# The tests are a program of their own, so they take no room in the app.
swiftc -O -swift-version 5 -D CHECK $app Base/Check.swift Base/UpdateCheck.swift Notch/NotchCheck.swift Notch/NotchLive.swift -o build/check && if [ "$1" = --live ]; then build/check "$@"; else build/check ${out:+"$out"}; fi &
jobs=$!
[ "$1" = --live ] && { wait $jobs; exit; }
[ "$1" = --check ] && { wait $jobs; exit; }
kinds=$(uname -m)
case "$1" in --dmg|--release) kinds="arm64 x86_64" ;; esac # Apple chips and older Intel Macs
for k in $kinds; do
    swiftc $small -target $k-apple-macos13.0 -module-name Quietscape $app -o build/app-$k &
    jobs="$jobs $!"
    swiftc $small -target $k-apple-macos13.0 -module-name QuietscapeSaver -emit-library -Xlinker -bundle $shared Base/Saver.swift -o build/saver-$k &
    jobs="$jobs $!"
done
for j in $jobs; do wait $j; done
lipo -create build/app-* -output $new/Contents/MacOS/Quietscape
lipo -create build/saver-* -output $saver/Contents/MacOS/Quietscape
strip -x $new/Contents/MacOS/Quietscape $saver/Contents/MacOS/Quietscape
if [ "$1" = --dmg ] || [ "$1" = --release ]; then
    mkdir -p build/Icon.iconset
    cp Share/Pictures.swift build/main.swift # Swift only allows loose code in a file with this name
    swiftc -O -swift-version 5 build/main.swift $shared Notch/Art.swift Notch/Shelf.swift Notch/Rim.swift Notch/Place.swift -o build/pictures && build/pictures build
    uv run --no-project --quiet --with pillow==12.0.0 Share/shrink.py # fewer colors, so the pictures take a third of the room
    iconutil -c icns build/Icon.iconset -o Share/Icon.icns
    [ "$1" = --release ] && git checkout -q -- Share # a release ships exactly what was committed
fi
cp Share/Icon.icns $new/Contents/Resources/
codesign --force --sign - $saver 2>/dev/null
codesign --force --sign - $new 2>/dev/null
codesign --verify --deep --strict $new

if [ "$1" = --dmg ] || [ "$1" = --release ]; then
    rm -f Quietscape.dmg Quietscape.update
    uvx --quiet dmgbuild==2.0.0 -s Share/dmg.py Quietscape Quietscape.dmg >/dev/null
    echo "Quietscape.dmg is ready: $(du -h Quietscape.dmg | cut -f1 | tr -d ' ')"
    [ "$1" = --dmg ] && exit
    ditto -c -k --keepParent $new build/update.zip
    swiftc -O -suppress-warnings Share/Key.swift -o build/key
    echo "macOS now asks for your password, because the update has to be signed."
    build/key sign build/update.zip Quietscape.update
    build/check --package Quietscape.update $version
    gh release create "v$version" Quietscape.dmg Quietscape.update --target "$(git rev-parse HEAD)" --title "Quietscape $version" --notes-file "$2"
    exit
fi

home="$HOME/Applications/Quietscape.app"
ours() { [ "$(defaults read "$1/Contents/Info" CFBundleIdentifier 2>/dev/null)" = "$id" ]; } # never touch another app with this name
if [ -e "$home" ] && ! ours "$home"; then echo "Another app is in the way: $home. Nothing was installed."; exit 1; fi
agent="$HOME/Library/LaunchAgents/$id.plist"
launchctl bootout "gui/$(id -u)/$id" 2>/dev/null || true
for a in "$home" /Applications/Quietscape.app; do
    if ours "$a"; then pkill -f "$a/Contents/MacOS/Quietscape" || true; fi
done
sleep 1
mkdir -p "$HOME/Applications"
rm -rf "$home" "$agent"
cp -R $new "$home"
"$home/Contents/MacOS/Quietscape" --setup # installs the screen saver and the start at login
launchctl bootstrap "gui/$(id -u)" "$agent"
echo "Quietscape is running and starts by itself from now on. Its icon in the menu bar switches wallpapers."
echo "The screen saver follows by itself when you pick a wallpaper."
