# Ricing

My Fedora KDE setup. This repo holds my configs and a setup script that installs them into `~/.config`.

## Layout

- `setup.sh`: installs every module in the repo. Run this.
- `fastfetch/config.jsonc`: fastfetch config template.
- `fastfetch/kori_color.ans`: colored braille logo shown by fastfetch.
- `fastfetch/preview.png`: screenshot of the result.

## Usage

Install fastfetch first (on Fedora: `sudo dnf install fastfetch`), then run:

```
chmod +x setup.sh
./setup.sh
fastfetch
```

The script fills in your home directory path, so the config works on any account. Existing configs are backed up with a timestamp before being replaced. If fastfetch rejects the new config, the script restores the backup.

## Fastfetch

A colored braille Kori logo shown next to system info when I run `fastfetch`.

## Requirements

- fastfetch
- A terminal with truecolor support and a Nerd Font

## Preview

![fastfetch preview](fastfetch/preview.png)