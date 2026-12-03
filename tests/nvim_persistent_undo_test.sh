#!/bin/sh
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$root/tests/lib/assert.sh"
skip_unless nvim

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export XDG_STATE_HOME="$work/state"
export NVIM_BASE_OPTIONS="$root/.config/shared/nvim/lua/config/options/base.lua"
printf '%s\n' 'lua dofile(vim.env.NVIM_BASE_OPTIONS).setup()' > "$work/init.vim"
printf '%s\n' original > "$work/sample"
edit() {
    nvim --headless -i NONE -u "$work/init.vim" --noplugin "$work/sample" "$@" +wq
}
edit '+call setline(1, "changed")'
assert_equals changed "$(cat "$work/sample")"
edit +undo
assert_equals original "$(cat "$work/sample")"
printf 'PASS: persistent Neovim undo\n'
