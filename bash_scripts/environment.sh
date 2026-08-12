
# see paths.sh for $PYTHONPATH $DYLD_LIBRARY_PATH $DYLD_FALLBACK_LIBRARY_PATH

export EDITOR=/usr/bin/vi

# command link colors
export CLICOLOR=1
export LSCOLORS=gxfxcxdxbxegedabagacad

# See: https://unix.stackexchange.com/questions/258679/why-is-ls-suddenly-wrapping-items-with-spaces-in-single-quotes
export QUOTING_STYLE=literal

# remove duplicate commands from bash history
# Ref: https://unix.stackexchange.com/a/265649/190451
#export HISTCONTROL=ignoredups
export HISTCONTROL=ignoreboth:erasedups

# grep & ack
# also see: https://beyondgrep.com (ack)
#export GREP_OPTIONS="--exclude-dir=__pycache__" # deprecated; place options in alias
export ACK_COLOR_MATCH="bold underline magenta"

# fzf: use fd instead of find (respects .gitignore, skips .git, faster)
if command -v fd >/dev/null 2>&1; then
	export FZF_DEFAULT_COMMAND='fd --type f --hidden --exclude .git'
	export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
fi

# code repository locations
case "$(uname -s)" in
	Darwin)
		export REPO=$HOME/Documents/Repositories
		export GH=$REPO/GitHub
		;;
	Linux)
		export GH=$HOME/repositories
		;;
	*)
		echo "environment.sh: no \$GH/\$REPO repo-location convention for $(uname -s)" >&2
		;;
esac

export SRC=/usr/local/src
# only where it exists — set unconditionally it misleads CMake into failing
# rather than falling back to the system OpenSSL
if [ -d /usr/local/openssl ]; then export OPENSSL_ROOT_DIR=/usr/local/openssl; fi

export HOMEBREW_NO_ANALYTICS=1

# Ref: https://stackoverflow.com/questions/54429210/how-do-i-prevent-conda-from-activating-the-base-environment-by-default
export CONDA_AUTO_ACTIVATE_BASE=false

export SQLALCHEMY_WARN_20=1

export JULIA_NUM_THREADS=auto

export NVM_DIR="$HOME/.nvm"
# Put the default nvm node version's bin on PATH directly (a few ms of globbing
# vs. the ~0.5s cost of sourcing nvm.sh). This makes node/npm/npx available to
# the shell *and* to anything that inherits its PATH (MCP servers, `#!/usr/bin/
# env node` scripts, GUI-launched tools). nvm itself stays lazy-loaded below,
# used only for version management (`nvm use`, `nvm install`).
if [ -d "$NVM_DIR/versions/node" ]; then
	# Backslash-escape every command below as a defense against aliases like
	# `grep` adding `-n` (line numbers), which would corrupt the parsed
	# version string. _init.sh now sources aliases.sh after this file, so the
	# escapes are belt-and-braces — but they keep this block safe even if the
	# sourcing order changes or the file is sourced by hand mid-session.
	_nvm_default="$(\cat "$NVM_DIR/alias/default" 2>/dev/null)"
	case "$_nvm_default" in
		v[0-9]*) _nvm_ver="$_nvm_default" ;;                                                                          # concrete, e.g. v22.21.0
		[0-9]*)  _nvm_ver="$(\ls -1 "$NVM_DIR/versions/node" 2>/dev/null | \grep "^v$_nvm_default\." | \sort -V | \tail -1)" ;;  # major, e.g. 22
		*)       _nvm_ver="$(\ls -1 "$NVM_DIR/versions/node" 2>/dev/null | \sort -V | \tail -1)" ;;                  # alias/empty -> highest installed
	esac
	if [ -n "$_nvm_ver" ] && [ -x "$NVM_DIR/versions/node/$_nvm_ver/bin/node" ]; then
		# guarded so re-sourcing _init.sh doesn't grow PATH
		case ":$PATH:" in
			*":$NVM_DIR/versions/node/$_nvm_ver/bin:"*) ;;
			*) export PATH="$NVM_DIR/versions/node/$_nvm_ver/bin:$PATH" ;;
		esac
	fi
	unset _nvm_default _nvm_ver
fi
# Lazy nvm: sourcing nvm.sh costs ~0.5s. Shim only `nvm` so the real nvm (and
# its bash-completion) loads on first use; node/npm/npx are already on PATH above.
_lazy_nvm_load() {
	unset -f nvm _lazy_nvm_load
	[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
	[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"
}
nvm() { _lazy_nvm_load; nvm "$@"; }

# The next line updates PATH for the Google Cloud SDK.
if [ -f '/usr/local/src/google-cloud-sdk/path.bash.inc' ]; then . '/usr/local/src/google-cloud-sdk/path.bash.inc'; fi

# The next line enables shell command completion for gcloud.
if [ -f '/usr/local/src/google-cloud-sdk/completion.bash.inc' ]; then . '/usr/local/src/google-cloud-sdk/completion.bash.inc'; fi

# pkg-config paths
# ----------------
_add_local_programs_to_pkgconfig()
{
	local DIRNAME dirpath sub
	# build dynamically from directories in /usr/local/
	#
	for dirpath in /usr/local/*
	do
		DIRNAME=${dirpath##*/}

		# skip directories named below
		[ "$DIRNAME" = "anaconda" ]  && continue
		[ "$DIRNAME" = "anaconda2" ] && continue
		[ "$DIRNAME" = "share" ]     && continue
		[ "$DIRNAME" = "src" ]       && continue

		# skip soft links
		[ -L "$dirpath" ] && continue

		for sub in lib/pkgconfig share/pkgconfig lib64/pkgconfig ; do
			if [ -d "$dirpath/$sub" ] ; then
				if [ -z "$PKG_CONFIG_PATH" ] ; then
					export PKG_CONFIG_PATH="$dirpath/$sub"
				else
					export PKG_CONFIG_PATH="$PKG_CONFIG_PATH:$dirpath/$sub"
				fi
			fi
		done
	done

	# add any others by hand
	#export PKG_CONFIG_PATH="$PKG_CONFIG_PATH:/usr/local/bash-completion/share/pkgconfig"
}

_add_local_programs_to_pkgconfig

