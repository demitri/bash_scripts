# Case-insensitive REMOTE path completion for scp/sftp/ssh.
#
# The bash-completion framework (sourced before the drop-ins; see
# completions.sh) already completes remote paths over ssh in any argument
# position:
#
#   scp trillian2:Downloads/n<tab>     -> files matching Downloads/n* on trillian2
#   scp ./local trillian2:Downl<tab>   -> works in reverse order too
#
# but it expands the glob on the remote host, which is case-SENSITIVE and so
# ignores readline's completion-ignore-case. This drop-in overrides one
# framework function, _comp_xfunc_scp_compgen_remote_files, to rewrite each
# letter of the typed remote path as a [nN]-style character class, so
# "trillian2:down<tab>" matches Downloads/ like it would on the (case-
# insensitive) local APFS filesystem. The override checks the readline
# setting at completion time: with completion-ignore-case off, behavior is
# identical to stock.
#
# Load-order mechanics (IMPORTANT):
#   * completions/scp and completions/sftp are symlinks to completions/ssh;
#     sourcing it once defines this function and registers completions for
#     ssh, slogin, autossh, sidedoor, sftp and scp.
#   * The framework normally lazy-loads that file on first <tab> via the
#     `complete -D` default loader, which would silently REDEFINE the
#     function and clobber any override made at startup. So we eagerly load
#     it here first; that registers compspecs for all six commands, after
#     which the default loader never fires for them again and the override
#     is permanent for the shell's lifetime.
#   * The function body below is copied from bash-completion 2.12
#     (share/bash-completion/completions/ssh) with only the remote-glob
#     construction changed (marked MODIFIED). After upgrading
#     bash-completion, re-diff this against the framework copy.

# The [${_c,,}${_c^^}] glob construction below requires bash >= 4
# (macOS stock bash is 3.2 — this repo's Macs run bash built from source).
if [ "${BASH_VERSINFO[0]}" -lt 4 ]; then
    echo "${BASH_SOURCE[0]##*/}: requires bash >= 4 (this is $BASH_VERSION);" \
        "case-insensitive remote scp completion DISABLED" >&2
    return 0
fi

if ! declare -F _comp_load >/dev/null || ! _comp_load scp; then
    echo "${BASH_SOURCE[0]##*/}: bash-completion >= 2.12 framework not loaded;" \
        "case-insensitive remote scp completion DISABLED" >&2
    return 0
fi

if ! declare -F _comp_xfunc_scp_compgen_remote_files >/dev/null; then
    echo "${BASH_SOURCE[0]##*/}: _comp_xfunc_scp_compgen_remote_files not defined" \
        "by the framework (version changed?); NOT overriding" >&2
    return 0
fi

# Cached check of readline's completion-ignore-case (queried on first remote
# completion in each shell, not at startup). Shell-true when ignore-case is on.
_scp_remote_ignorecase_enabled()
{
    if [[ -z ${_SCP_REMOTE_IGNORECASE_CACHE+set} ]]; then
        if bind -v 2>/dev/null | command grep -q '^set completion-ignore-case on$'; then
            _SCP_REMOTE_IGNORECASE_CACHE=0
        else
            _SCP_REMOTE_IGNORECASE_CACHE=1
        fi
    fi
    return "$_SCP_REMOTE_IGNORECASE_CACHE"
}

# Copied from bash-completion 2.12 completions/ssh; see header.
# Complete remote files with ssh. Returns paths escaped with three backslashes
# (unless -l option is provided).
# Options:
#     -d  Complete on dirs only.
#     -l  Return paths escaped with one backslash instead of three.
# shellcheck disable=SC2120
_comp_xfunc_scp_compgen_remote_files()
{
    local _dirs_only=""
    local _less_escaping=""

    local _flag OPTIND=1 OPTARG="" OPTERR=0
    while getopts "dl" _flag "$@"; do
        case $_flag in
            d) _dirs_only=set ;;
            l) _less_escaping=set ;;
            *)
                echo "bash_completion: $FUNCNAME: usage error: $*" >&2
                return 1
                ;;
        esac
    done

    # remove backslash escape from the first colon
    local REPLY=$cur
    if [[ ! $_less_escaping ]]; then
        # unescape (3 backslashes to 1 for chars we escaped)
        local _tail=$REPLY _regex_triple_backslashes='\\\\\\('$_comp_cmd_scp__path_esc'|$)(.*)$'
        REPLY=
        while [[ $_tail && $_tail =~ $_regex_triple_backslashes ]]; do
            # shellcheck disable=SC1003
            REPLY=${_tail::${#_tail}-${#BASH_REMATCH}}'\'${BASH_REMATCH[1]}
            _tail=${BASH_REMATCH[2]}
        done
        REPLY+=$_tail
    fi
    _comp_dequote_incomplete "$REPLY"
    local cur_val=${REPLY-}

    local _userhost=${cur_val%%:*}
    local _path=${cur_val#*:}

    # MODIFIED: stock code globs "$_path*"; here, when completion-ignore-case
    # is on, each letter of the user-typed path becomes a [xX] class so the
    # remote glob matches case-insensitively. The pwd-derived default home
    # path is NOT transformed -- it came from the remote, not the user.
    local _remote_glob
    if [[ ! $_path ]]; then
        # default to home dir of specified user on remote host
        _path=$(ssh -o 'Batchmode yes' "$_userhost" pwd 2>/dev/null)
        _remote_glob="$_path*"
    elif _scp_remote_ignorecase_enabled; then
        local _glob="" _i _c
        for ((_i = 0; _i < ${#_path}; _i++)); do
            _c=${_path:_i:1}
            if [[ $_c == [[:alpha:]] ]]; then
                _glob+="[${_c,,}${_c^^}]"
            else
                _glob+=$_c
            fi
        done
        _remote_glob="$_glob*"
    else
        _remote_glob="$_path*"
    fi

    local _escape_replacement='\\\\\\&'
    if [[ $_less_escaping ]]; then
        _escape_replacement='\\&'
    fi

    local _files
    _files=$(ssh -o 'Batchmode yes' "$_userhost" \
        command ls -aF1dL "$_remote_glob" 2>/dev/null |
        _comp_cmd_scp__escape_path ${_dirs_only:+'-d'} -- \
            "$_escape_replacement")
    _comp_compgen -R split -l -- "$_files"
}
