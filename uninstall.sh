#!/bin/sh
# Stops Quietscape and removes it. Your own wallpaper comes back at once, and so does the screen saver you had before.
id=io.github.iamsuvrajeetdas.quietscape
launchctl bootout "gui/$(id -u)/$id" 2>/dev/null
for app in "$HOME/Applications/Quietscape.app" /Applications/Quietscape.app; do
    [ "$(defaults read "$app/Contents/Info" CFBundleIdentifier 2>/dev/null)" = "$id" ] || continue # never touch another app with this name
    pkill -f "$app/Contents/MacOS/Quietscape"
    "$app/Contents/MacOS/Quietscape" --remove && rm -rf "$app" && found=1
done
[ "$found" ] && echo "Quietscape is removed." && exit
rm -rf "$HOME/Library/LaunchAgents/$id.plist" "$HOME/Library/Screen Savers/Quietscape.saver"
echo "The app was already gone, so only its screen saver and its start at login were removed. Choose a screen saver in System Settings."
