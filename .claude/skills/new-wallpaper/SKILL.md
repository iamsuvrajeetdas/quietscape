---
name: new-wallpaper
description: Use when someone asks for a new wallpaper, theme, desktop or screen saver, or describes a scene they want on their Mac ("make a wallpaper of…"), however short or complex the request is. Builds one complete Quietscape wallpaper in the family style, with a matching screen saver and top bar scene.
---

# New wallpaper

One request makes one complete wallpaper. It gets its own scene, colors and mood, in the family style. The screen saver comes with it.

## 1. Style first

1. Read `STYLE.md`. It decides the look. The request decides the scene.
2. For a real place, look at photos or a video of it first and name the shapes people know it by. Ask for a recording if you find none.
3. Fill in "The layers" from `STYLE.md` for this idea, one line per layer, from the view to the top bar. Draw nothing before this is done.
   Then fill in its card. For a complex idea, say where each part went.
4. Show the card before you build. Ask only if the scene itself is unclear.

Never bend the style to fit an idea. If the idea breaks a rule, name the rule and offer a version that keeps it.

## 2. Build it

- Copy the shape of `Themes/AmazonVivid/AmazonVivid.swift`.
- Fill in `rim`: 4 to 6 strong colors from the picture, for the light around the notch. They blend into each other and the last one into the first. Put a color between two that would turn gray, such as teal between blue and yellow. The check finds gray.
- Choose the view first: read "The view" in `STYLE.md`. Paint the ground with `Land` and a `Camera`, as `Themes/Desert/Desert.swift` does.
- Draw into `Pixels` with `Shades`. Mark the one material that moves with `cycle`, or let something small pass with `fall`. Hand the result to `Cycle`.
- Use `noise` and `rough` instead of random numbers, so the picture is the same every time.
- Read "Color cycling" in `STYLE.md` before you choose the shades of the part that moves.

Then:

1. Create the top bar scene as a function that returns a `Burst`. Copy the shape of `Themes/AmazonVivid/SlothAndToucan.swift`. The strip is 230 x 33 points. Draw with `pen(chalk, scale)`. Make at least two acts.
2. Add the wallpaper to the list in `Themes/All.swift`. The menu, the window and the screen saver pick it up from there.
3. Do not change `Base/` or the values in `Style/Kit.swift` and `Style/Vivid.swift`. If a wallpaper needs that, say what and why first.

`tick` runs ten times a second. Move layers in it by whole cells. Never redraw a picture in it. Everything is computed: no photos, videos, screenshots, web pages, network or AI calls.

## 3. Prove it

1. Run `./install.sh`. It builds, checks every wallpaper for faults and for the family style, and installs.
2. Run `./install.sh --check <folder>`. It saves pictures and installs nothing. Look at the picture next to Amazon Vivid, and at the moving top bar. Would someone say the same person made both? Fix what looks wrong.
3. Pick the wallpaper and measure for 30 seconds with `proc_pid_rusage`. Limits: 1% of one core, about 8 million instructions a second between top bar scenes, 20 MB of memory before the window is first opened.
4. Show the picture and the moving top bar.
5. Add a column to the card in `STYLE.md`. Add a row with the measured numbers to the table in `README.md`. `./install.sh --dmg` draws the picture in `README.md` again.
