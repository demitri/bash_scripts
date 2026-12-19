# Fix scp tab completion case-sensitivity, then reconcile ~/.bash_scripts drift into this repo and get the dotfiles-restructure branch onto GitHub

Parked: 2026-11-29 04:02 America/New_York

STATUS: Done — the scp completion bug is fixed and tested in a real
interactive shell, ported to this repo as 194ed4f; the installed-copy drift
is recorded and committed (0bcdbd8, `AI/installed-copy-drift.md`); a safety
bundle of the branch exists. NOT done — nothing pushed (the PI's decision,
below); none of the drift items ported or deleted; no review round run on
194ed4f.

## Last session output (verbatim)

> I found nothing sensitive, so there's nothing stopping a push except a decision about defaults that you left open in August. I also sorted the files that differ between the installed copy and master.
>
> ## Pushing the branch
>
> **Nothing sensitive.** I scanned all 45 unpushed commits for tokens, keys, passwords, IPs, private paths, email addresses and attribution trailers. They're clean, and every commit is authored as your `github2@` address. The branch was already scrubbed in an August 15 review cycle, which rewrote history to remove private content, and your push decision was left open at the end of it.
>
> **The one real reason to pause** is in `AI/dotfiles-restructure-followups.md`, item 1. These defaults would ship publicly:
> - `alias claude='claude --allow-dangerously-skip-permissions'`, which `sonnet`, `opus` and `fable` inherit.
> - `claude/settings.json.template` with `defaultMode: auto`, `skipDangerousModePermissionPrompt` and `remoteControlAtStartup`.
>
> None of that is secret, but anyone who clones the repo and runs `setup.sh` gets Claude with permission checks off. Pushing the branch only makes it visible; merging to master makes it the install default. You can push as is, or move those settings into `aliases_local.sh` and trim the template first.
>
> **A related decision:** master's default enabled set still uses the old custom `autocomplete_scp.sh`, and `tests/test_setup.sh` asserts that. A fresh install therefore doesn't get the case-insensitive fix, which only applies on top of the framework's completer. This Mac uses the framework plus the new drop-in. The drop-in needs bash 4 or later and bash-completion 2.12, and turns itself off without them, so the old default may be deliberate for servers running older distros.
>
> ## Files that differ from master
>
> | Item | Recommendation |
> |---|---|
> | **`path.sh` / `environment.sh`: only symlinked `/usr/local/<pkg>` dirs go on PATH** | Port it, with one fix first. Another session committed this on Nov 22 into the stale clone, unpushed. It fixes real bugs (lunchtime currently gets all three PostgreSQL versions on PATH), but on lunchtime `libarchive-3.7.9` and `pixz-1.0.7` have no symlink and would drop off PATH. Add symlinks for them before porting. I'd also drop the comment that names `/usr/local/src/_claude_install`. |
> | `environment.sh`: `export PIP='/usr/local/anaconda/bin/pip install --root-user-action=ignore'` | Core, wrapped in a check that `/usr/local/anaconda` exists. That's the documented interpreter on every machine. |
> | `fzf-bindings.bash` | Stays local. It's generated per machine by `fzf --bash` and depends on the installed fzf version. |
> | `autocomplete_paperboy.sh`, `autocomplete_tesseretica.sh`, `cache/` | Stay local. The README designates `available/` for machine-only scripts, and these belong to those projects. Paperboy has its own `completions` subcommand. |
> | Extra `enabled/` links | Stay local. `setup.sh` treats `enabled/` as machine-local state by design. |
> | `test_autocomplete.sh` | Delete. It's a one-off tar debugging script with a hard-coded `/Users/demitri` path, and `tests/` holds the real tests. |
> | `autocomplete/disabled/`, `enabled/testdir/` | Delete. They're leftovers from the old layout and from testing (`testdir` holds an empty file called `Downloads`). |
> | `~/.bash_scripts/.git` | Remove it, after its one stray commit is ported. It's a stale clone, and it's what led both sessions to commit in the wrong place. |
>
> I updated two auto-memory notes:
> - The bash-setup note now says the master copy lives in `$GH`, not `~/.bash_scripts`. It used to describe `~/.bash_scripts` as a git repo, which is how I ended up editing there.
> - The `/usr/local` convention note now records that PATH takes only the symlinked dirs.
>
> Tell me which of these to do:
> 1. Push the branch as is.
> 2. Port the symlink-only PATH change, after you've added the lunchtime symlinks.
> 3. Port the `PIP` line.
> 4. Delete the leftovers and the stale `.git`.

## Resume context

- **Boot documents:** `AI/installed-copy-drift.md` (the drift list, the canonical
  copy), `AI/dotfiles-restructure-followups.md` item 1 (the public-defaults
  security-posture question). Nothing else needed.
- **Binding rules:** push decision is the PI's. The repo `demitri/bash_scripts`
  is **PUBLIC**; a push publishes. Edits go in this repo, never in
  `~/.bash_scripts` (installed copy, filled by `setup.sh`). Run tests on lunchtime/r740 when
  either is on; Mac one worker only.
- **Environment facts:**
  - [re-verify] Branch `dotfiles-restructure` @ 0bcdbd8, 46 commits over
    `origin/master`, never pushed; origin has only `master`.
  - [stable] Safety bundle: `$GH/bash_scripts-dotfiles-restructure-2026-11-29.bundle`
    (made at 0bcdbd8, verified complete). No other copy exists: no other
    local clone has the branch; lunchtime, trillian2, salmon have none;
    r740 was unreachable (not checked).
  - [re-verify] Stale clone `~/.bash_scripts/.git` holds unpushed commit
    `a926256` (symlink-only PATH rule) — its only copy besides the installed
    working files. Not bundled.
  - [stable] The scp fix wraps `_comp_xfunc_scp_compgen_local_files`
    (nocaseglob) and `_comp_compgen_known_hosts__impl` (lowercase prefix
    filter), gated on readline `completion-ignore-case`. pty-tested:
    `scp Kit`→kittenTag, `scp Kub`→kubernetes host, remote paths intact,
    double-source safe, gate-off unchanged.
- **Done — do not redo:** sensitive-content scan of all branch commits
  (clean; author github2@; no attribution trailers); /usr/local symlink
  survey of the Mac and lunchtime.
- **Pending PI decisions (verbatim from the last output, numbered 1–4):**
  1. Push the branch as is.
  2. Port the symlink-only PATH change, after you've added the lunchtime symlinks.
  3. Port the `PIP` line.
  4. Delete the leftovers and the stale `.git`.
  Plus: optional codex review of 194ed4f (offered, not accepted).

### The push question, answerable alone

**Push branch `dotfiles-restructure` (46 commits: setup.sh installer + tests,
autocomplete reorganisation, scp completion fix, shipped Claude Code config)
to the PUBLIC GitHub repo `demitri/bash_scripts` — yes or no?**

- **Yes:** the commits become publicly visible on a branch (not master; the
  install default is unchanged until a merge). The off-Mac backup problem is
  solved. Visible content includes `alias claude='claude
  --allow-dangerously-skip-permissions'` and a settings template with
  `defaultMode: auto` — not secrets, but a stranger who merges and installs
  gets Claude with permission checks off. Optional first step: move those
  into `aliases_local.sh` / trim the template.
- **No:** nothing is published; the only off-disk copy remains the bundle
  file beside the repo (same disk). If the Mac's disk is lost, so are the
  commits. A private alternative (e.g. salmon's private git server) would
  need a new remote, which is also the PI's call.

## Working tree state at park

- `$GH/bash_scripts` (`dotfiles-restructure` @ 0bcdbd8): `?? ansible-server-setup/`
  (pre-existing, not this session's), plus this park's files.
- `~/.bash_scripts` (stale clone): 49 lines of `git status --short` — the
  old-layout deletions plus untracked new layout; pre-existing, expected,
  do not commit there. Session edit: `autocomplete/available/autocomplete_scp_remote_ignorecase.sh`
  (identical to repo copy).
- Memory dir `~/.claude/projects/-Users-demitri-tmp/memory/`: updated
  `user_bash_setup.md`, `reference_usr_local_convention.md`, `MEMORY.md`.

## First actions on resume

1. `git -C $GH/bash_scripts log --oneline -1` and `git rev-list --count origin/master..dotfiles-restructure` — confirm 0bcdbd8 / 46 (or later).
2. Check `git -C ~/.bash_scripts log origin/master..HEAD` still shows `a926256`.
3. Ask the PI the push question above and decisions 2–4; act on each answer.
   For 2: confirm `libarchive`/`pixz` symlinks exist on lunchtime before porting.
4. After any push succeeds, the bundle may be deleted (ask first).
5. Cleanup rule: when this work completes, remove ONLY the registry entry
   whose Details link is `2026-11-29-scp-completion-push-decision.md`, then
   delete this file. If superseded or abandoned, update STATUS and the
   registry entry instead, or ask the PI before deleting.
