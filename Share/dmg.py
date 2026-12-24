# How Quietscape.dmg looks when it opens. Read by dmgbuild, see install.sh.
format = "ULMO"
files = ["build/Quietscape.app"]
symlinks = {"Applications": "/Applications"}
icon = "Share/Icon.icns"
background = "build/back.png"  # dmgbuild adds back@2x.png by itself
window_rect = ((200, 80), (760, 760))  # 732 for the picture and 28 for the title bar
default_view = "icon-view"
icon_size = 96
text_size = 13
icon_locations = {"Quietscape.app": (210, 104), "Applications": (550, 104)}
