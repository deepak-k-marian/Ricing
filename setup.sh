#!/usr/bin/env bash
# Ricing setup: installs the dotfiles in this repo into ~/.config and ~/.bashrc.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST_ROOT="$HOME/.config"
BASHRC="$HOME/.bashrc"
BEGIN_MARK="# >>> ricing >>>"
END_MARK="# <<< ricing <<<"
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

# Ensures a command exists. Offers to install it with dnf when run interactively.
ensure_pkg() {
    local pkg="$1"
    if command -v "$pkg" >/dev/null 2>&1; then
        return 0
    fi
    if [ -t 0 ] && command -v dnf >/dev/null 2>&1; then
        read -r -p "$pkg is not installed. Install it now with dnf? [y/N] " answer
        if [[ "$answer" =~ ^[Yy]$ ]]; then
            sudo dnf install -y "$pkg" || die "$pkg install failed"
            return 0
        fi
    fi
    die "$pkg is not installed. Install it first: sudo dnf install $pkg"
}

# Installs fastfetch config and logo. Returns non-zero on failure.
setup_fastfetch() {
    local src_dir="$REPO_DIR/fastfetch"
    local dest_dir="$DEST_ROOT/fastfetch"
    local config_name="config.jsonc"
    local logo_name="kori_color.ans"
    local backup=""

    log "fastfetch"
    ensure_pkg fastfetch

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

# Installs the Starship prompt config. Returns non-zero on failure.
setup_starship() {
    local src="$REPO_DIR/starship/starship.toml"
    local dest="$DEST_ROOT/starship.toml"
    local backup=""

    log "starship"
    ensure_pkg starship

    [ -f "$src" ] || die "missing $src"
    [ -w "$DEST_ROOT" ] || die "$DEST_ROOT is not writable"

    # Back up existing config
    if [ -f "$dest" ]; then
        backup="$dest.$(date +%Y%m%d-%H%M%S).bak"
        cp "$dest" "$backup"
        log "backed up existing config to $backup"
    fi

    # Write atomically
    TMP_CONFIG="$(mktemp "$DEST_ROOT/.starship.toml.XXXXXX")"
    cp -f "$src" "$TMP_CONFIG"
    chmod 644 "$TMP_CONFIG"
    mv -f "$TMP_CONFIG" "$dest"
    TMP_CONFIG=""

    # Validate; roll back if starship rejects the config
    if ! STARSHIP_CONFIG="$dest" starship prompt >/dev/null 2>&1; then
        warn "starship rejected the new config"
        if [ -n "$backup" ]; then
            cp -f "$backup" "$dest"
            warn "restored previous config from $backup"
        else
            rm -f "$dest"
            warn "removed invalid config; no previous config to restore"
        fi
        return 1
    fi

    log "starship installed to $dest"
}

# Writes the managed Starship and fastfetch block into ~/.bashrc.
# Only the block between the markers is replaced; everything else is kept.
setup_bashrc() {
    local backup=""
    local block tmp

    log "bashrc"
    [ -f "$BASHRC" ] || touch "$BASHRC"
    [ -w "$BASHRC" ] || die "$BASHRC is not writable"

    read -r -d '' block <<'EOF' || true
# >>> ricing >>>
# Managed by setup.sh in the Ricing repo. Edit the repo, not this block.
if command -v starship >/dev/null 2>&1; then
    eval "$(starship init bash)"
fi

if [ "${TERM_PROGRAM:-}" != "vscode" ] && [ -z "${VSCODE_INJECTION:-}" ] && command -v fastfetch >/dev/null 2>&1; then
    fastfetch
fi
# <<< ricing <<<
EOF

    # Back up before touching anything
    backup="$BASHRC.$(date +%Y%m%d-%H%M%S).bak"
    cp "$BASHRC" "$backup"
    log "backed up $BASHRC to $backup"

    # Build the new file: old content minus any previous block, then the new block
    tmp="$(mktemp "$HOME/.bashrc.XXXXXX")"
    TMP_CONFIG="$tmp"
    awk -v b="$BEGIN_MARK" -v e="$END_MARK" '
        index($0, b) == 1 { skip = 1; next }
        index($0, e) == 1 { skip = 0; next }
        !skip { print }
    ' "$BASHRC" > "$tmp"
    printf '\n%s\n' "$block" >> "$tmp"

    # Validate the syntax before replacing the real file
    if ! bash -n "$tmp"; then
        die "generated bashrc has a syntax error; $BASHRC was not changed (backup: $backup)"
    fi

    chmod 644 "$tmp"
    mv -f "$tmp" "$BASHRC"
    TMP_CONFIG=""
    log "bashrc block written; open a new terminal to see it"
}

main() {
    check_home
    setup_fastfetch || die "fastfetch setup failed"
    setup_starship || die "starship setup failed"
    setup_bashrc || die "bashrc setup failed"
    log "done. open a new terminal, or run: fastfetch"
}

main "$@"