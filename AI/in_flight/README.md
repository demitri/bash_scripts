# In-flight sessions — resume registry

Each entry below is ONE interrupted session: a short summary plus a pointer
to its detail file. Entries are newest-first. **New agents: read ONLY the
detail file for the session you are resuming — do not read the other detail
files.** When a session is resumed and closed out, delete its entry and its
detail file.

---

## Claude config sync — 2026-06-30

Stand up `bash_scripts/claude/` so `~/.claude` (CLAUDE.md + policy files, skills, settings) syncs across machines. **Detail file is missing** (only this summary survives); its locked decisions were: symlink install, `@import`-modular CLAUDE.md with `policies/*.md`, gitignored local-override layer, cross-machine CLAUDE.md consolidation deferred to the user's hands.

**Partially superseded 2026-08-11** by the completed dotfiles-restructure session, which shipped a different (reviewed, tested) design: `claude/` holds monolithic `CLAUDE.md` + `statusline-command.sh` + `settings.json.template`, installed by **copy** via `setup.sh` with a `.CLAUDE.md.last` local-edit guard (never overwrites memories; warns once per repo change). The user chose CLAUDE.md-only sync for now — skills/commands stay per-machine until the review protocol is tested locally.

**Still pending from this session:** skills/commands sync (deferred by user decision), whether to revisit symlink-vs-copy and modular-vs-monolithic CLAUDE.md, and the cross-machine CLAUDE.md consolidation (user's hands-on job). See `AI/dotfiles-restructure-followups.md` for the full open list.

→ Details: (file lost; this entry is the only record)
