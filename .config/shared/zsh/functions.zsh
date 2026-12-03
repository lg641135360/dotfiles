#######################################################
# Functions
#######################################################

# Yazi file manager with cwd sync
# dep: yazi (https://github.com/sxyazi/yazi)
function y() {
    local tmp cwd
    tmp=$(mktemp -t "yazi-cwd.XXXXXX") || return $?
    {
        yazi "$@" --cwd-file="$tmp" || return $?
        cwd=$(<"$tmp") || return $?
        if [[ -n $cwd && $cwd != "$PWD" ]]; then
            builtin cd -- "$cwd"
        fi
    } always {
        command rm -f -- "$tmp"
    }
}

# Start a program and disown it from the terminal
function runfree() {
    "$@" > /dev/null 2>&1 & disown
}

# Create and go to the directory
function mkdirg() {
    mkdir -p "$1" && cd "$1"
}

# Print random height bars (great with lolcat)
function random_bars() {
    local columns=$(tput cols)
    local chars=(▁ ▂ ▃ ▄ ▅ ▆ ▇ █)
    local i
    for ((i = 1; i <= $columns; i++))
    do
        echo -n "${chars[RANDOM%${#chars} + 1]}"
    done
    echo
}
