# Quietscape

Moving wallpapers for your Mac that barely touch the battery. If your Mac has a notch, it also becomes a place to find what you copied.

<a href="https://github.com/iamsuvrajeetdas/quietscape/releases/latest/download/Quietscape.dmg"><img src="Share/download.svg" alt="Download for Mac" width="260"></a>

Free, 1 MB, for macOS 13 or later. [How to install it](#install), [how to use it as a screen saver](#use-it-as-a-screen-saver)

![The eight wallpapers](Share/wallpapers.jpg)

| Wallpaper | Style | What moves | Processor | Power | Memory |
|---|---|---|---|---|---|
| Snow Vanilla | Dots | Falling snow | 0.4% | 0.8 mW | 11 MB |
| Snow Vivid | Painted | Falling snow | 0.2% | 0.4 mW | 19 MB |
| Amazon Vanilla | Dots | Rain and a river | 0.4% | 0.7 mW | 12 MB |
| Amazon Vivid | Painted | The river | 0.2% | 0.4 mW | 13 MB |
| Rice Terraces Vivid | Painted | Water in the fields | 0.2% | 0.3 mW | 17 MB |
| Jodhpur Vivid | Painted | The lake | 0.2% | 0.4 mW | 11 MB |
| Desert Vivid | Painted | Blowing sand | 0.2% | 0.4 mW | 16 MB |
| Rooftops Vanilla | Dots | Rain | 0.4% | 0.8 mW | 11 MB |

This is what Quietscape 1.3 itself uses on a MacBook Air M4, with the notch board on. Processor means the share of one core. [How it was measured](DETAILS.md#measured)

## Install

macOS blocks Quietscape the first time, because I don't pay for an Apple developer account. The steps below show how to allow it. You need about two minutes.

**1. Drag it to Applications.** Click the download button and open `Quietscape.dmg` from your Downloads folder. Drag Quietscape onto the Applications folder.

<img src="Share/step1.png" alt="An arrow from the Quietscape icon to the Applications folder" width="360">

**2. Open it and click Done.** Open your Applications folder and double-click Quietscape. macOS says it was not opened. Don't click Move to Bin, which is called Move to Trash on some Macs.

<img src="Share/step2.png" alt="The message that Quietscape was not opened, with a ring around Done" width="360">

**3. Click Open Anyway in System Settings.** Click the Apple menu in the top left corner, then System Settings, then Privacy & Security. Scroll down to Security.

<img src="Share/step3.png" alt="Privacy and Security in System Settings, with a ring around Open Anyway" width="360">

**4. Click Open Anyway again.** Then type your Mac's password or use Touch ID.

<img src="Share/step4.png" alt="The question whether to open Quietscape, with a ring around Open Anyway" width="360">

**5. Pick a wallpaper.** Click the one you like. Later, use the icon in the menu bar to switch.

<img src="Share/step5.png" alt="Four wallpapers, one of them chosen" width="360">

### If it doesn't work

- There is no Open Anyway button: double-click Quietscape again, click Done, and go straight back to Privacy & Security. The button disappears after about an hour.
- It is still missing on a work or school Mac: only the people who manage that Mac can allow it.
- You clicked Move to Bin: start again from step 1.

## Updates

You install Quietscape once. After that, new versions and new wallpapers arrive by themselves. Quietscape looks for them on GitHub once a day and installs them when your display turns off or when you quit. If your display stays on for a whole day, Quietscape restarts itself once for the update. Your wallpaper stays the one you picked.

Every update is signed, and Quietscape refuses one with a wrong signature. To switch updates off, click the menu bar icon and then Update Automatically.

If you have version 1.2.1 or older, download it once more from this page.

## Use it as a screen saver

On macOS 14 or later, the screen saver changes with the wallpaper you pick.

If yours didn't change, click the menu bar icon and then Choose Quietscape as Screen Saver. System Settings opens, and you select Quietscape there.

## The notch

Rest the mouse on the notch. Your last copied texts, pictures and screenshots are there. Click one to copy it again, or drag it into another app.

<img src="Share/notch.png" alt="The notch board with five pictures and five texts" width="462">

Your copies never leave your Mac. They are gone when you quit or when an update is installed. Copies that a password app marks as secret are skipped. A password copied from anywhere else shows up on the board like any other text. macOS asks once if Quietscape may see your Desktop, because screenshots are saved there. To switch the board off, click the menu bar icon and then Notch Board.

## Battery

The table above shows each wallpaper. In daily use it can reach about half a percent of one core. The wallpaper stops when a window covers it or the display is off.

## Remove it

Click the menu bar icon, then Remove Quietscape. Your old wallpaper and screen saver come back.

## For developers

[DETAILS.md](DETAILS.md) explains how it works, how to build it and how to add your own wallpaper. The license is [MIT](LICENSE).
