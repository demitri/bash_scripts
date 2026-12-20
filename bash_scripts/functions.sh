
#
# Create a new directory and cd into it at the same time.
#
mkdircd ()
{
    mkdir -p -- "$1" &&
      cd -P -- "$1"
}

# Redefine `cd` to a function so that when a dir/file
# path is passed as an argument, it will cd to the
# directory containing that file. Otherwise, it's unchanged.
#
# Ref: <https://unix.stackexchange.com/questions/76227/how-to-make-cd-dir-filename-take-me-to-dir>

cd() {
    local file="${!#}"

    if (( "$#" )) && ! [[ -d "$file" ]]; then
        builtin cd "${@:1:($#-1)}" "${file%/*}"
    else
        builtin cd "$@"
    fi
}

#
# Print the git remote URL from anywhere inside a repo.
# Uses "origin" if present, otherwise the first remote.
#
giturl ()
{
    git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "not a git repo" >&2; return 1; }
    local remote
    remote="$(git remote | grep -qx origin && echo origin || git remote | head -n1)"
    [ -n "$remote" ] || { echo "no remotes configured" >&2; return 1; }
    git remote get-url "$remote"
}

#
# Print the Host block for an ssh nickname as written in ~/.ssh/config (up to the next blank line).
# Usage: sshconfig trillian2   (for the resolved config, use: ssh -G trillian2)
#
sshconfig ()
{
    awk -v h="$1" '/^[Hh]ost[ \t]/{p=0; for(i=2;i<=NF;i++) if($i==h) p=1} /^[ \t]*$/{p=0} p' ~/.ssh/config
}
