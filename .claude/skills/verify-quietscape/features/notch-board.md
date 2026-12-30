# Notch board

A thin line of light travels around the notch, once in a minute, in the colors of the wallpaper. When the mouse comes near, the black shape opens into one row with the last copied texts, pictures and screenshots.

## Sub-features

- `light`: closed, only the light shows, exactly around the notch.
- `open`: it opens when the mouse rests at the notch and closes when it leaves.
- `collect`: up to 20 texts and 10 pictures, newest first, nothing twice. A link shows its site first.
- `secret`: copies that a password app marks as secret are never read.
- `again`: a click copies an item again.
- `drag-out`: an item can be dragged into another app.
- `drop-in`: a picture or a text can be dropped on the notch.
- `scroll`: older items come with a scroll.
- `off`: switched off, it is gone and collects nothing.
- `polite`: it never takes the keyboard, and clicks beside the notch reach the menu bar.

## How to get to it (user POV)

- Move the mouse to the notch and rest there.
- With VoiceOver, press the button "Your copies and screenshots".
- Drag something onto the notch.
- Switch it: menu bar icon, then Notch Board. Or right click on it, then Hide Notch Board.

## Driving it with install.sh and look.swift

Preconditions: a Mac with a notch, lid open, `doctor` says `notch board: on`.

- **Rules.** Run `./install.sh --check proof/check`. The line `ok: notch, … checks` appears. Look at the pictures that start with a number, such as `1-filled.png`.
- **Real windows.** Run `./install.sh --live 2>&1 | tee proof/live.txt`. It ends with `The live test passed.`
- **Full screen apps.** Run `./install.sh --live --fullscreen`. The light hides in a full screen app and comes back.
- **On the screen.** Take two pictures of the notch, 15 seconds apart: `screencapture -x -R <x>,0,<width>,60 proof/notch-1.png`, with x and width from the wide layer 25 window in `look.swift windows`. The line touches the notch on all sides, and its colors have moved.
- **By hand.** Ask the person to copy a text, open the notch, click it and paste.

## Gotchas

- `It never pushes itself to the front` can fail when the live test is started from an app that fights for the front. It failed in some runs and passed in others with the same code. Run it again on `main` before you blame a change, and report it either way.
- Do not use this Mac's mouse or keyboard while `--live` runs.
- macOS can turn a layer upside down. Position is tested, but look at a picture too.
- Copies live in memory only. Quitting or installing empties the board, so installing a new build loses what the person collected.
- Without a notch, or with the lid closed, there is no board and it collects nothing.
