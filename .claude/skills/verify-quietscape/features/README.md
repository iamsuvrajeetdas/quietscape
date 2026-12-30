# What Quietscape can do

This is the feature list, and the recipe for testing each feature. Update it in the same commit as a change that a user can notice.

| Feature | What you get | How it is tested |
|---|---|---|
| [Moving wallpapers](moving-wallpapers.md) | Seven drawn scenes that move slowly and stop when you can't see them, each with a small joke in the top bar | `--check`, installed app |
| [Pick a wallpaper](pick-a-wallpaper.md) | The menu, and a window with the one in use large and all others beside it | `--live`, installed app |
| [Notch board](notch-board.md) | Your last copied texts and pictures behind the notch, with a line of light around it | `--check`, `--live` |
| [Screenshots](screenshots.md) | New screenshots in the notch the moment macOS saves them, and pictures you drop there | `--check`, `--live`, installed app |
| [Screen saver](screen-saver.md) | The same scene as your wallpaper | `--check`, a person |
| [Updates](updates.md) | New versions install themselves | `--check`, release script |
| [Install and remove](install-and-remove.md) | One drag to install, one click to remove, with your old settings back | `--check`, a person |

## Before you start

- macOS 13 or later with Apple's command line tools.
- `look.swift doctor` ends with `ok: worth testing`.
- The notch board needs a Mac with a notch and its lid open. Without one, say that the notch features are not tested.
- Low Power Mode and Reduce Motion are off, or everything stands still.

## Rules

- Commands run from the top folder of the project. `look.swift` stands for `.claude/skills/verify-quietscape/look.swift`.
- `--check`, `--live` and `--dmg` stand for `./install.sh` with that word.
- A feature with more than one way in is only proven when each way was tried. Name the ones you left out.
- Never weaken a step or a limit to make it pass.

## Only a person can do these

- Press Cmd+Shift+3, 4 or 5, and drag the small preview of a screenshot.
- Move the real mouse to the notch. The live test moves one of its own.
- Type a password, for example to sign a release, and click Open Anyway.
- Judge whether a scene looks good and moves calmly.

## Shape of a feature file

One paragraph, then four parts: `Sub-features`, `How to get to it (user POV)`, `Driving it with install.sh and look.swift`, `Gotchas`.
