# Makes the pictures from Pictures.swift smaller. Read by install.sh --dmg.
from glob import glob
from PIL import Image

for path in glob("build/Icon.iconset/*.png") + glob("build/back*.png") + ["Share/notch.png"] + glob("Share/step*.png"):
    picture = Image.open(path).convert("RGBA")
    picture.quantize(256, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE).save(path, optimize=True)
Image.open("build/banner.png").convert("RGB").save("Share/banner.jpg", quality=82, optimize=True, progressive=True)
Image.open("build/wallpapers.png").convert("RGB").save("Share/wallpapers.jpg", quality=84, optimize=True, progressive=True)
