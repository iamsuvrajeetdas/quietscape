# Pick a wallpaper

The menu switches with one click. The window shows the wallpaper in use large and moving, with its name and mood, and all others as small pictures beside it.

## Sub-features

- `menu-pick`: a click on a name fades to that wallpaper.
- `window`: all wallpapers fit without scrolling, up to 8 of them.
- `window-pick`: a click on a small picture changes the desktop, the large picture and the colored ring.
- `mood`: resting the mouse on a small picture shows its mood.
- `light`: the line around the notch takes the colors of the new wallpaper.
- `kept`: the pick is still there after a restart.

## How to get to it (user POV)

- Menu bar icon, then a name.
- Menu bar icon, then Show All Wallpapers…
- Open Quietscape again from Finder, Launchpad or Spotlight while it runs.
- The very first start opens the window by itself.

The whole menu: Playing or the reason for a pause, the wallpapers, Show All Wallpapers…, Choose Quietscape as Screen Saver… (only if it is not chosen), Notch Board (only with a notch), Update Automatically, Download Version … (only if an update could not be installed), Pause or Resume, Remove Quietscape…, Quit Quietscape.

## Driving it with install.sh and look.swift

Preconditions: note the wallpaper that `doctor` prints, so you can put it back.

- **Window logic.** Run `./install.sh --live`. The lines from `the window shows every wallpaper` to `its memory is free too` pass.
- **Open again.** Run `open -b io.github.iamsuvrajeetdas.quietscape`. `look.swift windows` shows a window on layer 0. Save it with `screencapture -x -o -l <number> proof/window.png`. The large picture is the one from `doctor`, and only that card has a ring.
- **Pick.** Click another card. The desktop fades, the ring moves, and `doctor` prints the new id.
- **Menu.** Click the first wallpaper back in the menu. `doctor` prints the old id.

## Gotchas

- Picking also makes Quietscape the screen saver of this Mac, even if the wallpaper stays the same. Do not click around on someone else's Mac without asking.
- Right after opening, the window uses several percent of a core for a few seconds. Wait before you measure.
- `Share/window.png` in the README is a picture of this window. No script makes it, so take it again when the window changes. Use a build of the public code, and look at every card in it before you commit it.
- With more than 8 wallpapers the window scrolls. That is intended.
- Never write the saved pick yourself. The person may be clicking at that moment.
