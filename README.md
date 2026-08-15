# Demitri Muna’s Bash Scripts!

A repository for my personal BASH scripts and general Unix environment setup to clone when I set up a new server account. Open for anyone to pillage and plunder.

### Installation

```
git clone https://github.com/demitri/bash_scripts.git
cd bash_scripts
./setup.sh
```

`setup.sh` installs everything to `~/.bash_scripts/` and `~/.claude/`, and hooks `_init.sh` into `~/.bash_profile` (macOS) or `~/.bashrc` (Linux). It is idempotent — after a `git pull`, re-run it to pick up updates. It never deletes machine-local files, never overwrites `*_local.sh` overrides or an existing Claude `settings.json`, and backs up any file it changes to `~/.bash_scripts_backups/<timestamp>/` first. Files needing a human decision (e.g. locally edited scripts) are left alone and flagged.

Some home-directory files are not yet handled by the script and are appended by hand:

#### Mac

```
cd home_directory_files_Mac
cat pythonstartup >> $HOME/.pythonstartup
cat inputrc >> $HOME/.inputrc
```

#### Linux

```
cd home_directory_files_Linux
cat pythonstartup >> $HOME/.pythonstartup
cat inputrc >> $HOME/.inputrc
```

#### Other Configuration Files

Other random configuration files for things like curl, wget, and vi can be found in the `Others` folder and should be added manually. Be sure to rename each file with a `.` prefix and place in your home directory.

### Organization

A common setup is to place environment files (e.g. alias definitions, paths) directly in one's home directory. I find these get lost among everything else, so I place them in the directory `$HOME/.bash_scripts`. Another startup file will call `$HOME/.bash_scripts/_init.sh` to execute the files in this directory. Which file to call it from depends on the system; `.bash_profile` on the Mac, and typically `.bashrc` on Linux.

Also included is a template file for a `.ssh/config` with my standard settings.

### Claude Code Configuration

The `claude/` directory contains portable Claude Code configuration, installed to `~/.claude/` by `setup.sh`:

- `CLAUDE.md` — global instructions (kept in sync on update runs); its review section is a short trigger that invokes a `review-cycle` skill installed separately from a private repo — without that skill the trigger dispatches to a missing skill, and a session following it stops and says so rather than proceeding unreviewed
- `statusline-command.sh` — custom status line script (kept in sync on update runs)
- `settings.json.template` — rendered to `~/.claude/settings.json` (with `__HOME__` substituted) on first install only; the live file accumulates machine-local state and is never overwritten

### Machine-Specific Overrides

Each core file has an optional `_local` counterpart for anything that shouldn't be committed — API keys, machine-specific paths, host-only aliases, etc.:

- `aliases_local.sh`
- `environment_local.sh`
- `functions_local.sh`
- `path_local.sh`
- `prompt_local.sh`

`_init.sh` sources each one immediately after its core counterpart, if it exists. The files are never tracked by git — `setup.sh` creates empty stubs on first install; edit them freely on each machine.

### Autocomplete

All autocomplete scripts live in `bash_scripts/autocomplete/available/`; the `enabled/` directory holds only symlinks into `available/`, and `_init.sh` sources whatever is in `enabled/`. To enable a script on a machine, symlink it; machine-only scripts can be dropped directly into `available/` and symlinked the same way.

### Caveats

These settings are mine and largely customized for my environment and preferences. This repository is not intended to be a general setup for everybody, and one should use caution in copying it wholesale. You should probably assume extreme malicious intent and read through the files - installing something like this can potentially give someone full access to your system.

That said, I believe everything here is safe. There is a lot here that makes working on the command line much more pleasant over most default settings. And colorful.

Have any suggestions and improvements? Let me know!
