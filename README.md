# Ricing

My Fedora KDE setup, starting with a colored braille Kori logo for fastfetch.

## Fastfetch

A colored braille Kori logo shown next to system info when I run `fastfetch`.

### Files

- `setup.sh`: installs the fastfetch config and logo into `~/.config/fastfetch/`.
- `fastfetch/config.jsonc`: fastfetch config with the logo and module layout.
- `fastfetch/kori_color.ans`: colored braille logo that fastfetch displays.

### Usage

Install fastfetch first, then run the setup script from the repo root:

```
chmod +x fastfetch/setup.sh
./fastfetch/setup.sh
fastfetch
```

The config points the logo at `/home/jackoftrades/.config/fastfetch/kori_color.ans`. On another account, change that path to match your home directory.

## Requirements

- fastfetch
- A terminal with truecolor support and a Nerd Font

## Preview

![fastfetch preview](/fastfetch/preview.png)