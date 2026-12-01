#!/usr/bin/env bash
# Ricing setup: installs the dotfiles in this repo into ~/.config.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST_ROOT="$HOME/.config"
TMP_CONFIG=""

log()  { printf '==> %s\n' "$*"; }
warn() { printf 'warning: %s\n' "$*" >&2; }
die()  { printf 'error: %s\n' "$*" >&2; exit 1; }

cleanup() {
    if [ -n "$TMP_CONFIG" ] && [ -f "$TMP_CONFIG" ]; then
        rm -f "$TMP_CONFIG"
    fi
}
trap cleanup EXIT

check_home() {
    [ -n "${HOME:-}" ] || die "HOME is not set"
}

# Installs fastfetch config and logo. Returns non-zero on failure.
setup_fastfetch() {
    local src_dir="$REPO_DIR/fastfetch"
    local dest_dir="$DEST_ROOT/fastfetch"
    local config_name="config.jsonc"
    local logo_name="kori_color.ans"
    local backup=""

    log "== fastfetch =="

    # Prerequisites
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

    # Source files
    for f in "$config_name" "$logo_name"; do
        [ -f "$src_dir/$f" ] || die "missing $src_dir/$f"
    done

    # Destination
    mkdir -p "$dest_dir" || die "cannot create $dest_dir"
    [ -w "$dest_dir" ] || die "$dest_dir is not writable"

    # Back up existing config
    if [ -f "$dest_dir/$config_name" ]; then
        backup="$dest_dir/$config_name.$(date +%Y%m%d-%H%M%S).bak"
        cp "$dest_dir/$config_name" "$backup"
        log "backed up existing config to $backup"
    fi

    # Generate config with the home path filled in
    local home_esc
    home_esc="$(printf '%s' "$HOME" | sed 's/[&|]/\\&/g')"
    TMP_CONFIG="$(mktemp "$dest_dir/.$config_name.XXXXXX")"
    sed "s|__HOME__|$home_esc|g" "$src_dir/$config_name" > "$TMP_CONFIG"

    if grep -q '__HOME__' "$TMP_CONFIG"; then
        die "placeholder replacement failed in generated config"
    fi

    chmod 644 "$TMP_CONFIG"
    mv -f "$TMP_CONFIG" "$dest_dir/$config_name"
    TMP_CONFIG=""

    # Logo
    cp -f "$src_dir/$logo_name" "$dest_dir/$logo_name"
    chmod 644 "$dest_dir/$logo_name"
    [ -f "$dest_dir/$logo_name" ] || die "logo not found at $dest_dir/$logo_name"

    # Validate; roll back if fastfetch rejects the config
    if ! fastfetch -c "$dest_dir/$config_name" >/dev/null 2>&1; then
        warn "fastfetch rejected the new config"
        if [ -n "$backup" ]; then
            cp -f "$backup" "$dest_dir/$config_name"
            warn "restored previous config from $backup"
        else
            warn "no previous config to restore; check $dest_dir/$config_name"
        fi
        return 1
    fi

    log "fastfetch installed to $dest_dir"
}

main() {
    check_home
    setup_fastfetch || die "fastfetch setup failed"
    log "done. run: fastfetch"
}

main "$@"