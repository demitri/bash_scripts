# Installed copy vs repository — drift on Demitri's Mac

Recorded 2026-11-29. `setup.sh` copies `bash_scripts/` (this repo) into
`~/.bash_scripts/`; edits belong HERE, then re-run `setup.sh`.
`~/.bash_scripts/.git` is a stale pre-restructure clone (its tree shows the
old `bash_scripts/` subdir layout as deleted): never edit-and-commit there.

Compared with `diff -rq bash_scripts ~/.bash_scripts -x .git -x .DS_Store`
against branch `dotfiles-restructure` @ 194ed4f.

## Content that should come into the repository (needs a PI yes/no each)

1. **`path.sh` / `environment.sh`: PATH and PKG_CONFIG_PATH from the
   unversioned `/usr/local/<pkg>` symlinks only** (repo: every non-symlink
   dir; installed: `[ -L "$dirpath" ] || continue`). Exists only as commit
   `a926256` (2026-11-22) in the stale clone `~/.bash_scripts/.git`, ahead
   of its origin by 1, and in the installed files. Fixes real bugs (on
   lunchtime the old rule puts postgresql-12.20, -12.22 and -18.6 all on
   PATH). Blocker before porting: on lunchtime `/usr/local/libarchive-3.7.9`
   and `/usr/local/pixz-1.0.7` have no symlink and would drop off PATH —
   create `libarchive` and `pixz` symlinks first. Drop the comment line
   naming `/usr/local/src/_claude_install` (private path; public repo).
2. **`environment.sh`: `export PIP='/usr/local/anaconda/bin/pip install
   --root-user-action=ignore'`** (installed only). Recommend core, guarded
   by `[ -x /usr/local/anaconda/bin/pip ]`.

## Stays machine-local (correct as is)

- `fzf-bindings.bash` — generated per machine (`fzf --bash > ...`), fzf-version
  specific; `completions.sh` sources it if present.
- `autocomplete/available/autocomplete_paperboy.sh`,
  `autocomplete_tesseretica.sh`, `autocomplete/cache/` — project CLIs;
  README designates `available/` for machine-only scripts.
- `autocomplete/enabled/` link set (fd, paperboy, scp_remote_ignorecase,
  sshproxy, tar-hotfix, tesseretica; no scp.sh) — machine-local state by
  design; `setup.sh` never rewrites it on an existing install.
- `*_local.sh` — untracked by design.

## Junk on the installed side (delete after PI ok)

- `test_autocomplete.sh` — one-off tar debug script, hard-coded `/Users/demitri`.
- `autocomplete/disabled/` — old-layout leftovers (older git/scp versions).
- `autocomplete/enabled/testdir/` — test residue (empty file `Downloads`);
  `setup.sh` warns on it.
- `~/.bash_scripts/.git` — after `a926256` is ported (item 1).

## Already reconciled

- `autocomplete/available/autocomplete_scp_remote_ignorecase.sh` —
  case-insensitive local-file and host completion added 2026-11-26 in the
  installed copy, ported here as 194ed4f; the two files are identical.

## Open design question (not drift)

The repo's default enabled set uses the custom `autocomplete_scp.sh`
(and `tests/test_setup.sh` asserts `_scp_remote_path_completion`), so a
fresh install does not get the framework completer + ignore-case drop-in
this Mac uses. The drop-in needs bash >= 4 and bash-completion >= 2.12
(it disables itself otherwise), so the old default may be deliberate for
servers with older distro packages.
