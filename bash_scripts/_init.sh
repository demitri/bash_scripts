
DIR=$HOME/.bash_scripts

# Tab-completion (framework + drop-in completions in autocomplete/enabled/)
source "$DIR"/completions.sh

# Environment variables
source "$DIR"/environment.sh
[ -f "$DIR"/environment_local.sh ] && source "$DIR"/environment_local.sh

source "$DIR"/functions.sh
[ -f "$DIR"/functions_local.sh ] && source "$DIR"/functions_local.sh

# Paths
source "$DIR"/path.sh
[ -f "$DIR"/path_local.sh ] && source "$DIR"/path_local.sh

# Aliases (sourced LAST on purpose): aliases are only needed for commands typed
# interactively, and sourcing them before the config scripts above means those
# scripts run with aliases active -- e.g. an aliased `grep` injecting `-n` once
# corrupted nvm version parsing in environment.sh. Loading aliases here keeps all
# config scripts running real, unaliased commands.
source "$DIR"/aliases.sh
[ -f "$DIR"/aliases_local.sh ] && source "$DIR"/aliases_local.sh

# Prompt
# (see for reference: http://bash-hackers.org/wiki/doku.php/scripting/terminalcodes )
source "$DIR"/prompt.sh
[ -f "$DIR"/prompt_local.sh ] && source "$DIR"/prompt_local.sh

# Other Shell Stuff
#
# this enables path tab-completion when using environment variables
#
shopt -s direxpand
