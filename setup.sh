#!/usr/bin/env bash
# Ricing setup: installs the dotfiles in this repo into ~/.config and ~/.bashrc.

# =============================================================================
# RICING: HANDOVER NOTES
#
# WHAT THIS IS
#   A personal Fedora KDE rice. One script (setup.sh) installs the configs in
#   this repo into the current user's home directory. Modules so far:
#     - fastfetch: fastfetch/config.jsonc (template) + fastfetch/kori_color.ans
#     - starship:  starship/starship.toml (prompt preset, Nerd Font symbols)
#     - bashrc:    a marked block appended to ~/.bashrc that runs starship and
#                  fastfetch on each new shell
#
# WHY IT IS BUILT THIS WAY
#   - Configs are copied, not symlinked, so the repo can be cloned to a new
#     machine and installed in one step.
#   - The fastfetch template contains __HOME__, which is replaced at install
#     time. JSON cannot expand $HOME, and this keeps the repo free of
#     machine-specific paths.
#   - Every install step backs up the existing file first (timestamped .bak),
#     writes to a temp file, then moves it into place, so a failure never
#     leaves a half-written config.
#   - Every step validates its result and rolls back on failure. fastfetch is
#     checked with `fastfetch -c`, starship with `starship prompt`, and the
#     bashrc block with `bash -n`.
#   - The bashrc edit only touches the text between the markers
#     "# >>> ricing >>>" and "# <<< ricing <<<". Everything else in .bashrc is
#     left alone, and reruns replace the block instead of duplicating it.
#   - Missing tools are never silently installed. The script asks first, and
#     only when run from an interactive terminal on a dnf system.
#
# HOW TO RUN
#   sudo dnf install fastfetch starship     (or let the script offer)
#   ./setup.sh
#   open a new terminal
#
# CURRENT STATE (as of last verification)
#   - Repo is pushed and verified by cloning it fresh.
#   - setup.sh passes a syntax check and was tested in a sandboxed HOME with
#     stubbed fastfetch/starship/dnf. Install, backup, and rerun behavior are
#     confirmed. Rollback on rejected configs was tested for fastfetch only.
#   - NOT yet tested: a real `starship prompt` validation (the sandbox used a
#     stub that always succeeds), and the install on the real machine.
#
# KNOWN GOTCHAS
#   - The user's ~/.bashrc had a hand-written "RICE section" from before this
#     script existed. It must be removed by hand, or fastfetch and starship
#     will run twice per shell. The script does not remove it, because it
#     only manages its own marked block.
#   - The logo path in config.jsonc is filled from $HOME at install time, so
#     it works on any account.
#   - Hardware lines (board, CPU, peripherals) show whatever machine the
#     script runs on. The layout carries over, the values do not.
#   - Fonts and fastfetch/starship themselves are not installed by the script
#     beyond the offer to install fastfetch and starship. The Nerd Font
#     (JetBrainsMono Nerd Font) is a manual install from nerdfonts.com.
#   - Terminal colors are sampled from a 485px source image. The colors look
#     different on IPS and AMOLED screens. This is expected.
#
# HOW TO EXTEND
#   Add a function setup_<module>() that follows the pattern of
#   setup_fastfetch or setup_starship: check the tool, back up, write to a
#   temp file, move into place, validate, roll back on failure. Then call it
#   from main(). Put the module's files in their own folder in the repo.
#
# OPEN ITEMS / NEXT STEPS
#   - Verify the real starship validation on the machine, and confirm the
#     prompt looks right in a new terminal.
#   - Remove the old manual RICE section from ~/.bashrc.
#   - Optional: add a preview image for the starship prompt to the README.
#   - Optional: add the terminal color scheme or Konsole profile as a module.
#   - Optional: Nerd Font icons for fastfetch keys (the config has placeholder
#     labels only, and the icons are left for the owner to choose).
#
# CONTEXT FOR OTHER AI ASSISTANTS
#   The owner prefers concise replies, direct critique, and complete file
#   contents when asked for code. They work on Fedora KDE with Konsole, bash,
#   and the JetBrainsMono Nerd Font. Keep changes minimal, and keep the repo
#   layout: setup.sh at the root, one folder per module. When changing code,
#   reverify by cloning the pushed repo fresh and running the script in a
#   sandboxed HOME, since that matches what the owner will do.
# =============================================================================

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