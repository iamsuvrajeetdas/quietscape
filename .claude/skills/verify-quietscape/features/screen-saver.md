# Screen saver

The screen saver shows the same scene as the wallpaper. The app installs it, and picking a wallpaper chooses it.

## Sub-features

- `saver-follows`: it shows the wallpaper that was picked last.
- `saver-chosen`: a pick makes Quietscape the screen saver on macOS 14 or later, and keeps the setting from before.
- `saver-help`: if macOS does not allow that, the menu offers Choose Quietscape as Screen Saver…

## How to get to it (user POV)

- Wait until the screen saver starts, or use a hot corner.
- System Settings, Wallpaper or Screen Saver, then Quietscape.
- Menu bar icon, then Choose Quietscape as Screen Saver…

## Driving it with install.sh and look.swift

Preconditions: none for the check. A person has to be there for the rest.

- **Setting.** Run `./install.sh --check`. `ok: screen saver setting` appears. It works on made-up setting files, not on the real one.
- **Installed.** Run `codesign --verify --deep --strict ~/Library/Screen\ Savers/Quietscape.saver`. It prints nothing. The version in its `Contents/Info.plist` is the one of the app.
- **By hand.** Ask the person to pick a wallpaper and start the screen saver. It shows that wallpaper and moves.

## Gotchas

- A test must never call `SaverSetting.useQuietscape()` on the real file. Pass a copy.
- macOS keeps an unseen screen saver in memory. After a new build it can show the old one until the app has started once.
- The menu item is missing when Quietscape is already chosen. That is correct.
