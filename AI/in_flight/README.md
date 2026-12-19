# In-flight sessions — resume registry

Each entry below is ONE interrupted session: a short summary plus a pointer
to its detail file. Entries are newest-first. **New agents: read ONLY the
detail file for the session you are resuming — do not read the other detail
files.** When a session is resumed and closed out, delete its entry and its
detail file.

---

## scp completion + push decision — 2026-11-29

scp ignore-case completion fixed (194ed4f); installed-copy drift recorded in `AI/installed-copy-drift.md`; branch bundled to `$GH/bash_scripts-dotfiles-restructure-2026-11-29.bundle`.
**Pending:** PI yes/no on pushing `dotfiles-restructure` (46 commits) to the PUBLIC repo, then which drift items to port/delete.

→ Details: [`2026-11-29-scp-completion-push-decision.md`](2026-11-29-scp-completion-push-decision.md)

## Claude config sync — 2026-06-30

Stand up `bash_scripts/claude/` so `~/.claude` (CLAUDE.md + policy files, skills, settings) syncs across machines. **Detail file is missing** (only this summary survives); its locked decisions were: symlink install, `@import`-modular CLAUDE.md with `policies/*.md`, gitignored local-override layer, cross-machine CLAUDE.md consolidation deferred to the user's hands.

**Partially superseded 2026-08-11** by the completed dotfiles-restructure session, which shipped a different (reviewed, tested) design: `claude/` holds monolithic `CLAUDE.md` + `statusline-command.sh` + `settings.json.template`, installed by **copy** via `setup.sh` with a `.CLAUDE.md.last` local-edit guard (never overwrites memories; warns once per repo change). The user chose CLAUDE.md-only sync for now — skills/commands stay per-machine until the review protocol is tested locally.

**Still pending from this session:** skills/commands sync (deferred by user decision), whether to revisit symlink-vs-copy and modular-vs-monolithic CLAUDE.md, and the cross-machine CLAUDE.md consolidation (user's hands-on job). See `AI/dotfiles-restructure-followups.md` for the full open list.

→ Details: (file lost; this entry is the only record)
