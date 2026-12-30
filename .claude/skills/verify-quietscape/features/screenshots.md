# Screenshots

New screenshots show up in the notch by themselves. If they go to a folder of their own, such as Pictures/Screenshots, the closed notch also says "Saved in …" for a moment, and any other picture in that folder shows up too.

"A folder of its own" means a folder inside your home folder, but not the home folder or Pictures itself, and not inside Desktop, Documents, Downloads or Library. In any other place only real screenshots count.

## Sub-features

- `shots-newest`: the newest 10 pictures, from copies and screenshots together.
- `shots-at-once`: with a folder of its own, a picture shows as soon as macOS has saved it.
- `shots-any`: in such a folder every picture counts, not only screenshots.
- `shots-drop`: a preview that is dropped on the notch is saved in such a folder.
- `shots-desktop`: by default screenshots go to the Desktop. They show when the board opens, and other pictures there stay out.
- `shots-blocked`: if macOS denies the folder, the board says so.

| How it is taken | Where it goes | In the notch |
|---|---|---|
| Cmd+Shift+3, 4 or 5 | A file, after the small preview is gone | Yes |
| The same with Control | The clipboard, no file | Yes, as a copied picture |
| The small preview, dragged onto the notch | The screenshot folder, if it is one of its own. Else only the board, until you quit | Yes |
| The small preview, dragged anywhere else | macOS does not save it | No |
| PNG, JPG, HEIC, TIFF | A file | Yes |
| PDF, screen recording | A file | No |

## How to get to it (user POV)

- Take a screenshot with any shortcut above.
- Choose the folder: Cmd+Shift+5, Options, Save to, Other Location.
- Put a picture into that folder.
- Drop a picture on the notch.

## Driving it with install.sh and look.swift

Preconditions: `doctor` prints a folder of its own, as described above. `F` stands for that folder. The notch is closed.

- **Speed and drops.** Run `./install.sh --live`. It prints `slowest new screenshot: … ms`, and both `a new screenshot is there at once` and `a dropped preview is saved in the folder and shown` pass.
- **Installed app.** Take a small picture, move it in and look at the notch right after:
  `screencapture -x -R 100,200,400,300 proof/quietscape-test-1.png && cp proof/quietscape-test-1.png proof/quietscape-test-2.png && mv proof/quietscape-test-2.png "$F/" && sleep 0.4 && screencapture -x -R <x>,0,<width>,150 proof/saved.png`
  The picture shows "Saved in" and the name of the folder. Delete `"$F/quietscape-test-2.png"`.
- **Not a screenshot.** Do the same with a copy that went through `xattr -c`. It shows up too.
- **By hand.** Ask the person to press Cmd+Shift+4, pick an area and drop the small preview on the notch. A new file is in `F`.

## Gotchas

- macOS waits about 5 seconds, until its small preview is gone, before it writes a file. Quietscape cannot be faster than that. Do not switch the preview off to make a test pass: it belongs to the person.
- "Nothing shows up" is often a preview that was dragged away. Look into the folder first. An empty folder means macOS never saved it.
- A folder that was set with `defaults write` counts only after `screencaptureui` has started again.
- `cp` writes a file in pieces, so it can take up to a second. `mv` is what macOS does.
- File names from macOS hold a special space before AM and PM. Use a pattern, not a typed name.
- A dropped picture stays only until you quit if there is no folder of its own.
