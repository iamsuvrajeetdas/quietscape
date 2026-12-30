# Install and remove

You drag the app to Applications and open it. It installs its screen saver and its start at login by itself. Remove Quietscape takes everything back.

## Sub-features

- `install-dmg`: the disk image opens with an arrow to Applications.
- `install-first`: the first start shows the wallpaper and opens the wallpaper window.
- `install-login`: it starts by itself after login.
- `install-from-image`: opened on the disk image, it asks to be dragged first.
- `remove`: the old wallpaper and screen saver come back, and the app goes to the Trash.

## How to get to it (user POV)

- The download button in the README, then the steps below it.
- `./install.sh` in a copy of this project.
- Menu bar icon, then Remove Quietscape…

## Driving it with install.sh and look.swift

Preconditions: none for the check. The rest changes this Mac, so ask first.

- **Setup and removal.** Run `./install.sh --check`. `ok: setup and removal` appears. It uses folders of its own.
- **From the code.** Run `./install.sh`. Near the end it says `Quietscape is running`, and `doctor` prints the version from `install.sh`.
- **Start at login.** Run `launchctl print gui/$(id -u)/io.github.iamsuvrajeetdas.quietscape`. It prints the entry instead of an error.
- **Disk image.** Run `./install.sh --dmg`. It needs `uv`, and also draws the pictures in `Share/` again, so look at `git status` afterwards.
- **By hand.** On another Mac, download the image and follow the README. The four steps with Open Anyway look like its pictures.

## Gotchas

- `--check`, `--live` and `--dmg` all delete `build/` when they start. Never run two of them at once in the same folder. Use a second copy of the project instead.
- A copy built on this Mac is not blocked by macOS. Only a real download on another Mac proves the Open Anyway steps.
- Do not test Remove on someone's Mac without asking. It deletes the saved pick too.
