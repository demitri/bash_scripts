# Dotfiles restructure — open items after the 2026-08-11 review cycle

The `dotfiles-restructure` branch (38 commits) completed a full serial review
cycle on 2026-08-11: silent-skip audit clean, codex dry after 5 rounds,
sonnet dry after 4, opus dry after 8. 68 gated test assertions
(`tests/test_setup.sh`); every gate was verified to fail when its invariant
is violated. What follows are the items deliberately left open.

## Decisions needing a human ruling (none block merge)

1. **Security posture of the shipped defaults (public repo).**
   `aliases.sh` ships `alias claude='claude --allow-dangerously-skip-permissions'`,
   and `sonnet`/`opus`/`fable` inherit the flag via alias re-expansion
   (verified). `claude/settings.json.template` ships `defaultMode: auto`,
   `skipDangerousModePermissionPrompt: true`, `remoteControlAtStartup: true`.
   These are the user's own live settings, deliberately captured — but a
   fresh install from this public repo runs Claude with permission checks
   off. Decide: keep in core, or move to `aliases_local.sh` / trim template.
2. **`model: fable` hardcoded in the template** — pulls against the Model
   Selection section of the CLAUDE.md it ships beside.
3. **`alias gs="git status"` shadows Ghostscript** (LaTeX/ImageMagick
   toolchains). User's own alias; kept; flagged twice by reviewers.

## Unmeasured factual question

- **Does the tar 2.17 hotfix take effect under fzf's `tar` registration?**
  `autocomplete_tar-hotfix.sh` patches a framework helper
  (`_comp_cmd_tar__try_list_archive`) rather than registering a compspec, so
  the fzf-before-drop-ins load order may or may not deliver it. One
  measurement settles it. (The hotfix is enabled machine-locally, not in the
  repo default set.)

## Queued improvements (reviewer suggestions, not defects)

- **CI matrix (macOS + ubuntu)** — highest value: would mechanically enforce
  the bash-3.2 portability claims the code asserts in comments, and would
  have caught the `direxpand` bug. `tests/test_setup.sh` is self-contained
  and runs in seconds.
- `setup.sh --dry-run` (print install/update/warn lines, touch nothing).
- `setup.sh --prune` that LISTS orphaned files (never deletes silently).
- `tests/test_init.sh` asserting final PATH order (golden assertion) — the
  class that caught three comment-vs-reality findings.
- A `completions_local.sh` hook, or README note on why completions route
  through `available/` + symlinks instead.

## Deferred by user decision (2026-08-11)

- **Skills/commands sync** (`~/.claude/skills/`, `~/.claude/commands/`):
  user wants to test the review protocol on this machine before syncing them
  across machines. `claude/` currently syncs CLAUDE.md + statusline +
  settings template only.

## Review-process lessons worth keeping (candidates for the global protocol)

- **Runtime assertions beat static reading for shell init code**: three of
  the four biggest findings (fzf override, scp never running, loader-glob
  contract) were invisible until a real shell was driven (expect/readline,
  `complete -p`). The login-shell `complete -p` tests are a permanent fixture.
- **A reviewer must not mutate the artifact under review**: opus's
  `py_compile` sweep wrote `__pycache__` into the tree and contaminated its
  own round; `ast.parse` is the read-only equivalent.
- **A gate must be shown to fail**: multiple rounds found tests that existed
  but could not catch the regression they were written for. The
  deliberate-regression experiment (reintroduce the bug, watch the suite go
  red) is cheap and should be standard when adding a gate.
