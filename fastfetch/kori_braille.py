#!/usr/bin/env python3
"""Convert an image to colored braille art for terminals (fastfetch-ready)."""
import sys
from PIL import Image

WIDTH = 40          # output width in characters
ALPHA_MIN = 128     # pixels more transparent than this are empty
GAMMA = 1.5         # higher = darker shadows, 1.0 = unchanged
SATURATION = 1.0    # 1.0 = original, lower = more muted

DOT_BITS = [[0x01, 0x08],
            [0x02, 0x10],
            [0x04, 0x20],
            [0x40, 0x80]]

def shade(c):
    return int(255 * ((c / 255) ** GAMMA))

def desaturate(r, g, b):
    gray = (r + g + b) / 3
    return tuple(int(gray + (c - gray) * SATURATION) for c in (r, g, b))

def convert(path, width=WIDTH):
    img = Image.open(path).convert("RGBA")
    dot_w = width * 2
    dot_h = round(img.height * dot_w / img.width)
    dot_h += (-dot_h) % 4
    img = img.resize((dot_w, dot_h), Image.LANCZOS)
    px = img.load()

    plain, colored = [], []
    for cy in range(0, dot_h, 4):
        p_line, c_line = [], []
        for cx in range(0, dot_w, 2):
            bits, rs, gs, bs, n = 0, 0, 0, 0, 0
            for dy in range(4):
                for dx in range(2):
                    r, g, b, a = px[cx + dx, cy + dy]
                    if a < ALPHA_MIN:
                        continue
                    bits |= DOT_BITS[dy][dx]
                    rs += r; gs += g; bs += b; n += 1
            ch = chr(0x2800 + bits)
            p_line.append(ch)
            if n == 0:
                c_line.append(" ")
            else:
                r, g, b = desaturate(rs / n, gs / n, bs / n)
                c_line.append(f"\x1b[38;2;{shade(r)};{shade(g)};{shade(b)}m{ch}")
        plain.append("".join(p_line))
        colored.append("".join(c_line) + "\x1b[0m")

    blank = chr(0x2800)
    while plain and not plain[0].strip(blank):
        plain.pop(0); colored.pop(0)
    while plain and not plain[-1].strip(blank):
        plain.pop(); colored.pop()
    return plain, colored

if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit("usage: kori_braille.py <image> [width]")
    w = int(sys.argv[2]) if len(sys.argv) > 2 else WIDTH
    plain, colored = convert(sys.argv[1], w)
    with open("kori_plain.txt", "w", encoding="utf-8") as f:
        f.write("\n".join(line.rstrip(chr(0x2800)) for line in plain) + "\n")
    print("\n".join(colored))