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
    local cur prev raw server path prefix remote_output i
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
        # entry must EXTEND that word: raw plus the part of the match beyond
        # what was already typed. Correct for any number of colons in the
        # path (raw="Downl" path="Downl" match="Downloads" -> "Downloads";
        # raw=":" path="" -> ":Downloads"; raw="b" path="a:b" match="a:bc"
        # -> "bc").
        for i in "${!COMPREPLY[@]}"; do
            COMPREPLY[i]="$raw${COMPREPLY[i]#"$path"}"
        done
        # keep the cursor flush so path completion can continue (bash >= 4;
        # on 3.2 the only cost is a trailing space). Only when something
        # matched — with zero completions the -o default filename fallback
        # runs and should keep its normal trailing space.
        if [ ${#COMPREPLY[@]} -gt 0 ]; then
            type compopt >/dev/null 2>&1 && compopt -o nospace || :
        fi
        return 0
    fi

    # Not a host:path word — offer hostnames (with -o default below, anything
    # that matches no host falls back to regular filename completion).
    COMPREPLY=($(compgen -W "$(_scp_host_completion)" -- "$cur"))
    # a completed hostname is continued with ':', so no trailing space either
    # (|| : keeps the function's exit status clean on bash 3.2, no compopt)
    if [ ${#COMPREPLY[@]} -gt 0 ]; then
        type compopt >/dev/null 2>&1 && compopt -o nospace || :
    fi
}

# -o default: fall back to filename completion when nothing matches (local
# paths keep their normal trailing space; the function turns nospace on only
# for hostname and remote-path completions via compopt).
complete -o default -F _scp_remote_path_completion scp rsync
