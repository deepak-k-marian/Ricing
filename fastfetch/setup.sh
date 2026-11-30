#!/usr/bin/env bash
# Installs the fastfetch config and logo into ~/.config/fastfetch/
set -euo pipefail

SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST_DIR="$HOME/.config/fastfetch"
LOGO_NAME="kori_color.ans"
CONFIG_NAME="config.jsonc"

TMP_CONFIG=""
BACKUP=""

log()  { printf '==> %s\n' "$*"; }
warn() { printf 'warning: %s\n' "$*" >&2; }
die()  { printf 'error: %s\n' "$*" >&2; exit 1; }

cleanup() {
    if [ -n "$TMP_CONFIG" ] && [ -f "$TMP_CONFIG" ]; then
        rm -f "$TMP_CONFIG"
    fi
}
trap cleanup EXIT

# 1. Prerequisites
if ! command -v fastfetch >/dev/null 2>&1; then
    if [ -t 0 ] && command -v dnf >/dev/null 2>&1; then
        read -r -p "fastfetch is not installed. Install it now with dnf? [y/N] " answer
        if [[ "$answer" =~ ^[Yy]$ ]]; then
            sudo dnf install -y fastfetch || die "fastfetch install failed"
        else
            die "install fastfetch first: sudo dnf install fastfetch"
        fi
    else
        die "fastfetch is not installed. Install it first: sudo dnf install fastfetch"
    fi
fi
[ -n "${HOME:-}" ] || die "HOME is not set"

# 2. Source files must exist
for f in "$CONFIG_NAME" "$LOGO_NAME"; do
    [ -f "$SRC_DIR/$f" ] || die "missing $SRC_DIR/$f"
done

# 3. Destination must exist and be writable
mkdir -p "$DEST_DIR" || die "cannot create $DEST_DIR"
[ -w "$DEST_DIR" ] || die "$DEST_DIR is not writable"

# 4. Back up any existing config
if [ -f "$DEST_DIR/$CONFIG_NAME" ]; then
    BACKUP="$DEST_DIR/$CONFIG_NAME.$(date +%Y%m%d-%H%M%S).bak"
    cp "$DEST_DIR/$CONFIG_NAME" "$BACKUP"
    log "backed up existing config to $BACKUP"
fi

# 5. Generate the config with the home path filled in.
#    Escape & and | so unusual characters in $HOME don't break sed.
HOME_ESC="$(printf '%s' "$HOME" | sed 's/[&|]/\\&/g')"
TMP_CONFIG="$(mktemp "$DEST_DIR/.$CONFIG_NAME.XXXXXX")"
sed "s|__HOME__|$HOME_ESC|g" "$SRC_DIR/$CONFIG_NAME" > "$TMP_CONFIG"

if grep -q '__HOME__' "$TMP_CONFIG"; then
    die "placeholder replacement failed in generated config"
fi

chmod 644 "$TMP_CONFIG"
mv -f "$TMP_CONFIG" "$DEST_DIR/$CONFIG_NAME"
TMP_CONFIG=""

# 6. Copy the logo
cp -f "$SRC_DIR/$LOGO_NAME" "$DEST_DIR/$LOGO_NAME"
chmod 644 "$DEST_DIR/$LOGO_NAME"

# 7. Check the logo path the config points to
[ -f "$DEST_DIR/$LOGO_NAME" ] || die "logo not found at $DEST_DIR/$LOGO_NAME"

# 8. Check that fastfetch accepts the new config. Roll back if it doesn't.
if ! fastfetch -c "$DEST_DIR/$CONFIG_NAME" >/dev/null 2>&1; then
    warn "fastfetch rejected the new config"
    if [ -n "$BACKUP" ]; then
        cp -f "$BACKUP" "$DEST_DIR/$CONFIG_NAME"
        warn "restored previous config from $BACKUP"
    else
        warn "no previous config to restore; check $DEST_DIR/$CONFIG_NAME"
    fi
    exit 1
fi

log "fastfetch config installed to $DEST_DIR"
log "run: fastfetch"