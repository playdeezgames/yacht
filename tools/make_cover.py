#!/usr/bin/env python3
"""assets/cover.png (630x500) from the game's own art: the felt, the Yacht title and five dice."""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
IMG = ROOT / "web" / "img"

W, H = 630, 500
cover = Image.new("RGBA", (W, H), (0, 128, 64, 255))
title = Image.open(IMG / "yacht.png").convert("RGBA")
title = title.resize((int(title.width * 1.6), int(title.height * 1.6)), Image.LANCZOS)
cover.alpha_composite(title, ((W - title.width) // 2, 70))

faces = ["five", "five", "five", "five", "five"]  # a yacht
size = 104
gap = (W - 5 * size) // 6
for i, face in enumerate(faces):
    die = Image.open(IMG / f"die-{face}.png").convert("RGBA").resize((size, size), Image.LANCZOS)
    cover.alpha_composite(die, (gap + i * (size + gap), 300))

out = ROOT / "assets" / "cover.png"
out.parent.mkdir(parents=True, exist_ok=True)
cover.convert("RGB").save(out)
print(out, cover.size)
