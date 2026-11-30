# Ricing

My Fedora KDE setup, starting with a colored braille Kori logo for fastfetch.

## Fastfetch

A colored braille Kori logo shown next to system info when I run `fastfetch`.

### Files

- `485px-Mascot-kori-kde30logo-kori.png`: source image for the logo.
- `kori_braille.py`: generates plain braille art (`kori_plain.txt`) and colored art (`kori_color.ans`) from the image.
- `colorize_braille.py`: colors existing braille art (`kori_plain.txt`) using colors sampled from the image.
- `kori_plain.txt`: plain braille art, no color codes.
- `kori_color.ans`: colored braille art for fastfetch.

### Usage

Generate both files from the image, 40 characters wide:

```
python3 kori_braille.py 485px-Mascot-kori-kde30logo-kori.png 40 > kori_color.ans
```

Or color an existing braille file, such as a pasted `kori_plain.txt`:

```
python3 colorize_braille.py kori_plain.txt 485px-Mascot-kori-kde30logo-kori.png > kori_color.ans
```

Copy the result to fastfetch:

```
cp kori_color.ans ~/.config/fastfetch/kori.ans
fastfetch
```

## Requirements

- Python 3
- Pillow (`pip install pillow`)
- fastfetch
- A terminal with truecolor support and a Nerd Font

## Preview

![fastfetch preview](preview.png)