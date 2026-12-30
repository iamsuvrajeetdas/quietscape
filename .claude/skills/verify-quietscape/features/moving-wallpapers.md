# Moving wallpapers

A drawn scene lies under the desktop icons on every display. One material in it moves slowly. Now and then a stick figure plays a short scene in the top bar, left of the notch.

## Sub-features

- `scene`: the picture fills every display, below the icons, and never takes a click.
- `motion`: water, snow, sand, wind or lights move.
- `top-bar`: a short scene in the menu bar.
- `pause`: it stops when a window covers it, the display is off, another user is logged in, Low Power Mode or Reduce Motion is on, or you chose Pause.
- `cost`: under 1% of one core while it plays.

## How to get to it (user POV)

- Look at the desktop. It is there after login.
- Menu bar icon, then Pause or Resume.

## Driving it with install.sh and look.swift

Preconditions: `doctor` says `motion: allowed`.

- **Every scene.** Run `./install.sh --check proof/check`. It prints one `ok:` line per wallpaper and saves `<id>.png` and `<id>-bar.gif`. Look at both for the scene you changed.
- **On the desktop.** Run `look.swift windows`. There is one window with a very low layer per display, as large as that display.
- **Motion.** With the desktop in view, take two pictures of that window 5 seconds apart with `screencapture -x -o -l <number>`. They differ.
- **Pause.** Choose Pause in the menu. The first line of the menu says `Paused`. `look.swift power 20` shows about 0%, and two pictures are the same. Choose Resume.
- **Cost.** Run `look.swift power 20` with the desktop in view. It stays under 1%.

## Gotchas

- A window over the whole desktop pauses the scene. A low number is then no proof of a cheap scene.
- The light around the notch and the wallpaper window cost extra. Close the window before you measure.
- Percentages are noisy. Compare two versions by instructions and mW, in the same situation.
- The ids are older than the names: Snow Vivid is `blue-hour`, Jodhpur Vivid is `rajasthan-noon`. Never rename an id, because it is saved as the user's choice.
