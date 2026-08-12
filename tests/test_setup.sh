#!/bin/bash
#
# Tests for setup.sh. Runs the installer from a copy of the repo against a
# throwaway $HOME, so nothing outside the temp directory is ever touched.
#
# Usage: tests/test_setup.sh

set -u

TESTROOT="$(mktemp -d)" || { echo "mktemp failed" >&2; exit 1; }
trap 'rm -rf "$TESTROOT"' EXIT

REAL_REPO="$(cd "$(dirname "$0")/.." && pwd)"
REPO="$TESTROOT/repo"
FAKEHOME="$TESTROOT/home"

mkdir -p "$REPO" "$FAKEHOME"
cp -R "$REAL_REPO/bash_scripts" "$REAL_REPO/claude" "$REAL_REPO/setup.sh" "$REPO/" || { echo "repo copy failed" >&2; exit 1; }

# A python bytecode cache appears whenever tooling compiles the .py helper;
# plant one so the fresh install below proves setup.sh tolerates it (skips it,
# installs nothing from it) rather than dying on unexpected content.
mkdir -p "$REPO/bash_scripts/__pycache__"
: > "$REPO/bash_scripts/__pycache__/pypi_autocomplete.cpython-313.pyc"

pass=0
fail=0

ok()   { pass=$((pass + 1)); }
bad()  { echo "FAIL: $*" >&2; fail=$((fail + 1)); }
check() { # check <description> <command...>
    desc="$1"; shift
    if "$@" >/dev/null 2>&1; then ok; else bad "$desc"; fi
}

run_setup() { HOME="$FAKEHOME" "$REPO/setup.sh"; }

# ---------------------------------------------------------------- fresh install
out="$(run_setup 2>&1)"; rc=$?
[ $rc -eq 0 ] && ok || bad "fresh install: exit $rc; output: $out"
check "stub created"            test -f "$FAKEHOME/.bash_scripts/environment_local.sh"
check "core file installed"     test -f "$FAKEHOME/.bash_scripts/path.sh"
check "symlink created"         test -L "$FAKEHOME/.bash_scripts/autocomplete/enabled/autocomplete.sh"
check "hook added"              grep -q '^source \$HOME/.bash_scripts/_init.sh' "$FAKEHOME/.bash_profile"
check "settings.json created"   test -f "$FAKEHOME/.claude/settings.json"
check "template copy recorded"  test -f "$FAKEHOME/.claude/.settings.json.template.last"
if grep -q "__HOME__" "$FAKEHOME/.claude/settings.json"; then bad "settings.json still contains __HOME__"; else ok; fi
check "build artifact not installed" test ! -e "$FAKEHOME/.bash_scripts/__pycache__"
check "python helper still installed alongside its cache" test -f "$FAKEHOME/.bash_scripts/pypi_autocomplete.py"

# the complementary invariant: UNKNOWN content must still abort loudly —
# this refusal to guess is what forces every future artifact to be an
# audited skip rather than a silent one
mkdir -p "$REPO/bash_scripts/surprise_dir"
out="$(run_setup 2>&1)"; rc=$?
[ $rc -ne 0 ] && ok || bad "unknown content in bash_scripts/ should abort, got exit 0"
case "$out" in *"unexpected non-file"*) ok ;; *) bad "no loud error for unknown content: $out" ;; esac
rmdir "$REPO/bash_scripts/surprise_dir"

# ------------------------------------------------------------- idempotent rerun
out="$(run_setup 2>&1)"; rc=$?
[ $rc -eq 0 ] && ok || bad "rerun: exit $rc; output: $out"
case "$out" in *"up to date"*) ok ;; *) bad "rerun not a no-op: $out" ;; esac

# ------------------------------------------- local stub content never clobbered
echo "export MY_SECRET=x" >> "$FAKEHOME/.bash_scripts/environment_local.sh"
run_setup >/dev/null 2>&1
check "local stub edits survive" grep -q "MY_SECRET" "$FAKEHOME/.bash_scripts/environment_local.sh"

# ---------------------------------------------------- stale core file updated
echo "# stale" >> "$FAKEHOME/.bash_scripts/aliases.sh"
out="$(run_setup 2>&1)"; rc=$?
[ $rc -eq 0 ] && ok || bad "update run: exit $rc"
case "$out" in *"updated:"*) ok ;; *) bad "stale core file not updated: $out" ;; esac
if grep -q "# stale" "$FAKEHOME/.bash_scripts/aliases.sh"; then bad "stale content still present"; else ok; fi
check "backup of replaced file exists" sh -c "ls \"$FAKEHOME\"/.bash_scripts_backups/*/.bash_scripts/aliases.sh"

# ----------------------------------------------------- old-layout migration
E="$FAKEHOME/.bash_scripts/autocomplete/enabled"
A="$FAKEHOME/.bash_scripts/autocomplete/available"
rm "$E/autocomplete_scp.sh" && cp "$A/autocomplete_scp.sh" "$E/autocomplete_scp.sh"       # pristine copy
rm "$E/autocomplete_wp.sh" && cp "$A/autocomplete_wp.sh" "$E/autocomplete_wp.sh"
echo "# local edit" >> "$E/autocomplete_wp.sh"                                             # locally edited
echo "complete -W 'a b' mytool" > "$E/autocomplete_mytool.sh"                              # machine-only
mkdir "$E/somedir"                                                                         # nonsense entry
out="$(run_setup 2>&1)"; rc=$?
[ $rc -eq 2 ] && ok || bad "migration run should exit 2 (warnings), got $rc"
check "pristine file became symlink"  test -L "$E/autocomplete_scp.sh"
check "edited file left in place"     test -f "$E/autocomplete_wp.sh"
if test -L "$E/autocomplete_wp.sh"; then bad "edited file wrongly converted to symlink"; else ok; fi
case "$out" in *"differs from available"*) ok ;; *) bad "no warning for edited file" ;; esac
case "$out" in *"no counterpart"*) ok ;; *) bad "no warning for machine-only file" ;; esac
case "$out" in *"neither a regular file nor a symlink"*) ok ;; *) bad "no warning for directory entry" ;; esac
rmdir "$E/somedir"
# resolve the deliberately-unresolved states so later scenarios run warning-free
# (these warnings repeat every run by design — they are actionable TODOs)
rm "$E/autocomplete_mytool.sh" "$E/autocomplete_wp.sh"
ln -s ../available/autocomplete_wp.sh "$E/autocomplete_wp.sh"
out="$(run_setup 2>&1)"; rc=$?
[ $rc -eq 0 ] && ok || bad "run after resolving migration leftovers should be clean, got $rc: $out"

# ------------------------------------------------- commented-out hook re-added
sed -e 's|^source \$HOME/.bash_scripts/_init.sh|#source $HOME/.bash_scripts/_init.sh|' "$FAKEHOME/.bash_profile" > "$FAKEHOME/.bash_profile.tmp"
mv "$FAKEHOME/.bash_profile.tmp" "$FAKEHOME/.bash_profile"
run_setup >/dev/null 2>&1
check "hook re-added when commented out" grep -q '^source \$HOME/.bash_scripts/_init.sh' "$FAKEHOME/.bash_profile"

# --------------------------------- settings.json divergence warns only on change
check "fresh settings.json is one valid JSON object" sh -c "jq -e -s 'length == 1 and (.[0] | type) == \"object\"' < \"$FAKEHOME/.claude/settings.json\""
jq '. + {_localized: true}' "$FAKEHOME/.claude/settings.json" > "$FAKEHOME/.claude/settings.json.tmp" || { echo "jq mutation failed" >&2; exit 1; }
mv "$FAKEHOME/.claude/settings.json.tmp" "$FAKEHOME/.claude/settings.json"
out="$(run_setup 2>&1)"; rc=$?
[ $rc -eq 0 ] && ok || bad "diverged settings with unchanged template should be silent, got exit $rc: $out"
# now change the template — validly, since setup.sh rejects a template that
# does not render to a single JSON object — and restore it afterwards
cp "$REPO/claude/settings.json.template" "$TESTROOT/template.orig"
jq '. + {_template_test: 1}' "$REPO/claude/settings.json.template" > "$REPO/claude/settings.json.template.tmp" || { echo "jq template mutation failed" >&2; exit 1; }
mv "$REPO/claude/settings.json.template.tmp" "$REPO/claude/settings.json.template"
out="$(run_setup 2>&1)"; rc=$?
[ $rc -eq 2 ] && ok || bad "changed template should warn (exit 2), got $rc: $out"
case "$out" in *"template changed"*) ok ;; *) bad "no template-change warning: $out" ;; esac
out="$(run_setup 2>&1)"; rc=$?
[ $rc -eq 0 ] && ok || bad "template-change warning repeated on next run: $out"
cp "$TESTROOT/template.orig" "$REPO/claude/settings.json.template"
run_setup >/dev/null 2>&1   # re-sync template_last to the restored template

# a template that renders to invalid JSON must be rejected loudly
printf 'not json' > "$REPO/claude/settings.json.template"
out="$(run_setup 2>&1)"; rc=$?
[ $rc -ne 0 ] && ok || bad "invalid template should make setup.sh die, got exit 0"
case "$out" in *"not a single valid JSON object"*) ok ;; *) bad "no invalid-template error: $out" ;; esac
cp "$TESTROOT/template.orig" "$REPO/claude/settings.json.template"
run_setup >/dev/null 2>&1

# ------------------------------------------ _init.sh: empty enabled/, broken link
# Completions load only in interactive shells (completions.sh guard), so the
# glob behavior is exercised with bash -i.
rm "$E"/autocomplete*
err="$(HOME="$FAKEHOME" bash -c "source \"$FAKEHOME/.bash_scripts/_init.sh\"" 2>&1 >/dev/null)"
case "$err" in *"No such file"*) bad "_init.sh (non-interactive) errors: $err" ;; *) ok ;; esac
err="$(HOME="$FAKEHOME" bash -ic "source \"$FAKEHOME/.bash_scripts/_init.sh\"" 2>&1 >/dev/null)"
case "$err" in *"No such file"*) bad "_init.sh (interactive) errors on empty enabled/: $err" ;; *) ok ;; esac
ln -s ../available/does_not_exist.sh "$E/autocomplete_broken.sh"
err="$(HOME="$FAKEHOME" bash -ic "source \"$FAKEHOME/.bash_scripts/_init.sh\"" 2>&1 >/dev/null)"
case "$err" in *"No such file"*|*"does_not_exist"*) ok ;; *) bad "broken symlink not surfaced: $err" ;; esac
rm "$E/autocomplete_broken.sh"
# restore the default enabled set removed above — later scenarios rely on it
for link in "$REPO"/bash_scripts/autocomplete/enabled/*; do
    ln -sf "$(readlink "$link")" "$E/$(basename "$link")"
done

# ------------------------------------------------------------------- statusline
SL="$REPO/claude/statusline-command.sh"
json='{"session_id":"abcd1234","cwd":"'"$FAKEHOME"'/somewhere","model":{"display_name":"TestModel"},"context_window":{"used_percentage":42}}'
out="$(printf '%s' "$json" | HOME="$FAKEHOME" bash "$SL" 2>&1)"
case "$out" in *TestModel*) ok ;; *) bad "statusline missing model: $out" ;; esac
case "$out" in *"42%"*) ok ;; *) bad "statusline missing context pct: $out" ;; esac
check "statusline cache is a single JSON object" sh -c "jq -e -s 'length == 1 and (.[0] | type) == \"object\"' < \"$FAKEHOME/.claude/statusline-last.json\""

# jq-less rendering: build a PATH with everything except jq so the test runs
# regardless of where jq is installed
NOJQ="$TESTROOT/nojq_bin"
mkdir -p "$NOJQ"
for d in /bin /usr/bin; do
    for c in "$d"/*; do
        n="$(basename "$c")"
        [ "$n" = "jq" ] && continue
        [ -e "$NOJQ/$n" ] || ln -s "$c" "$NOJQ/$n"
    done
done
out="$(printf '%s' "$json" | HOME="$FAKEHOME" PATH="$NOJQ" bash "$SL" 2>&1)"
case "$out" in *"jq not installed"*) ok ;; *) bad "statusline jq-less fallback missing: $out" ;; esac

# degenerate payloads must not clobber the last good cache
cp "$FAKEHOME/.claude/statusline-last.json" "$TESTROOT/cache_before.json"
printf 'this is not json' | HOME="$FAKEHOME" bash "$SL" >/dev/null 2>&1
check "malformed input keeps previous cache" cmp -s "$TESTROOT/cache_before.json" "$FAKEHOME/.claude/statusline-last.json"
printf '' | HOME="$FAKEHOME" bash "$SL" >/dev/null 2>&1
check "empty input keeps previous cache" cmp -s "$TESTROOT/cache_before.json" "$FAKEHOME/.claude/statusline-last.json"
printf '"just a string"' | HOME="$FAKEHOME" bash "$SL" >/dev/null 2>&1
check "scalar input keeps previous cache" cmp -s "$TESTROOT/cache_before.json" "$FAKEHOME/.claude/statusline-last.json"
printf '{"a":1} {"b":2}' | HOME="$FAKEHOME" bash "$SL" >/dev/null 2>&1
check "multi-document input keeps previous cache" cmp -s "$TESTROOT/cache_before.json" "$FAKEHOME/.claude/statusline-last.json"

# sourcing the whole init chain must survive a set -e caller
out="$(HOME="$FAKEHOME" bash -ic 'set -e; source "$HOME/.bash_scripts/_init.sh"; echo AFTER_SOURCE' 2>/dev/null)"
case "$out" in *AFTER_SOURCE*) ok ;; *) bad "set -e caller aborted while sourcing _init.sh" ;; esac

# ------------------------------ runtime completion registration (login shell)
# assert the final complete -p state, not just that files sourced without error
out="$(HOME="$FAKEHOME" bash -lic 'complete -p scp' 2>/dev/null)"
case "$out" in *_scp_remote_path_completion*) ok ;; *) bad "scp completion not registered in login shell: $out" ;; esac
case "$out" in *"-o default"*) ok ;; *) bad "scp completion lacks -o default fallback: $out" ;; esac

# the load-order invariant needs a discriminating gate: plant a machine-local
# fzf-bindings.bash that re-registers scp — the drop-ins must still win
# (loading fzf last would leave the stub registered and this assertion fails)
printf '_stub_fzf() { COMPREPLY=(stub); }\ncomplete -F _stub_fzf scp ssh rsync tar\n' > "$FAKEHOME/.bash_scripts/fzf-bindings.bash"
out="$(HOME="$FAKEHOME" bash -lic 'complete -p scp' 2>/dev/null)"
case "$out" in *_scp_remote_path_completion*) ok ;; *) bad "drop-ins do not override fzf-bindings registrations: $out" ;; esac
rm "$FAKEHOME/.bash_scripts/fzf-bindings.bash"

# ------------------------------------------- enabled/ loader-contract warning
touch "$E/notes.txt"
out="$(run_setup 2>&1)"
case "$out" in *"will never load"*) ok ;; *) bad "no loader-contract warning for enabled/notes.txt: $out" ;; esac
rm "$E/notes.txt"

# ------------------------------------------ CLAUDE.md local-edit protection
echo "# local memory" >> "$FAKEHOME/.claude/CLAUDE.md"
out="$(run_setup 2>&1)"; rc=$?
[ $rc -eq 0 ] && ok || bad "edited CLAUDE.md with unchanged repo copy should be silent, got $rc: $out"
check "local CLAUDE.md edits survive" grep -q "local memory" "$FAKEHOME/.claude/CLAUDE.md"
# repo copy changes: warn once, do not overwrite, then stay quiet
printf '\n# repo update\n' >> "$REPO/claude/CLAUDE.md"
out="$(run_setup 2>&1)"; rc=$?
[ $rc -eq 2 ] && ok || bad "edited CLAUDE.md + changed repo copy should warn (exit 2), got $rc: $out"
case "$out" in *"CLAUDE.md has local edits"*) ok ;; *) bad "no CLAUDE.md local-edit warning: $out" ;; esac
check "CLAUDE.md still not overwritten" grep -q "local memory" "$FAKEHOME/.claude/CLAUDE.md"
out="$(run_setup 2>&1)"; rc=$?
[ $rc -eq 0 ] && ok || bad "CLAUDE.md warning repeated on next run: $out"
# user merges (installed copy matches repo again): syncing resumes silently
cp "$REPO/claude/CLAUDE.md" "$FAKEHOME/.claude/CLAUDE.md"
out="$(run_setup 2>&1)"; rc=$?
[ $rc -eq 0 ] && ok || bad "merged CLAUDE.md should sync silently, got $rc: $out"

# ---------------------------------------------- symlink-protection branches
# these are the data-protection paths: a regression here silently rewrites a
# file the user manages elsewhere (e.g. a dotfiles checkout)
printf '# sentinel aliases\n' > "$TESTROOT/sentinel_aliases.sh"
mv "$FAKEHOME/.bash_scripts/aliases.sh" "$TESTROOT/aliases.real"
ln -s "$TESTROOT/sentinel_aliases.sh" "$FAKEHOME/.bash_scripts/aliases.sh"
out="$(run_setup 2>&1)"; rc=$?
[ $rc -eq 2 ] && ok || bad "symlinked core file should warn (exit 2), got $rc: $out"
case "$out" in *"aliases.sh is a symlink"*) ok ;; *) bad "no symlink warning for aliases.sh: $out" ;; esac
check "symlink target not written through" grep -q "sentinel aliases" "$TESTROOT/sentinel_aliases.sh"
rm "$FAKEHOME/.bash_scripts/aliases.sh"
mv "$TESTROOT/aliases.real" "$FAKEHOME/.bash_scripts/aliases.sh"

printf '# sentinel claude\n' > "$TESTROOT/sentinel_claude.md"
mv "$FAKEHOME/.claude/CLAUDE.md" "$TESTROOT/claude.real"
rm -f "$FAKEHOME/.claude/.CLAUDE.md.last"
ln -s "$TESTROOT/sentinel_claude.md" "$FAKEHOME/.claude/CLAUDE.md"
out="$(run_setup 2>&1)"; rc=$?
[ $rc -eq 2 ] && ok || bad "symlinked CLAUDE.md should warn (exit 2), got $rc: $out"
case "$out" in *"CLAUDE.md is a symlink"*) ok ;; *) bad "no symlink diagnostic for CLAUDE.md: $out" ;; esac
check "CLAUDE.md symlink target not written through" grep -q "sentinel claude" "$TESTROOT/sentinel_claude.md"
if [ -e "$FAKEHOME/.claude/.CLAUDE.md.last" ]; then bad ".CLAUDE.md.last recorded for a symlinked CLAUDE.md (no install happened)"; else ok; fi
rm "$FAKEHOME/.claude/CLAUDE.md"
mv "$TESTROOT/claude.real" "$FAKEHOME/.claude/CLAUDE.md"
run_setup >/dev/null 2>&1   # restore synced state (.CLAUDE.md.last rewritten)

# ---------------------------- template rendering with metacharacters in $HOME
# & is a backreference in sed and in bash >= 5.2 patsub_replacement. The
# shebang bash may be too old to exhibit the bug (macOS /bin/bash is 3.2), so
# run the scenario under the PATH bash too — on machines whose login bash is
# modern (>= 5.2), that invocation actually discriminates.
AMPHOME="$TESTROOT/amp & home"
mkdir -p "$AMPHOME"
HOME="$AMPHOME" "$REPO/setup.sh" >/dev/null 2>&1
if grep -q "__HOME__" "$AMPHOME/.claude/settings.json"; then bad "\$HOME with & left __HOME__ in settings.json"; else ok; fi
check "\$HOME with & rendered into settings.json" grep -qF "$AMPHOME" "$AMPHOME/.claude/settings.json"
AMPHOME2="$TESTROOT/amp2 & home"
mkdir -p "$AMPHOME2"
HOME="$AMPHOME2" "$(command -v bash)" "$REPO/setup.sh" >/dev/null 2>&1
if grep -q "__HOME__" "$AMPHOME2/.claude/settings.json"; then bad "\$HOME with & corrupted under $(command -v bash) ($(bash -c 'echo $BASH_VERSION'))"; else ok; fi

# ---------------------------------------------------------------------- summary
echo ""
echo "$pass passed, $fail failed"
[ $fail -eq 0 ] || exit 1
