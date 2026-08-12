
_BASH_SCRIPTS_DIR=$HOME/.bash_scripts

# Tab-completion (framework + drop-in completions in autocomplete/enabled/)
source "$_BASH_SCRIPTS_DIR"/completions.sh

# Environment variables
source "$_BASH_SCRIPTS_DIR"/environment.sh
if [ -f "$_BASH_SCRIPTS_DIR"/environment_local.sh ]; then source "$_BASH_SCRIPTS_DIR"/environment_local.sh; fi

source "$_BASH_SCRIPTS_DIR"/functions.sh
if [ -f "$_BASH_SCRIPTS_DIR"/functions_local.sh ]; then source "$_BASH_SCRIPTS_DIR"/functions_local.sh; fi

# Paths
source "$_BASH_SCRIPTS_DIR"/path.sh
if [ -f "$_BASH_SCRIPTS_DIR"/path_local.sh ]; then source "$_BASH_SCRIPTS_DIR"/path_local.sh; fi

# Aliases (sourced LAST on purpose): aliases are only needed for commands typed
# interactively, and sourcing them before the config scripts above means those
# scripts run with aliases active -- e.g. an aliased `grep` injecting `-n` once
# corrupted nvm version parsing in environment.sh. Loading aliases here keeps all
# config scripts running real, unaliased commands.
source "$_BASH_SCRIPTS_DIR"/aliases.sh
if [ -f "$_BASH_SCRIPTS_DIR"/aliases_local.sh ]; then source "$_BASH_SCRIPTS_DIR"/aliases_local.sh; fi

# Prompt
# (see for reference: http://bash-hackers.org/wiki/doku.php/scripting/terminalcodes )
source "$_BASH_SCRIPTS_DIR"/prompt.sh
if [ -f "$_BASH_SCRIPTS_DIR"/prompt_local.sh ]; then source "$_BASH_SCRIPTS_DIR"/prompt_local.sh; fi

# Other Shell Stuff
#
# this enables path tab-completion when using environment variables
# (not present in bash 3.2 — don't error on macOS stock bash)
shopt -s direxpand 2>/dev/null || :

unset _BASH_SCRIPTS_DIR
