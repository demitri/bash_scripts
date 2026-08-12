
DIR=$HOME/.bash_scripts

source $DIR/aliases.sh
[ -f $DIR/aliases_local.sh ] && source $DIR/aliases_local.sh

# Autocomplete — enabled/ contains only symlinks into available/
# Note: 'source' only takes one argument, '*' doesn't expand as you would think here.
# An unmatched glob leaves the literal pattern (neither file nor symlink): skip it.
for f in "$DIR"/autocomplete/enabled/autocomplete*sh; do
    if [ -e "$f" ]; then
        source "$f"
    elif [ -L "$f" ]; then
        echo "warning: broken autocomplete symlink: $f" >&2
    fi
done

# Environment variables
source $DIR/environment.sh
[ -f $DIR/environment_local.sh ] && source $DIR/environment_local.sh

source $DIR/functions.sh
[ -f $DIR/functions_local.sh ] && source $DIR/functions_local.sh

# Paths
source $DIR/path.sh
[ -f $DIR/path_local.sh ] && source $DIR/path_local.sh

# Prompt
# (see for reference: http://bash-hackers.org/wiki/doku.php/scripting/terminalcodes )
source $DIR/prompt.sh
[ -f $DIR/prompt_local.sh ] && source $DIR/prompt_local.sh

# enable bash-completions
if [ -f "/usr/local/bash-completion/etc/profile.d/bash_completion.sh" ] ; then
    source /usr/local/bash-completion/etc/profile.d/bash_completion.sh
fi

# Other Shell Stuff
#
# this enables path tab-completion when using environment variables
#
shopt -s direxpand

