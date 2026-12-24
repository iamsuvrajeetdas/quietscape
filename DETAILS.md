# How Quietscape works

Quietscape draws every scene on your Mac. There are no videos or photos in it. It uses the network for one thing: it asks GitHub once a day for a new version.

```mermaid
flowchart TD
    M[Menu bar icon] -- You pick a wallpaper --> S[Scene]
    S --> W[A window under the desktop icons]
    S --> V[Screen saver]
    W --> Q{Can you see it?}
    Q -- Yes --> E[Layers slide 10 times a second]
    Q -- No --> D[The timer stops]
    C[You copy something or take a screenshot] --> N[Notch board, in memory only]
    N -- You rest the mouse on the notch --> B[Click to copy it again, or drag it out]
```

## Folders

- `Base/`: desktop windows, menu, pause rules, screen saver, setup and checks
- `Notch/`: the board behind the notch
- `Style/`: the two drawing styles in code
- `Themes/`: one folder per wallpaper
- `Share/`: icon, disk image and the pictures in the README

## Build it

You need Apple's command line tools (`xcode-select --install`), not Xcode.

```bash
git clone https://github.com/iamsuvrajeetdas/quietscape
cd quietscape
./install.sh
```

This also runs the checks and starts the app. These only test or package it:

```bash
./install.sh --check pictures   # tests everything and saves pictures of each wallpaper
./install.sh --live             # tests the real notch windows, on a Mac with a notch
./install.sh --dmg              # makes Quietscape.dmg, needs uv
```

## Add a wallpaper

Copy `Themes/AmazonVanilla/` for dots or `Themes/AmazonVivid/` for a painted scene, change it, and add it to `Themes/All.swift`. Fill in the layers and the card in [STYLE.md](STYLE.md) before you draw. The checks tell you which rule a wallpaper breaks. With Claude Code you can also just ask for one in this folder.

## What it changes on a Mac

| File in your Library folder | What for |
|---|---|
| `Screen Savers/Quietscape.saver` | The screen saver |
| `LaunchAgents/io.github.iamsuvrajeetdas.quietscape.plist` | The start at login |
| `Application Support/Quietscape/theme` | Your pick |
| `Application Support/Quietscape/no-notch` | Only there when you switched the notch board off |
| `Application Support/Quietscape/no-updates` | Only there when you switched automatic updates off |
| `Application Support/Quietscape/before.plist` | Your screen saver setting from before |
| `Application Support/com.apple.wallpaper/Store/Index.plist` | The system's own file, where only the screen saver changes |

macOS has no official way for an app to choose the screen saver, so Quietscape edits that last file and runs `killall WallpaperAgent`. If macOS ever changes the file's format, Quietscape leaves it alone and offers System Settings instead. This is also why the app is not sandboxed.

A picture you drag out of the board is first saved in a temporary folder, because most apps want a file. That folder is emptied when you quit.

The app also looks at the clipboard twice a second, because macOS sends no message when you copy. It skips copies from your iPhone.

## Updates

```mermaid
flowchart TD
    A[Once a day] --> B{Newer version on GitHub?}
    B -- No --> A
    B -- Yes --> C[Download it]
    C --> D{Right signature, newer, runs on this macOS?}
    D -- No --> X[Throw it away]
    D -- Yes --> E[Wait until the display is off, you quit, or a day has passed]
    E --> F[Replace the app and start it again]
```

`Quietscape.update` in each release is an Ed25519 signature of 64 bytes followed by a zip file with the app. The public key is in `Base/Update.swift`. The private key is in the keychain of the person who publishes and never on GitHub, so access to the GitHub account alone is not enough to send out an update.

GitHub sees the internet address of your Mac when it asks, as with any website. Quietscape sends nothing else about you. If only an administrator may change the app, the update is not installed and the menu offers the download page instead.

If you build your own copy, make your own key with `Share/Key.swift` and change the address in `Base/Update.swift`. Otherwise your copy is replaced by the next official version. An empty key switches updates off.

## Measured

On 25 Dec 2026, on a MacBook Air M4, twice for 20 seconds with 12 copies running at once. The screen and the system's own drawing are not included.

| | Energy | One CPU core | Memory |
|---|---|---|---|
| Dotted wallpapers | 0.6 to 0.8 mW | 0.3% | 12 to 13 MB |
| Painted wallpapers | 0.2 to 0.3 mW | 0.1 to 0.2% | 14 to 25 MB |
| Rice Terraces Vivid, version 1.1 | 0.3 mW | 0.1% | 19 to 20 MB |
| Rice Terraces Vivid with the notch board, now | 0.3 mW | 0.1 to 0.2% | 16 MB |

The first two rows are without the notch board and without the memory setting that the installed app uses. Copied pictures take up to 10 MB more.

The installed app, with Snow Vanilla and the notch board in daily use, took 0.5 to 0.8 mW, 0.45 to 0.52% of one core and 14 to 21 MB.
