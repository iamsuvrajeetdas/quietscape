# Quietscape

Live wallpapers for macOS, kept in one app. Each one is a complete piece: a moving scene, a matching screen saver and a small story in the top bar. They come in two drawing styles, vanilla and vivid, described in [STYLE.md](STYLE.md).

Quietscape is a drawing program, not a video or a picture. It computes everything you see on your Mac. It needs no internet connection, no account and no AI.

![Every wallpaper with its style, energy, memory and what moves](Share/stats.png)

| Wallpaper | Style | The scene | Top bar |
|---|---|---|---|
| Snow Vanilla | Vanilla | Snow falls on the valley of Bir, seen from the side of the peak above it, where an owl in a scarf looks around | Two stick figures have a snowball fight |
| Snow Vivid | Vivid | The same valley in the evening, with lit houses, a monastery and prayer flags | A snowman sneezes off his nose |
| Amazon Vanilla | Vanilla | Slanted rain and a wide river, seen from the tallest tree | A cloud teases a stick figure with an umbrella |
| Amazon Vivid | Vivid | A river through steaming forest, in teal and leaf green | A sloth reaches for a berry, and a toucan is faster |
| Rice Terraces Vivid | Vivid | Flooded fields and thatched huts, straight down from the top of the valley | A frog tries to catch a firefly |
| Jodhpur Vivid | Vivid | Lamps come on in the blue city, seen from the wall of its fort | A kite lifts a stick figure off a roof |
| Desert Vivid | Vivid | Wind blows sand off great Arabian dunes at eight in the evening, above a small camp | A man pulls a camel that does not want to go |

## Install it

You need a Mac with macOS 13 or later.

### With the disk image

1. Download `Quietscape.dmg` from the [latest release](https://github.com/iamsuvrajeetdas/quietscape/releases/latest) and open it.
2. Drag Quietscape to Applications, then open it there.
3. macOS blocks the first start, because the app is not registered with Apple. Open System Settings, then Privacy & Security, scroll down and click Open Anyway.

A window with all wallpapers opens. Pick one.

### From the source

You need Apple's command line tools (`xcode-select --install`). Xcode itself is not needed.

```bash
git clone https://github.com/iamsuvrajeetdas/quietscape
cd quietscape
./install.sh
```

The script builds and tests Quietscape on your Mac, installs it and starts it. macOS does not block an app that was built on the same Mac.

## What it does on your Mac

- It starts at every login. From your next login on, macOS also starts it again if it crashes. After Quit it stays closed until you open it or log in again.
- Its icon in the menu bar switches wallpapers, shows them all in a window, pauses, removes the app and quits.
- It never changes your own wallpaper. Quietscape covers it, and it is back as soon as Quietscape stops.
- On macOS 14 or later, picking a wallpaper also replaces your screen saver on every display and Space with the same scene. The app keeps a copy of your old setting and puts it back when you remove Quietscape. macOS has no official way to do this, so the app edits the system's settings file and runs `killall WallpaperAgent`. If a macOS update changes that file, the app leaves it alone and its menu offers System Settings instead. A display that uses one of Apple's moving wallpapers as its screen saver keeps it.
- It stands still while a window covers it, while the display is off, in Low Power Mode, and when Reduce Motion is on.
- It uses no network, collects nothing and shows no ads.
- It is not sandboxed, because the sandbox does not allow a change to the screen saver setting. It is also not notarized by Apple, which is why macOS blocks the first start.

The app itself goes to `Applications`, or to `Applications` in your home folder if you use the script. It writes these files in your own Library folder:

| File | What for |
|---|---|
| `Screen Savers/Quietscape.saver` | The screen saver |
| `LaunchAgents/io.github.iamsuvrajeetdas.quietscape.plist` | The start at login |
| `Application Support/Quietscape/theme` | Your pick |
| `Application Support/Quietscape/before.plist` | Your screen saver setting from before Quietscape |
| `Application Support/com.apple.wallpaper/Store/Index.plist` | The system's own file. Only the screen saver in it changes |

To remove everything, choose Remove Quietscape in its menu, or run `./uninstall.sh`. Both put your old screen saver back.

## How it works

```mermaid
flowchart TD
    R[STYLE.md: two family styles] --> T[Each wallpaper: own scene, colors and mood]
    T --> K{Does it pass the style check?}
    K -- No --> T
    K -- Yes --> L[Window with all wallpapers]
    L -- You pick one --> S[Scene]
    S --> W[One window per display, under the desktop icons]
    S --> V[Screen saver, without the top bar scene]
    W --> Q{Is it visible, the display on, and Low Power Mode and Reduce Motion off?}
    Q -- No --> D[Timer stops, 0% CPU]
    D -- Something changes --> Q
    Q -- Yes --> E[10 ticks a second slide the layers]
    E --> Q
```

- `Base/` holds the desktop windows, the menu, the window with all wallpapers, the pause rules, the screen saver and the checks.
- `Style/` holds the two styles in code: the grid, the dots, the pen, the character, the pixels with their color cycling, and the player for top bar scenes.
- `Themes/` holds one folder per wallpaper.
- `Share/` holds what the disk image needs: its layout, the icon and the table above.

macOS does not let an app replace the menu bar. It draws the bar over the wallpaper, so Quietscape puts the scene there and it shows through behind the menus. An app with many menus can overlap it.

## Add a wallpaper

Copy `Themes/AmazonVanilla/` for a vanilla one or `Themes/AmazonVivid/` for a vivid one, change it, and add one line to `Themes/All.swift`. [STYLE.md](STYLE.md) explains both styles and has a card to fill in first. `./install.sh --check` tells you which rule a wallpaper breaks.

If you use Claude Code, open this folder in it and ask for a wallpaper. It follows the recipe in `.claude/skills/new-wallpaper/`.

## What it costs

Measured on 24 Dec 2026 on a MacBook Air M4 at 1710 x 1107 points, twice for 24 seconds each:

- The app uses 0.1 to 0.6 mW and 0.1 to 0.5% of one CPU core while a wallpaper plays.
- It uses 0% while a window covers the wallpaper or the display is off.
- It needs 12 to 25 MB of memory after the start, and more while the window with all wallpapers is open.
- The disk image is 2 MB. The app writes no cache files.

The top bar scene plays for 6 or 7 seconds out of every 30 and is included. The screen and the system's own drawing are not.

## Test

```bash
./install.sh --check pictures
```

Every theme runs for 50 simulated minutes, plus 5 minutes each on odd and very large displays. The check fails if something drifts out of place, if layers pile up, if a top bar scene does not end where it started, or if a wallpaper breaks its style. It also installs and removes Quietscape in a made-up home folder. It changes nothing on your Mac. The folder name is optional. With it, the check saves a picture of each theme and a moving picture of its top bar.

## Make the disk image

```bash
./install.sh --dmg
```

This runs the checks, builds for Apple and Intel chips, draws the table and the icon again, and writes `Quietscape.dmg`. It needs [uv](https://docs.astral.sh/uv/). The numbers in the table come from `Share/Pictures.swift`, so measure again after a change.

## License

[MIT](LICENSE). You may use, change and share the code and the scenes. All of them were made for this project.
