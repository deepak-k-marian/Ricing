# Ricing

My Fedora KDE setup, starting with a colored braille Kori logo for fastfetch.

## Fastfetch

A colored braille Kori logo shown next to system info when I run `fastfetch`.

### Files

- `fastfetch/setup.sh`: installs the fastfetch config and logo into `~/.config/fastfetch/`.
- `fastfetch/config.jsonc`: fastfetch config template with the logo and module layout.
- `fastfetch/kori_color.ans`: colored braille logo that fastfetch displays.

### Usage

Install fastfetch first (on Fedora: `sudo dnf install fastfetch`), then run the setup script:

```
chmod +x fastfetch/setup.sh
./fastfetch/setup.sh
fastfetch
```

The setup script fills in your home directory path, so the config works on any account. If a config already exists in `~/.config/fastfetch/`, it is backed up with a timestamp before being replaced. If fastfetch rejects the new config, the script restores the backup.

## Requirements

- fastfetch
- A terminal with truecolor support and a Nerd Font

## Preview

![fastfetch preview](fastfetch/preview.png)