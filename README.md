# Ricing

My Fedora KDE setup, starting with a colored braille Kori logo for fastfetch.

## Fastfetch

A colored braille Kori logo shown next to system info when I run `fastfetch`.

### Files

- `fastfetch/config.jsonc`: fastfetch config with the logo and module layout.
- `fastfetch/kori_color.ans`: colored braille logo that fastfetch displays.

### Usage

Copy both files into fastfetch's config folder, then run it:

```
mkdir -p ~/.config/fastfetch
cp fastfetch/config.jsonc fastfetch/kori_color.ans ~/.config/fastfetch/
fastfetch
```

The config points the logo at `/home/jackoftrades/.config/fastfetch/kori_color.ans`. On another account, change that path to match your home directory.

## Requirements

- fastfetch
- A terminal with truecolor support and a Nerd Font

## Preview

![fastfetch preview](/fastfetch/preview.png)