# Ricing

My Fedora KDE setup. This repo holds my configs and a setup script that installs them into `~/.config`.

## Layout

- `setup.sh`: installs every module in the repo. Run this.
- `fastfetch/config.jsonc`: fastfetch config template.
- `fastfetch/kori_color.ans`: colored braille logo shown by fastfetch.
- `fastfetch/preview.png`: screenshot of the result.
- `starship/starship.toml`: Starship prompt config.

## Usage

Install fastfetch and Starship first (on Fedora: `sudo dnf install fastfetch starship`), then run:

```
chmod +x setup.sh
./setup.sh
```

Add this line to `~/.bashrc` if it isn't there already, then open a new terminal:

```
eval "$(starship init bash)"
```

The script fills in your home directory path, so the config works on any account. Existing configs are backed up with a timestamp before being replaced. If fastfetch or Starship rejects the new config, the script restores the backup.

## Fastfetch

A colored braille Kori logo shown next to system info when I run `fastfetch`.

## Starship

My prompt preset, using the JetBrainsMono Nerd Font symbols.

## Requirements

- fastfetch
- Starship
- A terminal with truecolor support and a Nerd Font (JetBrainsMono Nerd Font)

## Preview

![fastfetch preview](fastfetch/preview.png)