#!/bin/sh
set -eu

REPO_ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
FUNCTIONS_FILE=$REPO_ROOT/.config/shared/zsh/functions.zsh
INTEGRATIONS_FILE=$REPO_ROOT/.config/shared/zsh/integrations.zsh

. "$REPO_ROOT/tests/lib/assert.sh"

# zoxide --cmd cd 的默认补全只对当前目录跑 _cd -/；本地无匹配时
# 直接成功返回，Tab 看起来像没反应。必须包装官方函数：本地无匹配
# 才 query --list，其余分支走 orig，不要整函数复制、不要再 compdef。
test_zoxide_cd_tab_wraps_official_complete() {
    assert_contains 'eval "$(zoxide init --cmd cd zsh)"' "$INTEGRATIONS_FILE"
    assert_contains 'functions[_zoxide_z_complete_orig]=$functions[__zoxide_z_complete]' "$INTEGRATIONS_FILE"
    assert_contains 'function __zoxide_z_complete()' "$INTEGRATIONS_FILE"
    assert_contains '_cd -/' "$INTEGRATIONS_FILE"
    assert_contains '(( compstate[nmatches] > 0 )) && return 0' "$INTEGRATIONS_FILE"
    assert_contains 'query --exclude' "$INTEGRATIONS_FILE"
    assert_contains '--list --' "$INTEGRATIONS_FILE"
    assert_contains 'compadd -U -Q -f -S / --' "$INTEGRATIONS_FILE"
    assert_contains '_zoxide_z_complete_orig' "$INTEGRATIONS_FILE"
    assert_not_contains 'compdef __zoxide_z_complete cd' "$INTEGRATIONS_FILE"
    assert_not_contains '__zoxide_z_complete_helper' "$INTEGRATIONS_FILE"
    assert_order 'eval "$(zoxide init --cmd cd zsh)"' 'functions[_zoxide_z_complete_orig]=$functions[__zoxide_z_complete]' "$INTEGRATIONS_FILE"
    assert_order 'functions[_zoxide_z_complete_orig]=$functions[__zoxide_z_complete]' 'function __zoxide_z_complete()' "$INTEGRATIONS_FILE"
    assert_order '_cd -/' '--list --' "$INTEGRATIONS_FILE"
}

test_zoxide_cd_tab_wraps_official_complete

skip_unless zsh
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/selected dir"
printf '%s\n' '#!/bin/sh' 'printf "%s" "$RESULT"; exit "$FZF_RC"' > "$work/fzf"
printf '%s\n' '#!/bin/sh' 'exit 0' > "$work/xdg-open"
chmod +x "$work/fzf" "$work/xdg-open"

TMPDIR="$work" PATH="$work:$PATH" zsh -fc '
    source "$1/aliases.zsh"
    source "$1/functions.zsh"
    runfree() { (( $# == 2 )) && [[ $1 == xdg-open ]] || return 1; opened=$2; }
    export RESULT="" FZF_RC=130
    opened=untouched
    preview
    [[ $? == 130 && $opened == untouched ]] || exit 1
    RESULT="some file" FZF_RC=0
    preview && [[ $opened == "$RESULT" ]] || exit 2

    cwd=untouched
    yazi() { print -rn -- "$TMPDIR/selected dir" > "${argv[-1]#--cwd-file=}"; return "$yazi_rc"; }
    yazi_rc=42
    before=$PWD
    y
    [[ $? == 42 && $PWD == "$before" && $cwd == untouched ]] || exit 3
    yazi_rc=0
    y && [[ $PWD == "$TMPDIR/selected dir" && $cwd == untouched ]] || exit 4
    leftovers=("$TMPDIR"/yazi-cwd.*(N))
    (( $#leftovers == 0 )) || exit 5
    mktemp() { return 9; }
    y
    [[ $? == 9 ]] || exit 6
' zsh "$REPO_ROOT/.config/shared/zsh"

printf 'PASS: zsh functions tests\n'
