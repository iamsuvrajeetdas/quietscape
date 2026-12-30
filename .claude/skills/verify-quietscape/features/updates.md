# Updates

Quietscape asks GitHub once a day for a new version, checks its signature and installs it while the display is off or when it quits.

## Sub-features

- `update-find`: only a newer version counts.
- `update-refuse`: a wrong signature, a damaged file or a version for a newer macOS is thrown away.
- `update-install`: the app is replaced and starts again, with the same wallpaper.
- `update-off`: Update Automatically in the menu switches it off.
- `update-blocked`: if only an administrator may change the app, the menu offers Download Version …

## How to get to it (user POV)

- Nothing to do. It happens by itself.
- Menu bar icon, then Update Automatically.

## Driving it with install.sh and look.swift

Preconditions: none.

- **Packages.** Run `./install.sh --check`. `ok: updates, … packages` appears. It tries good, broken and forged packages.
- **Before a release.** `./install.sh --release <notes>` tests the signed file the way the apps out there do and prints `ok: the update is signed and complete` before it publishes. Only the owner starts a release, and only the owner types the password.
- **After a release.** Download `Quietscape.dmg` from the latest release into an empty folder, compare `shasum -a 256` with the digest in `gh release view --json assets`, open the image and run `codesign --verify --deep --strict` on the app. The version is the new one, and `lipo -archs` prints `x86_64 arm64`.

## Gotchas

- A broken release cannot repair itself, because the broken app is what looks for the next one. Start the finished app before you publish.
- An installed copy with an empty key never updates, and its menu has no Update Automatically.
- The step from one published version to the next on a real Mac takes up to a day. Do not claim it from the check alone.
