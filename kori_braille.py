#!/usr/bin/env python3
"""Color existing braille art using colors sampled from a source image."""
import sys
from PIL import Image

ALPHA_MIN = 128     # pixels more transparent than this are empty
GAMMA = 1.5         # higher = darker shadows, 1.0 = unchanged
SATURATION = 1.0    # 1.0 = original, lower = more muted

BIT_FOR = {(0, 0): 0x01, (0, 1): 0x02, (0, 2): 0x04, (1, 0): 0x08,
           (1, 1): 0x10, (1, 2): 0x20, (0, 3): 0x40, (1, 3): 0x80}

def shade(c):
    return int(255 * ((c / 255) ** GAMMA))

def desaturate(r, g, b):
    gray = (r + g + b) / 3
    return tuple(int(gray + (c - gray) * SATURATION) for c in (r, g, b))

def main(art_path, image_path):
    with open(art_path, encoding="utf-8") as f:
        lines = [l.rstrip() for l in f.read().split("\n")]
    while lines and not lines[0].strip():
        lines.pop(0)
    while lines and not lines[-1].strip():
        lines.pop()

    rows = len(lines)
    cols = max(len(l) for l in lines)
    img = Image.open(image_path).convert("RGBA")
    img = img.resize((cols * 2, rows * 4), Image.LANCZOS)
    px = img.load()

    out = []
    for row, line in enumerate(lines):
        pieces = []
        for col in range(cols):
            ch = line[col] if col < len(line) else chr(0x2800)
            code = ord(ch) - 0x2800
            rs = gs = bs = n = 0
            if code > 0:
                for (dx, dy), bit in BIT_FOR.items():
                    if not (code & bit):
                        continue
                    r, g, b, a = px[col * 2 + dx, row * 4 + dy]
                    if a < ALPHA_MIN:
                        continue
                    rs += r; gs += g; bs += b; n += 1
            if n == 0:
                pieces.append(" ")
            else:
                r, g, b = desaturate(rs / n, gs / n, bs / n)
                pieces.append(f"\x1b[38;2;{shade(r)};{shade(g)};{shade(b)}m{ch}")
        out.append("".join(pieces) + "\x1b[0m")
    print("\n".join(out))

if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit("usage: colorize_braille.py <art.txt> <image>")
    main(sys.argv[1], sys.argv[2])