# sshhost: complete Host nicknames from ~/.ssh/config (no wildcard or negated patterns).
_sshhost_complete() {
    local cur=${COMP_WORDS[COMP_CWORD]}
    (( COMP_CWORD == 1 )) || return 0
    local IFS=$'\n'
    COMPREPLY=( $(compgen -W "$(awk 'tolower($1)=="host"{for(i=2;i<=NF;i++) if($i !~ /[*?!]/) print $i}' ~/.ssh/config 2>/dev/null)" -- "$cur") )
}
complete -F _sshhost_complete sshhost
