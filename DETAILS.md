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
    W2[The colors of your wallpaper] --> L[A line of light around the notch]
```

## The layers of the app

The arrows show what builds on what. A wallpaper never touches the system. The core knows only the list of wallpapers and the ids of removed ones.

```mermaid
flowchart TD
    subgraph P[What you use]
        A[App: menu, wallpaper window, setup, updates]
        N[Notch board]
        V[Screen saver]
    end
    T[Themes: one folder per wallpaper]
    K[Core: what a wallpaper is, the scene, your pick]
    Y[Style: pixels, shades, color cycling, camera, top bar scenes]
    A --> N
    A --> K
    V --> K
    K --> T
    T --> Y
```

The core is two files, `Base/Theme.swift` and `Base/SceneView.swift`. The app and the screen saver are built from the same core, style and themes, so they always show the same picture. A new wallpaper is a new folder in `Themes/` and one word in `Themes/All.swift`. Nothing else changes.

## Folders

- `Base/`: desktop windows, menu, pause rules, screen saver, setup and checks
- `Notch/`: the board behind the notch, and the light around it
- `Style/`: pixels, shades, color cycling, the camera and the pen for top bar scenes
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

## Test a feature

The [feature list](.claude/skills/verify-quietscape/features/README.md) says what the app can do, and how to test each feature in the real app. Claude Code follows it by itself. Change the list together with the feature.

## Add a wallpaper

Copy `Themes/AmazonVivid/`, change it, and add it to `Themes/All.swift`. Fill in the layers and the card in [STYLE.md](STYLE.md) before you draw. The checks tell you which rule a wallpaper breaks. With Claude Code you can also just ask for one in this folder.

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

For a screenshot folder of your own macOS does send one, so a new picture shows at once. macOS saves a screenshot only after its small preview in the corner is gone, about 5 seconds. If you drag that preview onto the notch, the app saves it in that folder. A folder inside Desktop, Documents or Downloads is only read while the board is open.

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

The table in the README shows version 1.6, measured on 30 Dec 2026 on a MacBook Air M4. All seven wallpapers ran at once for 12 seconds, three times, each in a test program with its own notch board and the light moving and the memory setting of the installed app. Each number is the middle one of the three. The numbers cover Quietscape itself. The screen and the system's own drawing are not included.

Without the light it is about 0.3% of one core. The top bar scenes and an open notch board use more for a few seconds. Copied pictures take up to 10 MB more.
