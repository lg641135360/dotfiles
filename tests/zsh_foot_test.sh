#!/bin/sh
set -eu

REPO_ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$REPO_ROOT/tests/lib/assert.sh"
skip_unless zsh
assert_contains 'DOTFILES_FOOT_SHELL=1' "$REPO_ROOT/.config/linux/foot/foot.ini"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/中文 #%"

# Run only the repository integration, independent of installed prompt plugins.
probe() {
    env -i HOME="$work" PATH="$PATH" "$@" zsh -fic '
        cd -- "$1"
        path=()
        source "$2"
        PROMPT=""
        for hook in ${precmd_functions[@]}; do "$hook"; done
        print -Pn -- "$PROMPT"
    ' zsh "$work/中文 #%" "$REPO_ROOT/.config/shared/zsh/integrations.zsh"
}

expected=$(printf '\033]7;file://%s%s/%%E4%%B8%%AD%%E6%%96%%87%%20%%23%%25\033\\\033]133;A\033\\' "$(uname -n)" "$work")
[ "$(probe DOTFILES_FOOT_SHELL=1)" = "$expected" ] || fail 'incorrect Foot directory or prompt marker'
[ "$(probe TMUX=test)" = "$(printf '\033]133;A\007')" ] || fail 'tmux needs a prompt marker without a Foot directory report'
for excluded in SSH_TTY SSH_CONNECTION HERDR_PANE_ID; do
    [ -z "$(probe DOTFILES_FOOT_SHELL=1 "$excluded=test")" ] || fail "unexpected Foot output in $excluded"
done
for excluded in SSH_TTY SSH_CONNECTION HERDR_PANE_ID; do
    [ -z "$(probe TMUX=test "$excluded=test")" ] || fail "unexpected tmux marker in $excluded"
done
[ -z "$(probe)" ] || fail 'unexpected Foot output without the Foot marker'
printf 'PASS: zsh Foot integration tests\n'
