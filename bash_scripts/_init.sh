
DIR=$HOME/.bash_scripts

# Tab-completion (framework + drop-in completions in autocomplete/enabled/)
source "$DIR"/completions.sh

# Environment variables
source "$DIR"/environment.sh
if [ -f "$DIR"/environment_local.sh ]; then source "$DIR"/environment_local.sh; fi

source "$DIR"/functions.sh
if [ -f "$DIR"/functions_local.sh ]; then source "$DIR"/functions_local.sh; fi

# Paths
source "$DIR"/path.sh
if [ -f "$DIR"/path_local.sh ]; then source "$DIR"/path_local.sh; fi

# Aliases (sourced LAST on purpose): aliases are only needed for commands typed
# interactively, and sourcing them before the config scripts above means those
# scripts run with aliases active -- e.g. an aliased `grep` injecting `-n` once
# corrupted nvm version parsing in environment.sh. Loading aliases here keeps all
# config scripts running real, unaliased commands.
source "$DIR"/aliases.sh
if [ -f "$DIR"/aliases_local.sh ]; then source "$DIR"/aliases_local.sh; fi

# Prompt
# (see for reference: http://bash-hackers.org/wiki/doku.php/scripting/terminalcodes )
source "$DIR"/prompt.sh
if [ -f "$DIR"/prompt_local.sh ]; then source "$DIR"/prompt_local.sh; fi

# Other Shell Stuff
#
# this enables path tab-completion when using environment variables
#
shopt -s direxpand
