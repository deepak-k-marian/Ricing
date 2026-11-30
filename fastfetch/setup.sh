#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
SRC_DIR="$(cd "$(dirname "$0")" && pwd)"
DEST_DIR="$HOME/.config/fastfetch"

if ! command -v fastfetch >/dev/null 2>&1; then
    echo "fastfetch is not installed. Install it first, then run this again." >&2
    exit 1
fi

if [ ! -d "$DEST_DIR" ]; then
    echo "Creating $DEST_DIR"
    mkdir -p "$DEST_DIR"
fi

cp -f "$SRC_DIR/config.jsonc" "$DEST_DIR/config.jsonc"
cp -f "$SRC_DIR/kori_color.ans" "$DEST_DIR/kori_color.ans"

echo "Fastfetch config installed to $DEST_DIR"
echo "Run: fastfetch"