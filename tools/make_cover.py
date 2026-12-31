#!/usr/bin/env python3
"""Draws assets/cover.png (630 by 500, itch.io's cover size) from the game's own art (original/images)."""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / "original" / "images"
W, H, CELL = 630, 500, 48  # six times the art's own size

# w water, g grass, p path, t tree, b bush, A tent, T town, @ the player
SCENE = """
wwwwwwwwwwwwwww
wwwwwwwwwwwwwww
wwwwwwwwwwwwwww
wwwwwwwwwwwwwww
wwwwwwwwwwwwwww
wwggggggggggggw
wwgttttgggpTggw
wggtAttggppgggw
wgttttgg@pgbggw
wggttgggppggggw
wwgggggpppgggww
""".split()


def art(path, size):  # the files are the 8 by 8 art at four times its size
    return Image.open(ART / path).convert("RGBA").resize((8, 8), Image.NEAREST).resize((size, size), Image.NEAREST)


names = {"w": "terrains/water.png", "g": "terrains/grass.png", "p": "terrains/path.png", "t": "terrains/tree.png",
         "b": "terrains/bush.png", "A": "tools/tent.png", "T": "towns/copper.png", "@": "creatures/tagon.png"}

cover = Image.new("RGBA", (W, H), (0x20, 0x20, 0x20, 255))
left, top = (W - len(SCENE[0]) * CELL) // 2, H - len(SCENE) * CELL
for y, row in enumerate(SCENE):
    for x, cell in enumerate(row):
        at = (left + x * CELL, top + y * CELL)
        for name in ("g", cell):  # some art is see-through
            tile = art(names[name], CELL)
            cover.paste(tile, at, tile)


def write(text, y, size, color):  # letters are solid blocks: only their ink is copied, over a dark edge
    x = (W - len(text) * size) // 2 + size // 16
    dot = size // 8
    for letter in text.lower():
        glyph = Image.open(ART / "font" / "normal" / color / f"{letter}.png").convert("RGB").resize((8, 8), Image.NEAREST)
        paper = glyph.getpixel((7, 7))
        for gy in range(8):
            for gx in range(8):
                if glyph.getpixel((gx, gy)) != paper:
                    ink[(x + gx * dot, y + gy * dot, dot)] = glyph.getpixel((gx, gy))
        x += size


ink = {}
write("Krostdi", 32, 80, "silver")
write("Island", 120, 80, "silver")
for x, y, dot in ink:
    cover.paste((0, 0, 0, 255), (x - 4, y - 4, x + dot + 8, y + dot + 8))
for (x, y, dot), color in ink.items():
    cover.paste(color + (255,), (x, y, x + dot, y + dot))

(ROOT / "assets").mkdir(exist_ok=True)
cover.convert("RGB").save(ROOT / "assets" / "cover.png", optimize=True)
print("wrote assets/cover.png")
