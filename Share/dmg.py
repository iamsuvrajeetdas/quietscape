# How Quietscape.dmg looks when it opens. Read by dmgbuild, see install.sh.
format = "ULMO"
files = ["build/Quietscape.app"]
symlinks = {"Applications": "/Applications"}
background = "build/back.png"  # dmgbuild adds back@2x.png by itself
window_rect = ((200, 120), (620, 388))  # 360 for the picture and 28 for the title bar
default_view = "icon-view"
icon_size = 96
text_size = 13
icon_locations = {"Quietscape.app": (180, 140), "Applications": (440, 140)}
