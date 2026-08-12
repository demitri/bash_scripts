alias l="ls"
alias ls="ls -F"
alias ll="ls -l"
alias llh="ls -lh"
alias lc="wc -l"
#alias llc="ll | lolcat" # https://www.tecmint.com/lolcat-command-to-output-rainbow-of-colors-in-linux-terminal/
alias df="df -h"
alias scp="scp -p"
alias ssh="ssh -A -Y"
alias gerp="grep"
alias gs="git status"
alias top=" top -F -R -o cpu -s 5"
alias diff='diff -r --exclude=.DS_Store '
alias json_pretty='python -mjson.tool | pygmentize -l json'
alias pythonhttpd="python -m http.server --bind 127.0.0.1 "
alias screenhelp="echo;echo screen help;echo;echo start a new screen with name : 'screen -S <name>';echo list running screens\ \ \ \ \ \ \ \ \ : 'screen -ls'; echo attach to a running session\ \ : 'screen -x';echo attach to session name\ \ \ \ \ \ \ : 'screen -r <name>';echo detach running screen\ \ \ \ \ \ \ \ : ^a d;echo"
alias sshproxy="ssh -D 8123 -C "
alias sshproxyd="ssh -D 8123 -C -q -N "
alias mvp='rsync -ah --progress --remove-source-files'
alias yt-dlp='yt-dlp -f "bv[ext=webm]+ba[ext=m4a]"'

# create shortcut for system updates on Debian-based (e.g. Ubuntu) and Red Hat-based (e.g. Alma, Rocky) systems
if [ -f "/etc/debian_version" ]; then
    alias update='sudo apt-get update && sudo apt-get upgrade'
elif [ -f "/etc/redhat-release" ]; then
    alias update='sudo dnf upgrade -y'
fi

# alias to GNU tar if installed 
if [ -x "/usr/local/tar/bin/tar" ] ; then
    alias gtar="/usr/local/tar/bin/tar"
fi

# single grep alias: an earlier separate one carrying --exclude-dir was
# silently shadowed by this line; merged so both take effect
alias grep="grep --color=auto --exclude-dir=__pycache__ -n"
alias grepnojson="grep --exclude='*.json'"
# can also set: export GREP_OPTIONS='--color=always'
# see also: https://stackoverflow.com/questions/981601/colorized-grep-viewing-the-entire-file-with-highlighted-matches
# set highlight color for grep (GREP_COLOR, deprecated but functional; the
# GREP_COLORS replacement uses key=value syntax, not this bare value)
# see also: https://stackoverflow.com/questions/4842424/list-of-ansi-color-escape-sequences
export GREP_COLOR="4;37;92"

alias chmox="chmod +x"
alias bell="echo '\007\c'"
alias echon="echo -n"
alias pdfcat="/System/Library/Automator/Combine\ PDF\ Pages.action/Contents/Resources/join.py"

alias jpn="jupyter notebook --pylab inline"
alias python2="/usr/local/anaconda2/bin/python"
alias conda2="/usr/local/anaconda2/bin/conda"

alias prettyjson='python -m json.tool'
alias stopbeep="printf '\e[?1004l'"

alias claude='claude --allow-dangerously-skip-permissions'
alias sonnet='claude --model sonnet'
alias opus='claude --model opus'
alias fable='claude --model fable'

# Mac stuff
alias restart_network='sudo ifconfig en0 down; sudo ifconfig en0 up'
alias restart_quicklook='qlmanage -r'
alias sshconfig='bbedit ~/.ssh/config'
alias sshadd="ssh-add --apple-use-keychain"

# https://unix.stackexchange.com/questions/18506/recursive-statistics-on-file-types-in-directory
#alias typecount='find . -type f | sed 's/.*\.//' | sort | uniq -c'
alias typecount="find . -type f | sed -E 's/(.+)\.([a-zA-Z0-9]+)$/\2/'  | sort | uniq -c"
