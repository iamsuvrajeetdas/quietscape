<div align="center">

<img src="Share/banner.jpg" alt="Quietscape: a pixel painting of the blue city of Jodhpur in the evening" width="100%">

<h3>Moving wallpapers for your Mac that barely touch the battery</h3>

If your Mac has a notch, it also holds what you copied and your latest screenshots.

<a href="https://github.com/iamsuvrajeetdas/quietscape/releases/latest/download/Quietscape.dmg"><img src="Share/download.svg" alt="Download for Mac" width="300"></a>

Free, 1 MB, for macOS 13 or later

**[Set it up](#install)** &nbsp;&nbsp; **[See the wallpapers](#wallpapers)** &nbsp;&nbsp; **[Screen saver](#use-it-as-a-screen-saver)** &nbsp;&nbsp; **[The notch](#the-notch)**

</div>

## Install

> [!IMPORTANT]
> **Sorry, I didn't pay for Apple's developer tools.** They cost about $99 a year, so macOS doesn't know me and blocks Quietscape the first time. You allow it once with the four steps below. It takes about two minutes, and after that Quietscape updates itself.

<table>
<tr>
<td width="50%" valign="top">
<img src="Share/step1.png" alt="An arrow from the Quietscape icon to the Applications folder" width="100%">
<h3>1. Drag it over</h3>
Open <code>Quietscape.dmg</code> from your Downloads folder. Drag Quietscape onto Applications.
</td>
<td width="50%" valign="top">
<img src="Share/step2.png" alt="The message that Quietscape was not opened, with a ring around Done" width="100%">
<h3>2. Open it, click Done</h3>
Double-click Quietscape in your Applications folder. macOS blocks it. Click <b>Done</b>, not Move to Bin or Move to Trash.
</td>
</tr>
<tr>
<td width="50%" valign="top">
<img src="Share/step3.png" alt="Privacy and Security in System Settings, with a ring around Open Anyway" width="100%">
<h3>3. Click Open Anyway</h3>
Open the Apple menu, then System Settings, then <b>Privacy &amp; Security</b>. Scroll down to Security.
</td>
<td width="50%" valign="top">
<img src="Share/step4.png" alt="The question whether to open Quietscape, with a ring around Open Anyway" width="100%">
<h3>4. Click it once more</h3>
Click <b>Open Anyway</b> again. Then type your Mac's password or use Touch ID.
</td>
</tr>
</table>

<div align="center">

<img src="Share/step5.png" alt="Four wallpapers, one of them chosen" width="50%">

<h3>5. Pick a wallpaper</h3>

You're done. [Switch any time](#switch-between-them) with the icon in the menu bar.

</div>

<details>
<summary><b>It doesn't work?</b></summary>

- There is no Open Anyway button: double-click Quietscape again, click Done, and go straight back to Privacy & Security. The button disappears after about an hour.
- It is still missing on a work or school Mac: only the people who manage that Mac can allow it.
- You clicked Move to Bin: start again from step 1.

</details>

### Or install it with Git

Your Mac builds the app itself this way, so macOS doesn't block it. You need Apple's free command line tools. If you don't have them, run `xcode-select --install` first.

Paste this into Terminal:

```bash
git clone https://github.com/iamsuvrajeetdas/quietscape && cd quietscape && ./install.sh
```

Or paste this into Claude Code:

```text
Clone https://github.com/iamsuvrajeetdas/quietscape, read its README.md, then run ./install.sh and tell me if every check passed.
```

## Wallpapers

![The seven wallpapers](Share/wallpapers.jpg)

| Wallpaper | What moves | Processor | Power | Memory |
|---|---|---|---|---|
| Park Street Vivid | Christmas lights | 0.4% | 1.1&nbsp;mW | 21&nbsp;MB |
| Paddy Fields Vivid | Wind in the rice | 0.5% | 1.1&nbsp;mW | 22&nbsp;MB |
| Amazon Vivid | The river | 0.5% | 1.2&nbsp;mW | 16&nbsp;MB |
| Snow Vivid | Falling snow | 0.5% | 1.1&nbsp;mW | 22&nbsp;MB |
| Rice Terraces Vivid | Water in the fields | 0.5% | 1.0&nbsp;mW | 20&nbsp;MB |
| Jodhpur Vivid | The lake | 0.4% | 1.2&nbsp;mW | 14&nbsp;MB |
| Desert Vivid | Blowing sand | 0.5% | 1.1&nbsp;mW | 19&nbsp;MB |

This is what Quietscape 1.6 itself uses on a MacBook Air M4, with the light moving around the notch. Processor means the share of one core. [How it was measured](DETAILS.md#measured)

### Switch between them

Click the menu bar icon and pick a name, or choose **Show All Wallpapers…** to see them all. The one on your desktop is large and moves. Click another one to switch.

<img src="Share/window.png" alt="The wallpaper window: Jodhpur Vivid large on the left, all seven wallpapers small on the right" width="750">

## Updates

You install Quietscape once. After that, new versions and new wallpapers arrive by themselves. Quietscape looks for them on GitHub once a day and installs them when your display turns off or when you quit. If your display stays on for a whole day, Quietscape restarts itself once for the update. Your wallpaper stays the one you picked.

Every update is signed, and Quietscape refuses one with a wrong signature. To switch updates off, click the menu bar icon and then Update Automatically.

If you have version 1.2.1 or older, download it once more from this page.

## Use it as a screen saver

On macOS 14 or later, the screen saver changes with the wallpaper you pick.

If yours didn't change, click the menu bar icon and then Choose Quietscape as Screen Saver. System Settings opens, and you select Quietscape there.

## The notch

A thin line of light runs around the notch, in the colors of your wallpaper. Move the mouse to the notch and it opens. Your last copied texts, pictures and screenshots are there in one row.

- **Click** one to copy it again, or **drag** it into another app.
- **Drop** a picture or a text on the notch to add it. It stays until you quit.
- **Screenshots** show up by themselves.

<img src="Share/notch.png" alt="The open notch with three pictures and a link in one row" width="524">

### See screenshots at once

Give your screenshots a folder of their own, and the notch shows each new one the moment macOS saves it:

1. Press Cmd+Shift+5 and click **Options**.
2. Under Save to, choose **Other Location** and make a folder in Pictures, such as Screenshots.

macOS saves a screenshot about 5 seconds after you take it, when the small preview in the corner is gone. If you can't wait, drag that preview onto the notch, and it is saved in that folder.

### Your privacy

Your copies never leave your Mac. They are gone when you quit or when an update is installed. Copies that a password app marks as secret are skipped. A password copied from anywhere else shows up on the board like any other text. macOS asks once if Quietscape may see your Desktop, because screenshots are saved there. To switch the board off, click the menu bar icon and then Notch Board.

## Battery

The table above shows each wallpaper. The top bar scenes use a little more for a few seconds. The wallpaper stops when a window covers it or the display is off.

## Remove it

Click the menu bar icon, then Remove Quietscape. Your old wallpaper and screen saver come back.

## For developers

[DETAILS.md](DETAILS.md) explains how it works, how to build it and how to add your own wallpaper. The [feature list](.claude/skills/verify-quietscape/features/README.md) shows everything the app can do and how each part is tested. The license is [MIT](LICENSE).
