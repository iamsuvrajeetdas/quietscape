---
name: verify-quietscape
description: Test Quietscape, the Mac app with moving wallpapers, a screen saver and a board behind the notch, the way a person uses it. Use after any change that a user can notice, before a release, or when someone reports that a feature does not work. Holds the feature map.
---

# Verify Quietscape

Quietscape is a menu bar app without a Dock icon. A person touches five things: the desktop, the menu bar icon, the wallpaper window, the notch and the screen saver. Read [features/README.md](features/README.md) first, then the file of the feature you changed.

Run everything from the top folder of the project. Proof goes to `proof/`, which git ignores.

## Launch

There are three ways to run it. Pick the smallest one that covers your change.

| Command | What runs | What it touches |
|---|---|---|
| `./install.sh --check proof/check` | All checks, in a test program. About 35 seconds. | Only `build/` and `proof/check/` |
| `./install.sh --live` | The real notch and wallpaper windows, with a mouse, clipboard and folder of their own. About 80 seconds. Add `--fullscreen` to test a full screen app too. | It shows windows on the screen while it runs |
| `./install.sh` | Builds, checks, installs and starts the real app | **Replaces the installed app** |

The real app is ready when a line near the end says `Quietscape is running`. `--check` and `--live` are ready when they end with exit code 0.

Only one Quietscape can run at a time, because a second copy quits by itself. So the installed app belongs to the person at this Mac. Ask before you replace it. They may run a build of their own with extra wallpapers, which `./install.sh` would remove.

## Doctor

```bash
.claude/skills/verify-quietscape/look.swift doctor
```

It changes nothing. It prints the version, the wallpaper, the switches, the screenshot folder and whether motion is allowed, and ends with `ok: worth testing`. Compare the version with `version=` in `install.sh`. The same number does not prove the same code, because the number only goes up for a release. After a change, install again before you trust what you see.

## Drive

1. Run `--check`. It covers rules, pictures, setup, removal and updates.
2. For the notch or the wallpaper window, run `--live`.
3. Then use the installed app, with the steps in the feature file. Handles that stay the same:
   - `open -b io.github.iamsuvrajeetdas.quietscape` opens the wallpaper window.
   - The menu bar icon is called "<name> wallpaper". Its items are listed in [pick a wallpaper](features/pick-a-wallpaper.md).
   - Every card in the wallpaper window is a button called "<name>. <mood>". The one in use has the value "In use".
   - The notch is a button called "Your copies and screenshots".
4. `look.swift windows` lists the windows of the app. Layer 25 and 26 are the notch, layer 0 is the wallpaper window, and the very low layer is the desktop.

Clicks and keys need the Accessibility permission. If macOS refuses it, do not look for a way around it. Ask the person to do that step, and say in your report that they did it or that it is open.

## Evidence

- Run `mkdir -p proof` first. Save output as text: `./install.sh --live 2>&1 | tee proof/live.txt`. With `tee` the exit code is that of `tee`, so look for `The live test passed.`
- Take a picture of one window: `screencapture -x -o -l <number> proof/window.png`. Of the notch: `screencapture -x -R <x>,<y>,<width>,<height> proof/notch.png`, with the numbers from `look.swift windows`.
- Look at every picture yourself. The checks once passed while the open notch hung 100 points too low.
- Show the action and what came of it: the file in the folder and the card in the notch, not only one of them.
- Pictures of the screen can show private things. Keep them in `proof/` and never commit them.
- After a change, measure: `look.swift power 20`. Limits: 1% of one core while playing, 0% while paused. Close the wallpaper window first, and wait 10 seconds after anything happened in the notch. Measure twice, because a top bar scene or an open notch costs more for a few seconds.

Say what you did not test. A step that passed in the live test but not in the installed app counts as "test program only".

## Cleanup

- Both test commands stop by themselves and delete `build/`. If you must stop one early, stop the process you started, never by its name: the installed app has the same name.
- Delete only test files you made, by their full name. Start their names with `quietscape-test-`.
- Leave the wallpaper, the switches and the clipboard as you found them. Save the output of `doctor` before you start and compare it at the end.
- Keep `proof/`.
