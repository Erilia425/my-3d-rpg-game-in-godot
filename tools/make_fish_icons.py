"""Draw original fish icons for the Hollow's river species.

    python tools/make_fish_icons.py
"""
import os
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(os.path.dirname(__file__)), "assets", "icons", "items")
SPECIES = {
    "bramblefin": ((92, 140, 126), (222, 122, 84), (36, 64, 58)),
    "goldstripe": ((214, 172, 78), (244, 226, 160), (110, 82, 30)),
    "buttonfish": ((126, 186, 196), (226, 240, 236), (48, 88, 96)),
    "root_slip": ((92, 74, 66), (148, 128, 110), (38, 30, 28)),
    "threadfin": ((188, 196, 218), (240, 236, 252), (90, 92, 128)),
}


def draw(name, body, belly, ink, trailing):
    image = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(image)
    d.rounded_rectangle([0, 0, 63, 63], radius=10, fill=(226, 232, 228, 255))
    d.ellipse([10, 20, 48, 45], fill=body, outline=ink, width=2)
    d.ellipse([16, 34, 46, 45], fill=belly)
    d.polygon([(48, 32), (60, 22), (60, 43)], fill=body, outline=ink)
    d.polygon([(26, 22), (31, 13), (37, 22)], fill=body, outline=ink)
    d.ellipse([16, 28, 20, 32], fill=(18, 22, 26, 255))
    if trailing:
        for x in range(12, 34, 4):
            d.line([(x, 42), (x - 3, 54)], fill=(214, 220, 236, 200), width=1)
    else:
        for i in range(3):
            d.line([(22 + i * 5, 24), (24 + i * 5, 32)], fill=ink, width=1)
    path = os.path.join(OUT, name + ".png")
    image.save(path)
    print("wrote", path)


for species, colours in SPECIES.items():
    draw(species, *colours, trailing=(species == "threadfin"))
