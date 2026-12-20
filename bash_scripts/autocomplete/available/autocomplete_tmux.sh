# tmux: complete session names after -t (bash-completion's tmux script
# completes subcommands and flags but not targets); everything else is
# delegated to it.
_tmux_with_sessions() {
    local cur=${COMP_WORDS[COMP_CWORD]} prev=${COMP_WORDS[COMP_CWORD-1]}
    if [[ $prev == -t ]]; then
        local IFS=$'\n'
        COMPREPLY=( $(compgen -W "$(tmux list-sessions -F '#S' 2>/dev/null)" -- "$cur") )
    else
        _comp_cmd_tmux "$@"
    fi
}
_comp_load tmux 2>/dev/null
complete -F _tmux_with_sessions tmux
