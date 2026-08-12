# Tab-completion setup. Sourced from _init.sh.
#
# Interactive shells only -- completions are useless in non-interactive shells
# and loading the framework there just costs startup time.
#
# Two steps:
#   1. Load the bash-completion framework so built-in completions register.
#   2. Source every drop-in file in autocomplete/enabled/ (layered on top).
#      A machine opts into a completion by symlinking it there from
#      available/ (e.g. the tar 2.17 hotfix, on machines that enable it),
#      so adding/removing one never touches this file or _init.sh.
#
# Note: 'source' only takes one argument; '*' does NOT expand the way you'd want
# in a source line, which is why the drop-ins are sourced in an explicit loop.

if [[ -n "$BASH_VERSION" && $- == *i* ]]; then
    # 1. bash-completion framework
    if [[ -r "/usr/local/bash-completion/etc/profile.d/bash_completion.sh" ]]; then
        source /usr/local/bash-completion/etc/profile.d/bash_completion.sh
    elif [[ -r "/etc/bash_completion" ]]; then
        source /etc/bash_completion
    fi

    # 2. fzf key bindings (CTRL-T, CTRL-R, ALT-C) + ** completion trigger.
    #    Regenerate with: fzf --bash > "$_BASH_SCRIPTS_DIR"/fzf-bindings.bash
    #    (if-form so a missing file doesn't trip a set -e caller)
    #    Loaded BEFORE the drop-ins: fzf re-registers completions for several
    #    commands (ssh, scp, tar, ...), so loading it last would silently
    #    override the drop-ins below. This order lets fzf wrap the framework's
    #    completions while the drop-ins keep the last word for their commands.
    if [[ -r "$_BASH_SCRIPTS_DIR"/fzf-bindings.bash ]]; then
        source "$_BASH_SCRIPTS_DIR"/fzf-bindings.bash
    fi

    # 3. Custom / drop-in completions, layered on top of everything above
    #    (must run after the framework so helpers like _comp_load and
    #    _get_comp_words_by_ref are available to the drop-ins).
    if shopt -q progcomp; then
        # preserve the caller's nullglob setting rather than force-disabling it
        # (shopt -p exits 1 when the option is off — don't trip a set -e caller)
        _ng_state="$(shopt -p nullglob)" || :
        shopt -s nullglob
        # *sh, not autocomplete*sh: everything enabled/ holds must load
        # (e.g. git-completion.bash.sh) — setup.sh installs and warns by the
        # same contract
        for f in "$_BASH_SCRIPTS_DIR"/autocomplete/enabled/*sh; do
            source "$f"
        done
        eval "$_ng_state"
        unset _ng_state
    fi
fi
