# Quietscape project rules

Goal: live macOS wallpapers that cost almost no battery, and a board behind the notch with the last copies and screenshots. One app, one download. Every theme has a wallpaper, a screen saver and a top bar scene, all built on one base.

## New wallpaper
Follow `.claude/skills/new-wallpaper/SKILL.md`. Each wallpaper is one complete piece with its own scene, colors and mood.

## Style
`STYLE.md` is the family style. `--check` measures the wallpapers. Never loosen a limit in `Base/Check.swift` to make a wallpaper pass.

## Run and test
- Build, test, install and start: `./install.sh`
- Test only: `./install.sh --check [folder for pictures]`
- Test the real notch windows: `./install.sh --live`
- Disk image for other Macs: `./install.sh --dmg`
- Publish to everyone: raise `version` in `install.sh`, commit, push, then `./install.sh --release <file with the release notes>`. It installs itself on every Mac within about a day, so only do this when the owner asks for that release.

## After a change that a user can notice
Follow `.claude/skills/verify-quietscape/SKILL.md`: test the features you touched in the real app, and update its feature map in the same commit.

## Where things go
The layers, from top to bottom: app, notch board and screen saver, then the core (`Base/Theme.swift` and `Base/SceneView.swift`), then `Themes/`, then `Style/`. A theme uses only `Style/`. `DETAILS.md` has the diagram. Keep it true when you move something.

- `Base/`: desktop windows, the menu, the window with all wallpapers, pausing, theme choice, installing and removing itself (`Setup.swift`), updating itself (`Update.swift`), the screen saver and the Mac's setting for it, checks. It knows nothing about any one theme, except the ids of removed ones in `Choice.theme`.
- `Notch/`: the board behind the notch. `Notch.swift` holds its windows, `Rim.swift` the black shape and the light around it, `Art.swift` its drawing, `Shelf.swift` what it remembers.
- `Style/`: the style in code. Pen, accent, the stick figure, and `Burst` for top bar scenes. `Vivid.swift` holds the pixels, shades and color cycling. `Land.swift` is the camera: it paints a landscape from any viewpoint.
- `Share/`: the layout of the disk image, the icon and the pictures for the README.
- `Themes/<Name>/`: one folder per theme. `Themes/All.swift` lists them.

## Rules
- The README stays short: what it does, how it looks, the download button and simple steps. Everything technical goes to `DETAILS.md`.
- The notch board needs no permission except the Desktop folder. No key monitors, no event taps, no Accessibility. Never read a copy that is marked as secret. Copies stay in memory. Beside the notch it never takes a click while it is closed, because the menu bar is there.
- Swift and Apple frameworks only. It builds with the command line tools, without Xcode.
- Everything is computed. No screenshots, photos, videos or web pages, and nothing copied from someone else's art, characters or logos.
- Never draw on a tick. Slide layers and swap ready pictures.
- No AI calls. `Update.swift` is the only code that uses the network, and it only talks to the releases of this repo.
- Never weaken or skip the signature check in `Update.open`. The private key never leaves the keychain: do not print it, copy it or write it to a file.
- A broken release cannot repair itself, because the broken app is what looks for the next one. Start the finished app before you publish it.
- No cache files. Keep nothing in memory that can be worked out again quickly.
- Tests must never call `SaverSetting.useQuietscape()` on the real file. Pass a copy.
- Tests must never write the saved choice, `~/Library/Application Support/Quietscape/theme`. Point a scratch copy of the code at another folder.
- Never rename a theme's `id`. It is saved as the user's choice. A removed one gets a successor in `Choice.theme`.
- Before you stop or delete an app, check that its bundle id is `io.github.iamsuvrajeetdas.quietscape`.
- After a change, measure CPU again. Limits: 1% of one core while playing, 0% while paused. CPU percentages are noisy, so compare versions with `ri_energy_nj` and `ri_instructions` from `proc_pid_rusage`.
