# Hotfix: bash-completion 2.17 returns success from _comp_cmd_tar__try_list_archive
# even when no archive path is present, which short-circuits tar completion.
# The override below:
#   * lets tar completions run instead of exiting early,
#   * keeps results restricted to tar-like files (not extracted dirs),
#   * only lists archive contents once a tarball is identified.
#
# Drop-in completion: sourced by the loop in ../../completions.sh AFTER the
# bash-completion framework is loaded. Delete this file once the upstream bug is
# fixed in the installed bash-completion.

if type _comp_load >/dev/null 2>&1; then
    # Load tar completion now so we can safely override the buggy helper.
    _comp_load tar >/dev/null 2>&1
fi

if declare -F _comp_cmd_tar__try_list_archive >/dev/null; then
    _comp_cmd_tar__try_list_archive() {
        local tarball="" tarbin untar i

        _comp_cmd_tar__extract_like_mode || return 1

        set -- "${words[@]}"
        tarbin=$1
        untar="tf"
        shift

        for i in "$@"; do
            if [[ $i == *.$ext ]]; then
                tarball=$i
                break
            fi
        done

        if [[ $tarball ]]; then
            _comp_compgen -c "$(printf %q "$cur")" split -lo filenames -- "$(
                $tarbin $untar "$tarball" 2>/dev/null |
                    while read -r line; do
                        printf "%q\n" "$line"
                    done
            )"
            return 0
        fi

        # No tarball in args yet; still complete tar-like files only.
        _comp_compgen_filedir "$ext"
        if ((${#COMPREPLY[@]})); then
            local filtered=() item trimmed
            for item in "${COMPREPLY[@]}"; do
                trimmed=${item%/}
                [[ $trimmed == *.$ext ]] && filtered+=("$item")
            done
            COMPREPLY=("${filtered[@]}")
        fi
        return 0
    }
fi
