# Autocomplete for the sshproxy alias (ssh -D 8123 -C ...)
# Re-uses any existing ssh completion if present, otherwise falls back
# to parsing ssh config Host entries.

_sshproxy__collect_hosts() {
    local config_file
    for config_file in "$HOME/.ssh/config" "$HOME/.ssh/config.d/"*; do
        [[ -r $config_file && -f $config_file ]] || continue
        awk 'tolower($1)=="host"{
                for(i=2;i<=NF;i++){
                    host=$i
                    if(host ~ /\*/ || host ~ /\?/ || host ~ /^!/) next
                    print host
                }
            }' "$config_file"
    done 2>/dev/null
}

_sshproxy__complete_hosts() {
    local cur hosts
    COMPREPLY=()
    cur="${COMP_WORDS[COMP_CWORD]}"

    if declare -F _ssh_completion >/dev/null 2>&1; then
        hosts="$(_ssh_completion)"
    elif declare -F _ssh_hosts >/dev/null 2>&1; then
        hosts="$(_ssh_hosts)"
    else
        hosts="$(_sshproxy__collect_hosts)"
    fi

    [[ -n $hosts ]] || return 0
    COMPREPLY=( $(compgen -W "$hosts" -- "$cur") )
    return 0
}

if declare -F _ssh >/dev/null 2>&1; then
    # Prefer the richer completion shipped with bash-completion.
    complete -o default -o nospace -F _ssh sshproxy
else
    complete -o default -F _sshproxy__complete_hosts sshproxy
fi
