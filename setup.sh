#!/bin/bash
#
# setup.sh — install or update this repository's shell environment.
#
# Usage: git clone <repo> && cd bash_scripts && ./setup.sh
#
# Idempotent: safe to re-run after a 'git pull' to pick up updates.
#
# What it does:
#   - Copies core files to ~/.bash_scripts/ (never deletes local extras)
#   - Never overwrites *_local.sh machine-override files (stubs installed once)
#   - Sets up autocomplete/available/ + enabled/ symlinks, migrating the old
#     real-files-in-enabled/ layout when found
#   - Adds a 'source ~/.bash_scripts/_init.sh' line to ~/.bash_profile (macOS)
#     or ~/.bashrc (Linux) if not already present
#   - Installs claude/ files to ~/.claude/ (settings.json only created if absent)
#
# Any file this script would change is first backed up under
# ~/.bash_scripts_backups/<timestamp>/ (mirroring paths relative to $HOME).

set -u

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
SRC="$REPO_DIR/bash_scripts"
DEST="$HOME/.bash_scripts"
CLAUDE_SRC="$REPO_DIR/claude"
CLAUDE_DEST="$HOME/.claude"
BACKUP_ROOT="$HOME/.bash_scripts_backups"
BACKUP_DIR="$BACKUP_ROOT/$(date +%Y-%m-%d_%H%M%S)"

updated=0
installed=0
warnings=0

die() { echo "setup.sh: ERROR: $*" >&2; exit 1; }
warn() { echo "  ! $*" >&2; warnings=$((warnings + 1)); }
note() { echo "  $*"; }

[ -d "$SRC" ] || die "expected $SRC to exist — run this script from a clone of the repository"
[ -d "$SRC/autocomplete/available" ] || die "expected $SRC/autocomplete/available to exist — repository layout not recognized"

# Back up a file (path given absolute, must live under $HOME) before changing it.
backup() {
    local src_file rel
    src_file="$1"
    rel="${src_file#"$HOME"/}"
    [ "$rel" = "$src_file" ] && die "backup: $src_file is not under \$HOME"
    mkdir -p "$BACKUP_DIR/$(dirname "$rel")" || die "cannot create backup directory"
    cp -p "$src_file" "$BACKUP_DIR/$rel" || die "backup of $src_file failed"
}

# Copy $1 (source file) to $2 (destination file) if missing or different,
# backing up a differing destination first.
install_file() {
    local from to
    from="$1"
    to="$2"
    if [ -L "$to" ]; then
        # a symlinked destination (e.g. into a dotfiles checkout) is the
        # user's own management scheme — writing through it would edit the
        # link target behind their back
        warn "$to is a symlink — not touched; manage it manually"
        return 1
    fi
    if [ ! -e "$to" ]; then
        cp -p "$from" "$to" || die "copy of $from to $to failed"
        note "installed: $to"
        installed=$((installed + 1))
    elif ! cmp -s "$from" "$to"; then
        backup "$to"
        cp -p "$from" "$to" || die "copy of $from to $to failed"
        note "updated:   $to  (previous version backed up)"
        updated=$((updated + 1))
    fi
}

echo "Installing shell environment from $REPO_DIR"

# ---------------------------------------------------------------- core files
mkdir -p "$DEST" || die "cannot create $DEST"

for from in "$SRC"/*; do
    name="$(basename "$from")"
    [ "$name" = "autocomplete" ] && continue   # handled below
    # python bytecode cache — appears whenever tooling compiles the .py
    # helper; deliberately never installed
    [ "$name" = "__pycache__" ] && continue
    [ -f "$from" ] || die "unexpected non-file in bash_scripts/: $name"
    case "$name" in
        *_local.sh)
            # Machine-local overrides are generated below, never copied: the
            # repo intentionally does not track them (a tracked file is not
            # protected by .gitignore, so local edits — API keys, paths —
            # could be committed by 'git commit -a').
            ;;
        *)
            install_file "$from" "$DEST/$name"
            ;;
    esac
done

# Generate machine-local override stubs (once — never touched after).
for base in aliases environment functions path prompt; do
    stub="$DEST/${base}_local.sh"
    if [ ! -e "$stub" ]; then
        printf '# %s_local.sh — machine-local overrides, sourced after %s.sh.\n# Not tracked by git: safe for API keys, machine paths, host-only settings.\n' "$base" "$base" > "$stub" || die "creating $stub failed"
        note "installed: $stub (machine-local stub — customize freely)"
        installed=$((installed + 1))
    fi
done

# -------------------------------------------------------------- autocomplete
mkdir -p "$DEST/autocomplete/available" || die "cannot create autocomplete/available"

for from in "$SRC"/autocomplete/available/*; do
    install_file "$from" "$DEST/autocomplete/available/$(basename "$from")"
done

if [ ! -d "$DEST/autocomplete/enabled" ]; then
    # Fresh install: replicate the repository's default enabled set.
    mkdir -p "$DEST/autocomplete/enabled" || die "cannot create autocomplete/enabled"
    for link in "$SRC"/autocomplete/enabled/*; do
        name="$(basename "$link")"
        [ -L "$link" ] || die "repository file autocomplete/enabled/$name is not a symlink"
        ln -s "$(readlink "$link")" "$DEST/autocomplete/enabled/$name" || die "symlink for $name failed"
        note "enabled:   autocomplete/$name"
        installed=$((installed + 1))
    done
else
    # Existing install: the enabled/ set is machine-local state — leave the
    # user's choices alone, but migrate old-layout real files to symlinks and
    # flag anything that needs a human decision.
    for f in "$DEST"/autocomplete/enabled/*; do
        [ -e "$f" ] || [ -L "$f" ] || continue   # empty glob
        name="$(basename "$f")"
        case "$name" in
            *sh) ;;
            *) warn "enabled/$name will never load — the loader only sources names ending in 'sh'" ;;
        esac
        if [ -L "$f" ]; then
            # -e follows the link: false means the target is missing
            [ -e "$f" ] || warn "enabled/$name is a broken symlink ($(readlink "$f")) — fix or remove it"
        elif [ -f "$f" ]; then
            avail="$DEST/autocomplete/available/$name"
            if [ -e "$avail" ] && cmp -s "$f" "$avail"; then
                backup "$f"
                rm "$f" || die "removing old-layout file enabled/$name failed"
                ln -s "../available/$name" "$DEST/autocomplete/enabled/$name" || die "symlink for $name failed"
                note "migrated:  enabled/$name -> symlink into available/"
                updated=$((updated + 1))
            elif [ -e "$avail" ]; then
                warn "enabled/$name differs from available/$name — local edits? Left in place; reconcile by hand."
            else
                warn "enabled/$name has no counterpart in available/ — machine-local script? Consider moving it to available/ and symlinking."
            fi
        else
            warn "enabled/$name is neither a regular file nor a symlink — not touched, but it does not belong here"
        fi
    done
fi

# ----------------------------------------------------------------- shell hook
case "$(uname -s)" in
    Darwin) startup_file="$HOME/.bash_profile" ;;
    Linux)  startup_file="$HOME/.bashrc" ;;
    *)      die "unsupported OS: $(uname -s)" ;;
esac

hook='source $HOME/.bash_scripts/_init.sh'
# The [^#]* anchor keeps commented-out hook lines from counting as installed.
if [ -f "$startup_file" ] && grep -q '^[^#]*\.bash_scripts/_init\.sh' "$startup_file"; then
    :   # already hooked in
else
    # bash reads only the FIRST of .bash_profile/.bash_login/.profile —
    # creating .bash_profile would silently disable an existing one of the others
    if [ ! -e "$startup_file" ] && [ "$startup_file" = "$HOME/.bash_profile" ]; then
        for older in "$HOME/.bash_login" "$HOME/.profile"; do
            [ -f "$older" ] && warn "creating $startup_file stops bash from reading existing $older — merge its contents if needed"
        done
    fi
    [ -e "$startup_file" ] && backup "$startup_file"
    { echo ''; echo "$hook"; } >> "$startup_file" || die "cannot append to $startup_file"
    note "hooked:    $hook  (in $startup_file)"
    installed=$((installed + 1))
fi

# -------------------------------------------------------------------- claude/
if [ -d "$CLAUDE_SRC" ]; then
    mkdir -p "$CLAUDE_DEST" || die "cannot create $CLAUDE_DEST"

    # CLAUDE.md syncs from the repo, but Claude Code's memory shortcut appends
    # to the installed copy, so blind overwriting could revert memories.
    # .CLAUDE.md.last records the repo version last synced (or acknowledged):
    # an unmodified installed copy (matching the repo version or .last) syncs
    # freely; a locally-edited copy is never overwritten and warns ONCE per
    # new repo version — the acknowledgment is recorded so the warning does
    # not repeat and the exit code stays meaningful for automation.
    claude_md_last="$CLAUDE_DEST/.CLAUDE.md.last"
    if [ -L "$CLAUDE_DEST/CLAUDE.md" ]; then
        # accurate diagnostic: this is the user's own management scheme,
        # not local edits — and no acknowledgment is recorded for it
        warn "$CLAUDE_DEST/CLAUDE.md is a symlink — not touched; manage it manually"
    elif [ ! -e "$CLAUDE_DEST/CLAUDE.md" ] \
        || cmp -s "$CLAUDE_DEST/CLAUDE.md" "$CLAUDE_SRC/CLAUDE.md" \
        || { [ -e "$claude_md_last" ] && cmp -s "$CLAUDE_DEST/CLAUDE.md" "$claude_md_last"; }; then
        if install_file "$CLAUDE_SRC/CLAUDE.md" "$CLAUDE_DEST/CLAUDE.md"; then
            cp -p "$CLAUDE_SRC/CLAUDE.md" "$claude_md_last" || die "writing $claude_md_last failed"
        fi
    elif [ ! -e "$claude_md_last" ] || ! cmp -s "$CLAUDE_SRC/CLAUDE.md" "$claude_md_last"; then
        warn "CLAUDE.md has local edits (memories?) — not overwritten; merge them into the repo copy to resume syncing (warns again only when the repo copy changes)"
        cp -p "$CLAUDE_SRC/CLAUDE.md" "$claude_md_last" || die "writing $claude_md_last failed"
    fi
    install_file "$CLAUDE_SRC/statusline-command.sh" "$CLAUDE_DEST/statusline-command.sh"

    # The statusline script requires jq to render.
    command -v jq >/dev/null 2>&1 || warn "jq is not installed — the Claude statusline needs it to render"

    # settings.json accumulates machine-local state (permissions, etc.) once
    # Claude Code is in use, so it is only ever created, never overwritten.
    # A copy of the last-installed template lets us warn only when the
    # *template* changed since the previous run — an already-acknowledged
    # local divergence stays silent.
    template_last="$CLAUDE_DEST/.settings.json.template.last"
    # bash substitution, not sed: sed would misparse &, \ or | in $HOME.
    # bash >= 5.2 gives ${var//} replacement the same & backreference behavior
    # (patsub_replacement, on by default) — disable it where it exists. Quoting
    # the replacement instead is NOT portable: bash 3.2 inserts literal quotes.
    shopt -u patsub_replacement 2>/dev/null || :
    template_content="$(cat "$CLAUDE_SRC/settings.json.template")" || die "reading settings.json.template failed"
    rendered="${template_content//__HOME__/$HOME}"
    # -s + length check: plain 'jq -e .' would accept a multi-document stream
    if command -v jq >/dev/null 2>&1 && ! printf '%s\n' "$rendered" | jq -e -s 'length == 1 and (.[0] | type) == "object"' >/dev/null 2>&1; then
        die "rendered settings.json is not a single valid JSON object — check settings.json.template"
    fi
    if [ ! -e "$CLAUDE_DEST/settings.json" ]; then
        printf '%s\n' "$rendered" > "$CLAUDE_DEST/settings.json" || die "writing settings.json failed"
        note "installed: $CLAUDE_DEST/settings.json"
        installed=$((installed + 1))
    elif [ ! -e "$template_last" ] || ! printf '%s\n' "$rendered" | cmp -s - "$template_last"; then
        if ! printf '%s\n' "$rendered" | cmp -s - "$CLAUDE_DEST/settings.json"; then
            warn "settings.json template changed but settings.json holds machine-local state — not overwritten; merge by hand (this warning will not repeat)"
        fi
    fi
    printf '%s\n' "$rendered" > "$template_last" || die "writing $template_last failed"
else
    die "expected $CLAUDE_SRC to exist — repository layout not recognized"
fi

# -------------------------------------------------------------------- summary
echo ""
if [ $((installed + updated)) -eq 0 ]; then
    echo "Everything already up to date."
else
    echo "Done: $installed installed, $updated updated."
    [ -d "$BACKUP_DIR" ] && echo "Previous versions of changed files: $BACKUP_DIR"
    echo "Open a new shell (or 'source $startup_file') to pick up changes."
fi
if [ $warnings -gt 0 ]; then
    echo "$warnings warning(s) above need attention."
    exit 2
fi
