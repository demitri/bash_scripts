# SCP autocomplete with SSH host and remote directory completion.
#
# Word mechanics (measured against real readline): COMP_WORDBREAKS contains
# ':', so "scp host:Downl<TAB>" arrives as COMP_WORDS=(scp host : Downl) —
# the colon is its OWN word. Naive cur/prev inspection therefore never sees
# "host:path" at all. The bash-completion framework's _get_comp_words_by_ref
# reassembles the word across ':' (cur="host:Downl"); without the framework
# this falls back to hostname completion only.

# Fetch SSH hostnames from ~/.ssh/config
_scp_host_completion() {
    [ -r ~/.ssh/config ] || return 0
    perl -ne 'print "$1 " if /^Host (.+)$/' ~/.ssh/config
}

_scp_remote_path_completion() {
    local cur prev raw server path prefix remote_output raw_prefix
    COMPREPLY=()

    raw="${COMP_WORDS[COMP_CWORD]}"
    if declare -F _get_comp_words_by_ref >/dev/null 2>&1; then
        _get_comp_words_by_ref -n : cur prev
    else
        # No bash-completion framework: colon-split words cannot be
        # reassembled, so remote path completion is unavailable — hostname
        # completion below still works on whole words.
        cur="$raw"
    fi

    if [[ "$cur" =~ ^([^:]+):(.*)$ ]]; then
        server="${BASH_REMATCH[1]}"
        path="${BASH_REMATCH[2]}"

        # Only query hosts that come from ~/.ssh/config
        [[ " $(_scp_host_completion) " == *" $server "* ]] || return 0

        prefix=$(dirname "$path")
        [[ "$prefix" == "." ]] && prefix=""
        [[ -n "$prefix" ]] && prefix="${prefix%/}/"

        # Query the remote directory listing. printf %q quotes the user-typed
        # prefix so it can never be parsed as remote shell syntax.
        remote_output=$(ssh -o ConnectTimeout=2 -o BatchMode=yes "$server" \
            "compgen -o dirnames -- $(printf '%q' "$prefix")" 2>/dev/null) || return 0

        COMPREPLY=($(compgen -W "$remote_output" -- "$path"))

        # readline replaces only its own (colon-split) current word, so each
        # entry needs whatever prefix of the reassembled word readline is NOT
        # replacing: raw minus the path suffix. E.g. raw=":" path="" -> ":",
        # raw="Downl" path="Downl" -> "", raw="host:Downl" -> "host:".
        raw_prefix="${raw%"$path"}"
        if [[ -n "$raw_prefix" ]]; then
            COMPREPLY=("${COMPREPLY[@]/#/$raw_prefix}")
        fi
        return 0
    fi

    # Not a host:path word — offer hostnames (with -o default below, anything
    # that matches no host falls back to regular filename completion).
    COMPREPLY=($(compgen -W "$(_scp_host_completion)" -- "$cur"))
}

# -o default: fall back to filename completion when nothing matches (local
# paths). -o nospace: don't append a space after a completed directory, so
# path completion can continue.
complete -o default -o nospace -F _scp_remote_path_completion scp rsync
