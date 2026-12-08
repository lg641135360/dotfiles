#!/bin/bash
set -euo pipefail  # Exit on error, undefined vars, pipe failures

# User-level CLIs live in ~/.local/bin (see README and the 2026-09-30 decision in
# memory/organizing_preferences.md). Only path.zsh puts that directory on PATH,
# and this script runs under bash — so when it is started from a non-interactive
# shell (bash, IDE task, CI), every `command -v <tool>` gate silently skips its
# configuration. Measured before this line existed: yabai / herdr /
# herdr-report / trae-cli were all skipped on the hackintosh.
export PATH="$HOME/.local/bin:$PATH"

# Script configuration
os=${DOTFILES_OS:-$(uname -s)}
arch=${DOTFILES_ARCH:-$(uname -m)}
script_path=${BASH_SOURCE[0]}
case "$script_path" in
    */*) script_parent=${script_path%/*} ;;
    *) script_parent=. ;;
esac
script_dir="$(cd -- "$script_parent" >/dev/null 2>&1 && pwd -P)" || {
    printf '[ERROR] Unable to determine repository directory\n' >&2
    exit 1
}
cur_path=$script_dir
backup_limit=3
# Include nanoseconds + PID to avoid same-second backup collisions on re-runs.
timestamp=$(date +%Y%m%d_%H%M%S)_$$

# Registry of temporary paths cleaned up on EXIT/INT/TERM.
temp_paths=()

# Detect Linux distribution
if [[ "$os" == "Linux" ]]; then
    if [ -f /etc/os-release ]; then
        . /etc/os-release
        distro=${DOTFILES_DISTRO:-$ID}
    elif [ -f /etc/arch-release ]; then
        distro=${DOTFILES_DISTRO:-arch}
    else
        distro=${DOTFILES_DISTRO:-unknown}
    fi
fi

is_opensuse() {
    [[ "$os" == "Linux" && "${distro:-}" == opensuse* ]]
}

is_repo_niri_platform() {
    [[ "$os" == "Linux" && "${distro:-}" == "ubuntu" ]] && ! uses_dms_shell
}

# TPM (Tmux Plugin Manager) only clones the plugins declared with `set -g
# @plugin` when the user runs `prefix + I` inside tmux; deploying TPM itself
# installs nothing. Without them catppuccin/tmux is absent, so tmux falls back
# to its default status bar (and tmux-resurrect keybindings stay inert).
# TPM names plugin directories after the repo basename (catppuccin/tmux ->
# ~/.tmux/plugins/tmux), so any entry besides tpm itself means the plugin
# install has run at least once.
tmux_plugins_missing() {
    local plugin_root="$HOME/.tmux/plugins"
    local entry

    for entry in "$plugin_root"/*/; do
        [ -d "$entry" ] || continue
        [ "$(basename "$entry")" = "tpm" ] && continue
        return 1
    done

    return 0
}

# DMS (DankMaterialShell) owns the desktop shell when installed: it generates
# ~/.config/niri (config.kdl + dms/*.kdl fragments), replaces the
# waybar/mako/fuzzel/swaylock stack and rewrites the alacritty theme import.
# The repo must not deploy its own desktop stack on those machines.
uses_dms_shell() {
    command -v dms >/dev/null 2>&1
}

# Logging functions (printf for cross-shell safety)
log_info() {
    printf '\033[0;32m[INFO]\033[0m %s\n' "$1"
}

warn_count=0

log_warn() {
    warn_count=$((warn_count + 1))
    printf '\033[0;33m[WARN]\033[0m %s\n' "$1"
}

log_error() {
    printf '\033[0;31m[ERROR]\033[0m %s\n' "$1" >&2
}

# Register a temp path for cleanup on exit.
register_temp() {
    temp_paths+=("$1")
}

# Cleanup registered temp paths. Safe to call multiple times; missing paths
# are silently ignored (rm -rf on a non-existent path is a no-op).
cleanup_temp() {
    local p
    for p in "${temp_paths[@]:-}"; do
        [ -n "$p" ] && rm -rf "$p" 2>/dev/null || true
    done
    temp_paths=()
}

# Error handling: log line on ERR, always cleanup on EXIT/INT/TERM.
trap 'log_error "An error occurred at line $LINENO. Exiting..."; cleanup_temp; exit 1' ERR
trap 'cleanup_temp' EXIT
trap 'cleanup_temp; exit 130' INT
trap 'cleanup_temp; exit 143' TERM

# Check if required commands are available
check_dependencies() {
    local missing_deps=()
    for cmd in "$@"; do
        if ! command -v "$cmd" >/dev/null 2>&1; then
            missing_deps+=("$cmd")
        fi
    done
    if [ ${#missing_deps[@]} -ne 0 ]; then
        log_warn "Missing required commands: ${missing_deps[*]}"
        log_error "Cannot safely copy configurations; installation was not started"
        return 1
    fi
}

# Ensure directory exists
ensure_dir() {
    local dir="$1"
    if [ ! -d "$dir" ]; then
        mkdir -p "$dir" || {
            log_error "Failed to create directory: $dir"
            return 1
        }
        log_info "Created directory: $dir"
    fi
}

# Clean old backup files/directories (keep only latest N)
clean_old_backups() {
    local target="$1"
    local dir
    dir="$(dirname "$target")"
    [ ! -d "$dir" ] && return 0

    # Find all backup items for this target (files or directories), newest first.
    local -a items=()
    mapfile -t items < <(find "$dir" -maxdepth 1 -name "$(basename "$target").backup.*" 2>/dev/null | sort -r)

    local count=${#items[@]}
    if [ "$count" -le "$backup_limit" ]; then
        return 0
    fi

    local i removed=0
    for ((i = backup_limit; i < count; i++)); do
        rm -rf "${items[$i]}" 2>/dev/null && removed=$((removed + 1))
    done
    if [ "$removed" -gt 0 ]; then
        log_info "Cleaned $removed old backups for $(basename "$target")"
    fi
}

# Copy configuration (replaces link_config)
copy_config() {
    local source="$1" target="$2" name="$3"

    # Validate input
    if [ ! -e "$source" ]; then
        log_error "Source not found: $source"
        return 1
    fi

    # Refuse to copy an empty source directory: this would clobber the target
    # with nothing (e.g. an uninitialized git submodule such as nvim).
    if [ -d "$source" ] && [ -z "$(ls -A "$source")" ]; then
        log_error "Source directory is empty (possible uninitialized submodule): $source"
        return 1
    fi

    # Create target parent directory
    if ! ensure_dir "$(dirname "$target")"; then
        return 1
    fi

    # Create backup if target exists
    if [ -e "$target" ]; then
        # Check if it's identical to source (skip if same)
        if diff -r "$source" "$target" >/dev/null 2>&1; then
            source_exec=0
            target_exec=0

            [ -x "$source" ] && source_exec=1
            [ -x "$target" ] && target_exec=1

            if [ "$source_exec" -eq "$target_exec" ]; then
                log_info "Skipping $name: Target is identical to source"
                return 0
            fi
        fi

        local backup_path="$target.backup.$timestamp"
        if ! mv "$target" "$backup_path"; then
            log_error "Failed to create backup for $target"
            return 1
        fi
        log_info "Backed up existing $name to $(basename "$backup_path")"
        clean_old_backups "$target"
    fi

    # Copy file or directory. cp -a handles both uniformly (preserves mode,
    # timestamps, and recursively copies directories).
    local kind=file
    [ -d "$source" ] && kind=directory
    if cp -a "$source" "$target"; then
        log_info "Successfully copied $kind $name -> $target"
    else
        log_error "Failed to copy $kind $name"
        return 1
    fi
}

# Evaluate config availability guard without eval.
# Supported forms (matching the repo's *_configs arrays):
#   ""                      -> always available
#   "command -v <cmd>"      -> command lookup on PATH
#   "[ -d <dir> ]"          -> directory existence check
check_config_available() {
    local check_cmd="$1"
    case "$check_cmd" in
        "")
            return 0
            ;;
        "command -v "*)
            command -v "${check_cmd#command -v }" >/dev/null 2>&1
            ;;
        "[ -d "*" ]")
            local dir="${check_cmd#\[ -d }"
            dir="${dir% \]}"
            [ -d "$dir" ]
            ;;
        *)
            log_warn "Unsupported check_cmd format: $check_cmd"
            return 1
            ;;
    esac
}

# Process configuration
process_config() {
    local check_cmd="$1" source="$2" target="$3" name="$4"

    if ! check_config_available "$check_cmd"; then
        log_warn "$name not found; skipping its configuration"
        return 0
    fi

    target="${target/#\~/$HOME}"

    if is_opensuse || uses_dms_shell; then
        case "$target" in
            "$HOME/.config/alacritty/alacritty.toml"|"$HOME/.config/alacritty/keys.toml"|"$HOME/.config/alacritty/window.toml")
                if is_opensuse; then
                    log_info "openSUSE detected; skipping Alacritty configuration copy for $name"
                else
                    log_info "DMS detected; skipping Alacritty configuration copy for $name"
                fi
                return 0
                ;;
        esac
    fi

    [[ "$source" != /* ]] && source="$cur_path/$source"

    # Desktop entries embed a __HOME__ placeholder so the repo stays portable
    # across machines/users. Expand it into a temp copy BEFORE copy_config so
    # the deployed target has no placeholder left: otherwise source and target
    # never compare equal and every install would back up and rewrite entries.
    if [ -f "$source" ] && grep -q '__HOME__' "$source" 2>/dev/null; then
        local tmp_source content
        tmp_source=$(mktemp)
        register_temp "$tmp_source"
        cp -p "$source" "$tmp_source"
        content=$(< "$tmp_source")
        # $(<) strips every trailing newline; printf '%s\n' restores exactly
        # one, matching the repo's desktop entries and avoiding a trailing-
        # newline regression on deploy.
        printf '%s\n' "${content//__HOME__/$HOME}" >"$tmp_source"
        source="$tmp_source"
    fi

    copy_config "$source" "$target" "$name"
}

deploy_dms_service_drop_in() {
    local source="$cur_path/.config/linux/dms/dms.service.d/override.conf"
    local target="$HOME/.config/systemd/user/dms.service.d/override.conf"
    local changed=1
    if [ -f "$target" ] && cmp -s "$source" "$target"; then
        changed=0
    fi

    process_config "" ".config/linux/dms/dms.service.d/override.conf" "~/.config/systemd/user/dms.service.d/override.conf" "DMS service GNOME identity drop-in" || return 1

    if [ "$changed" -eq 1 ]; then
        systemctl --user daemon-reload && systemctl --user restart dms ||
            log_warn "Failed to reload dms.service; restart it manually to apply the drop-in"
    fi
}

deploy_dms_input_method_drop_in() {
    local relative=".config/linux/dms/niri.service.d/10-input-method.conf"
    local target="$HOME/.config/systemd/user/niri.service.d/10-input-method.conf"
    local changed=1
    if [ -f "$target" ] && cmp -s "$cur_path/$relative" "$target"; then
        changed=0
    fi
    process_config "" "$relative" "~/.config/systemd/user/niri.service.d/10-input-method.conf" "DMS niri input-method drop-in" || return 1
    if [ "$changed" -eq 1 ]; then
        if ! systemctl --user daemon-reload; then
            log_warn "Input-method drop-in was copied, but daemon-reload failed; run manually: systemctl --user daemon-reload"
            log_warn "Rerunning install.sh with an unchanged drop-in will not retry the reload; after successful manual recovery, log out and log back in (do not restart niri)"
            return 1
        fi
        log_info "Input-method cleanup applies on next niri login; niri was not restarted"
    fi
}

# render_template <source> <dest> <placeholder> <value> [...]
render_template() {
    local source="$1" dest="$2" content
    shift 2
    content=$(< "$source")
    while [ $# -ge 2 ]; do
        content=${content//$1/$2}
        shift 2
    done
    printf '%s\n' "$content" >"$dest"
}

deploy_fedora_proxy_environment() {
    local env_file="$HOME/.config/dotfiles/proxy_env" proxy_host="" proxy_port="7890" socks_port="7891"
    local tmp_proxy key value
    if [ ! -f "$env_file" ]; then
        log_warn "No $env_file; skipping proxy environment (create it with PROXY_HOST=...)"
        return 0
    fi
    while IFS='=' read -r key value || [ -n "$key" ]; do
        case "$key" in
            PROXY_HOST) proxy_host=$value ;;
            PROXY_PORT) proxy_port=$value ;;
            SOCKS_PORT) socks_port=$value ;;
        esac
    done <"$env_file"
    if [ -z "$proxy_host" ]; then
        log_warn "PROXY_HOST missing in $env_file; skipping proxy environment"
        return 0
    fi
    if ! [[ "$proxy_port" =~ ^[0-9]+$ && "$socks_port" =~ ^[0-9]+$ ]]; then
        log_warn "PROXY_PORT and SOCKS_PORT must be numeric in $env_file; skipping proxy environment"
        return 0
    fi

    tmp_proxy=$(mktemp)
    register_temp "$tmp_proxy"
    render_template "$cur_path/.config/linux/niri/fedora_x64/proxy.conf" "$tmp_proxy" \
        __PROXY_HOST__ "$proxy_host" __PROXY_PORT__ "$proxy_port" __SOCKS_PORT__ "$socks_port"
    copy_config "$tmp_proxy" "$HOME/.config/environment.d/proxy.conf" "Fedora x64 proxy environment"
    apply_gnome_proxy_settings "$proxy_host" "$proxy_port"
}

apply_gnome_proxy_settings() {
    local host="$1" port="$2"
    if ! command -v gsettings >/dev/null 2>&1; then
        log_warn "gsettings not found; skipping GNOME proxy settings"
        return 0
    fi
    gsettings set org.gnome.system.proxy mode manual &&
        gsettings set org.gnome.system.proxy.http host "$host" &&
        gsettings set org.gnome.system.proxy.http port "$port" &&
        gsettings set org.gnome.system.proxy.https host "$host" &&
        gsettings set org.gnome.system.proxy.https port "$port" &&
        gsettings set org.gnome.system.proxy ignore-hosts "['localhost', '127.0.0.1', '::1']" ||
        log_warn "Failed to apply GNOME proxy settings"
}

# GNOME 自带截图界面（区域/窗口/整屏/录屏）直接绑到 Super+S，不需要第三方脚本。
# Super+S 默认是快速设置，先把它解绑（快速设置仍可点右上角状态区打开）。
apply_gnome_screenshot_keybinding() {
    if ! command -v gsettings >/dev/null 2>&1; then
        log_warn "gsettings not found; skipping GNOME screenshot keybinding"
        return 0
    fi
    case "${XDG_CURRENT_DESKTOP:-}" in
        *niri*|*Niri*)
            log_info "niri session detected; skipping GNOME screenshot keybinding"
            return 0
            ;;
        *GNOME*) ;;
        *)
            log_info "Not a GNOME session; skipping GNOME screenshot keybinding"
            return 0
            ;;
    esac

    gsettings set org.gnome.shell.keybindings toggle-quick-settings "[]" ||
        log_warn "Failed to unbind GNOME quick settings from Super+S"
    # 保留默认的 Print，同时追加 Super+S。
    gsettings set org.gnome.shell.keybindings show-screenshot-ui "['Print', '<Super>s']" ||
        log_warn "Failed to bind the GNOME screenshot UI to Super+S"
}

# Iterate a `check_cmd|source|target|name` array and dispatch each entry to process_config.
# A single entry's deployment failure is logged as a warning but does not abort
# the whole installation (README promises "skip on missing, continue").
# Usage: process_configs shared_configs / linux_configs / ...
process_configs() {
    local -n _configs_ref="$1"
    local config check_cmd source target name
    for config in "${_configs_ref[@]}"; do
        IFS='|' read -r check_cmd source target name <<< "$config"
        process_config "$check_cmd" "$source" "$target" "$name" ||
            log_warn "Failed to deploy $name; continuing with remaining configurations"
    done
}

ensure_zdotdir() {
    local zshenv="$HOME/.zshenv"
    local export_line='export ZDOTDIR=$HOME/.config/zsh'
    # skip_global_compinit 必须进 ~/.zshenv，不能只放 $ZDOTDIR/.zshenv：
    # ZDOTDIR 未预置时 zsh 只读 ~/.zshenv，随后 /etc/zsh/zshrc（Ubuntu）
    # 就检查 skip_global_compinit，$ZDOTDIR/.zshenv 不会再被读取。缺了这行，
    # 全局 compinit 与 plugins.zsh 的 compinit 每次交互启动互踢 dump
    # （aarch64 实测 +3.9s，见 logs/trace.md 2026-09-13）。
    local skip_line='skip_global_compinit=1'
    local has_zdotdir=0 has_skip=0

    # 识别带引号/不带引号的等价 ZDOTDIR 导出，避免已有 "$HOME/.config/zsh" 时重复追加。
    if [ -f "$zshenv" ] && grep -Eq '^[[:space:]]*export[[:space:]]+ZDOTDIR=(")?\$HOME/\.config/zsh(")?[[:space:]]*$' "$zshenv"; then
        has_zdotdir=1
    fi
    if [ -f "$zshenv" ] && grep -Fxq -- "$skip_line" "$zshenv"; then
        has_skip=1
    fi

    if [ "$has_zdotdir" -eq 1 ] && [ "$has_skip" -eq 1 ]; then
        log_info "ZDOTDIR and skip_global_compinit are already configured in $zshenv"
        return 0
    fi

    # Back up the existing file before editing it in place, mirroring
    # copy_config's timestamped backups so a broken ~/.zshenv stays recoverable.
    if [ -f "$zshenv" ]; then
        local backup_path="$zshenv.backup.$timestamp"
        cp -p "$zshenv" "$backup_path"
        clean_old_backups "$zshenv"
        log_info "Backed up existing $zshenv to $(basename "$backup_path")"
    fi

    local added=0
    if [ "$has_zdotdir" -eq 0 ]; then
        if [ -s "$zshenv" ] && [ "$added" -eq 0 ]; then
            printf '\n' >>"$zshenv"
        fi
        printf '%s\n' "$export_line" >>"$zshenv"
        added=$((added + 1))
    fi
    if [ "$has_skip" -eq 0 ]; then
        if [ -s "$zshenv" ] && [ "$added" -eq 0 ]; then
            printf '\n' >>"$zshenv"
        fi
        printf '%s\n' "$skip_line" >>"$zshenv"
        added=$((added + 1))
    fi

    log_info "Configured ZDOTDIR/skip_global_compinit in $zshenv"
}

niri_platform_key() {
    case "${distro:-}_${arch:-}" in
        ubuntu_x86_64|ubuntu_amd64)
            printf 'ubuntu_x64'
            ;;
        ubuntu_aarch64|ubuntu_arm64)
            printf 'ubuntu_aarch64'
            ;;
        fedora_x86_64|fedora_amd64)
            printf 'fedora_x64'
            ;;
        *)
            return 1
            ;;
    esac
}

install_niri_config_for_platform() {
    command -v niri >/dev/null 2>&1 || return 0

    if ! is_repo_niri_platform; then
        if uses_dms_shell; then
            log_info "DMS detected; skipping niri configuration copy"
        else
            log_info "${distro:-unknown} detected; skipping niri configuration copy"
        fi
        return 0
    fi

    local platform source common_source target_dir
    if ! platform=$(niri_platform_key); then
        log_warn "No niri platform mapping for distro=${distro:-unknown}, arch=${arch:-unknown}; keeping existing niri config"
        return 0
    fi

    source="$cur_path/.config/linux/niri/$platform/config.kdl"
    common_source="$cur_path/.config/linux/niri/common.kdl"
    outputs_source="$cur_path/.config/linux/niri/$platform/outputs.kdl"
    if [ ! -f "$source" ]; then
        log_warn "No niri config for platform $platform; keeping existing niri config"
        return 0
    fi
    if [ ! -f "$common_source" ]; then
        log_warn "No niri common.kdl; skipping niri config"
        return 0
    fi
    if [ ! -f "$outputs_source" ]; then
        log_warn "No niri outputs.kdl for platform $platform; skipping niri config"
        return 0
    fi

    target_dir="$HOME/.config/niri"
    ensure_dir "$target_dir" || return 1

    copy_config "$common_source" "$target_dir/common.kdl" "niri common config"
    copy_config "$outputs_source" "$target_dir/outputs.kdl" "niri outputs ($platform)"

    local tmp_config="$target_dir/.config.kdl.tmp"
    register_temp "$tmp_config"
    # Repo platform files include "../common.kdl" and "outputs.kdl" beside
    # themselves. Live keeps both files in ~/.config/niri/.
    sed -e 's#include "\.\./common\.kdl"#include "common.kdl"#' \
        -e 's#include "outputs\.kdl"#include "outputs.kdl"#' \
        "$source" >"$tmp_config" || {
        rm -f "$tmp_config"
        return 1
    }
    copy_config "$tmp_config" "$target_dir/config.kdl" "niri config ($platform)"
    rm -f "$tmp_config"
}

# DMS keeps its own config.kdl and dms/outputs.kdl. Scheme B makes the repo
# platform outputs.kdl authoritative: dms-niri-setup includes it before dms/*
# because niri output blocks are first-match-wins (unlike binds). This does
# not replace the DMS-managed config.kdl or edit dms/outputs.kdl.
install_niri_outputs_for_platform() {
    command -v niri >/dev/null 2>&1 || return 0

    local platform outputs_source target_dir
    if ! platform=$(niri_platform_key); then
        log_info "No per-machine niri outputs for distro=${distro:-unknown}, arch=${arch:-unknown}; keeping live outputs"
        return 0
    fi

    outputs_source="$cur_path/.config/linux/niri/$platform/outputs.kdl"
    if [ ! -f "$outputs_source" ]; then
        log_warn "No niri outputs.kdl for platform $platform; keeping live outputs"
        return 0
    fi

    target_dir="$HOME/.config/niri"
    ensure_dir "$target_dir" || return 1
    copy_config "$outputs_source" "$target_dir/outputs.kdl" "niri outputs ($platform)"
}

# Install waybar config. The shared config (no backlight module) is used on all
# platforms; only aarch64 (MediaTek laptop with a backlight device) uses the
# backlight-enabled config.aarch64 variant. Mirrors the niri per-platform split.
install_waybar_config_for_platform() {
    command -v waybar >/dev/null 2>&1 || return 0

    local src_dir="$cur_path/.config/linux/waybar"
    local target_dir="$HOME/.config/waybar"
    local config_src="$src_dir/config"

    if [ ! -d "$src_dir" ]; then
        log_warn "No waybar config dir; skipping"
        return 0
    fi

    if [ "${arch:-}" = "aarch64" ] && [ -f "$src_dir/config.aarch64" ]; then
        config_src="$src_dir/config.aarch64"
    fi

    ensure_dir "$target_dir" || return 1
    copy_config "$config_src" "$target_dir/config" "waybar config (${arch:-generic})"
    copy_config "$src_dir/style.css" "$target_dir/style.css" "waybar style"
    copy_config "$src_dir/mocha.css" "$target_dir/mocha.css" "waybar mocha"
    copy_config "$src_dir/README.md" "$target_dir/README.md" "waybar README"
}

# Configuration arrays
# app name | source path | target path | display name
shared_configs=(
    "command -v tmux|.config/shared/tmux/.tmux.conf|~/.tmux.conf|Tmux"
    "command -v tmux|.config/shared/tmux/tmux-tab-title|~/.config/tmux/tmux-tab-title|Tmux tab title script"
    "command -v alacritty|.config/shared/alacritty/alacritty.toml|~/.config/alacritty/alacritty.toml|Alacritty"
    "command -v ssh|.config/shared/ssh/config|~/.ssh/config.base|SSH base config"
    "command -v starship|.config/shared/starship.toml|~/.config/starship.toml|Starship prompt"
    "command -v herdr|.config/shared/herdr/config.toml|~/.config/herdr/config.toml|Herdr"
    "command -v herdr|.config/scripts/herdr-report|~/.config/scripts/herdr-report|Herdr agent report script"
)

# Directory configurations
shared_dir_configs=(
    "command -v git|.config/shared/git|~/.config/git|git"
    "command -v nvim|.config/shared/nvim|~/.config/nvim|nvim"
)

# Zsh module files (all copied to ZDOTDIR)
zsh_files=(
    "command -v zsh|.config/shared/zsh/.zshenv|~/.config/zsh/.zshenv|.zshenv"
    "command -v zsh|.config/shared/zsh/.zshrc|~/.config/zsh/.zshrc|.zshrc"
    "command -v zsh|.config/shared/zsh/plugins.zsh|~/.config/zsh/plugins.zsh|zsh plugins"
    "command -v zsh|.config/shared/zsh/options.zsh|~/.config/zsh/options.zsh|zsh options"
    "command -v zsh|.config/shared/zsh/env.zsh|~/.config/zsh/env.zsh|zsh env"
    "command -v zsh|.config/shared/zsh/path.zsh|~/.config/zsh/path.zsh|zsh path"
    "command -v zsh|.config/shared/zsh/history.zsh|~/.config/zsh/history.zsh|zsh history"
    "command -v zsh|.config/shared/zsh/aliases.zsh|~/.config/zsh/aliases.zsh|zsh aliases"
    "command -v zsh|.config/shared/zsh/functions.zsh|~/.config/zsh/functions.zsh|zsh functions"
    "command -v zsh|.config/shared/zsh/integrations.zsh|~/.config/zsh/integrations.zsh|zsh integrations"
    "command -v zsh|.config/shared/zsh/zsh-syntax-highlighting-catppuccin-mocha.zsh|~/.config/zsh/zsh-syntax-highlighting-catppuccin-mocha.zsh|zsh syntax-highlighting-catppuccin-mocha"
)

# .zshrc.pre is only needed when grml-zsh is installed (fixes fpath issues)
zshrc_pre_files=(
    "command -v zsh|.config/shared/zsh/.zshrc.pre|~/.config/zsh/.zshrc.pre|.zshrc.pre"
)

macos_configs=(
    "command -v aerospace|.config/macos/aerospace/aerospace.toml|~/.config/aerospace/aerospace.toml|Aerospace"
    "command -v yabai|.config/macos/yabai/yabairc|~/.config/yabai/yabairc|yabai"
    "command -v skhd|.config/macos/yabai/skhdrc|~/.config/skhd/skhdrc|skhd"
    "[ -d /Applications/Karabiner-Elements.app ]|.config/macos/karabiner/karabiner.json|~/.config/karabiner/karabiner.json|Karabiner-Elements"
    "[ -d /Applications/LinearMouse.app ]|.config/macos/linearmouse/linearmouse.json|~/.config/linearmouse/linearmouse.json|LinearMouse"
    "command -v alacritty|.config/shared/alacritty/keys.macos.toml|~/.config/alacritty/keys.toml|Alacritty keys"
    "command -v alacritty|.config/shared/alacritty/window.macos.toml|~/.config/alacritty/window.toml|Alacritty window"
    "command -v ssh|.config/macos/ssh/config|~/.ssh/config|SSH config (macOS)"
)

linux_configs=(
    "command -v alacritty|.config/shared/alacritty/keys.linux.toml|~/.config/alacritty/keys.toml|Alacritty keys"
    "command -v alacritty|.config/shared/alacritty/window.linux.toml|~/.config/alacritty/window.toml|Alacritty window"
    "command -v rofi|.config/linux/rofi/config.rasi|~/.config/rofi/config.rasi|Rofi"
    "command -v rofi|.config/linux/rofi/theme.rasi|~/.config/rofi/theme.rasi|Rofi theme"
    "|.config/scripts/lock|~/.config/scripts/lock|Lock screen script"
    "|.config/scripts/corplink-service|~/.config/scripts/corplink-service|Corplink temporary service manager"
    "command -v rofi|.config/scripts/rofi-launch|~/.config/scripts/rofi-launch|Rofi launch script"
    "|.config/linux/x11/xsessionrc|~/.xsessionrc|X11 session config"
)

linux_wayland_configs=(
    "|.config/scripts/wayland-autostart|~/.config/scripts/wayland-autostart|Wayland autostart script"
    "|.config/scripts/clipboard-wayland|~/.config/scripts/clipboard-wayland|Wayland clipboard manager"
    "|.config/scripts/file-manager-wayland|~/.config/scripts/file-manager-wayland|Wayland file manager selector"
    "|.config/scripts/dingtalk-wayland|~/.config/scripts/dingtalk-wayland|DingTalk troubleshooting script"
    "|.config/scripts/oom-watch|~/.config/scripts/oom-watch|Memory/OOM watch script"
    "|.config/scripts/terminal-wayland|~/.config/scripts/terminal-wayland|Wayland terminal script"
    "|.config/scripts/launcher-wayland|~/.config/scripts/launcher-wayland|Wayland launcher script"
    "|.config/scripts/lock-wayland|~/.config/scripts/lock-wayland|Wayland lock script"
    "|.config/scripts/screenshot-wayland|~/.config/scripts/screenshot-wayland|Wayland screenshot script"
    "|.config/scripts/browser-wayland|~/.config/scripts/browser-wayland|Wayland browser script"
    "|.config/scripts/trae-cn-wayland|~/.config/scripts/trae-cn-wayland|Wayland Trae CN script"
    "|.config/scripts/obsidian-wayland|~/.config/scripts/obsidian-wayland|Wayland Obsidian script"
    "|.config/scripts/chatgpt-wayland|~/.config/scripts/chatgpt-wayland|Wayland ChatGPT script"
    "|.config/linux/desktop-entries/google-chrome.desktop|~/.local/share/applications/google-chrome.desktop|Google Chrome Wayland desktop entry"
    "|.config/linux/desktop-entries/trae-cn.desktop|~/.local/share/applications/trae-cn.desktop|Trae CN Wayland desktop entry"
    "|.config/linux/desktop-entries/obsidian.desktop|~/.local/share/applications/obsidian.desktop|Obsidian Wayland desktop entry"
    "|.config/linux/desktop-entries/md.obsidian.Obsidian.desktop|~/.local/share/applications/md.obsidian.Obsidian.desktop|Hide system Obsidian desktop entry"
    "|.config/linux/desktop-entries/chatgpt.desktop|~/.local/share/applications/chatgpt.desktop|ChatGPT Wayland desktop entry"
    "|.config/linux/desktop-entries/com.alibabainc.dingtalk.desktop|~/.local/share/applications/com.alibabainc.dingtalk.desktop|DingTalk Wayland desktop entry"
    "|.config/scripts/dms-niri-setup|~/.config/scripts/dms-niri-setup|DMS niri setup script"
    "|.config/scripts/wallpaper-wayland|~/.config/scripts/wallpaper-wayland|Wayland wallpaper script"
    "|.config/scripts/wallpaper-wayland-next|~/.config/scripts/wallpaper-wayland-next|Wayland wallpaper switcher"
    "|.config/linux/xdg-desktop-portal/niri-portals.conf|~/.local/share/xdg-desktop-portal/niri-portals.conf|niri desktop portal preferences"
    "|.config/linux/xdg-autostart/org.gnome.Evolution-alarm-notify.desktop|~/.config/autostart/org.gnome.Evolution-alarm-notify.desktop|XDG autostart override: evolution-alarm-notify"
    "|.config/linux/xdg-autostart/nm-applet.desktop|~/.config/autostart/nm-applet.desktop|XDG autostart override: nm-applet"
    "|.config/linux/xdg-autostart/print-applet.desktop|~/.config/autostart/print-applet.desktop|XDG autostart override: print-applet"
    "|.config/linux/xdg-autostart/geoclue-demo-agent.desktop|~/.config/autostart/geoclue-demo-agent.desktop|XDG autostart override: geoclue-demo-agent"
)

# Linux directory configurations
linux_dir_configs=(
    "command -v awesome|.config/linux/awesome|~/.config/awesome|AwesomeWM"
)

# Foot terminal config. Deployed by `command -v foot` on any Linux machine,
# not just niri ones: foot is the repo-preferred Wayland terminal (GNOME and
# other Wayland environments included). DMS does not rewrite foot.ini (it only
# drops an optional dank-colors.ini next to it), so DMS-managed machines keep
# deploying it. Deployed per-file instead of whole-directory so third-party
# files inside ~/.config/foot (e.g. DMS's dank-colors.ini) are preserved.
linux_wayland_terminal_configs=(
    "command -v foot|.config/linux/foot/foot.ini|~/.config/foot/foot.ini|Foot"
    "command -v foot|.config/linux/foot/README.md|~/.config/foot/README.md|Foot README"
)

# Shell-stack configs (bar / notifications / launcher / lock) for the
# repo-managed Wayland chain. Only deployed on repo niri platforms; DMS
# machines keep their DMS-generated equivalents (DMS bar, notifications,
# spotlight launcher and lock screen).
linux_wayland_dir_configs=(
    "command -v mako|.config/linux/mako|~/.config/mako|Mako"
    "command -v fuzzel|.config/linux/fuzzel|~/.config/fuzzel|Fuzzel"
    "command -v swaylock|.config/linux/swaylock|~/.config/swaylock|Swaylock"
)

# Architecture and distro-specific configurations (awesome autostart only)
# Arch Linux x86_64
arch_x86_64_configs=(
    "command -v picom|.config/linux/picom/picom-arch_x64.conf|~/.config/picom.conf|picom configuration"
    "|.config/linux/x11/xsessionrc.d/cursor.2x|~/.xsessionrc.d/cursor|Cursor size (2x HiDPI)"
)

# Ubuntu aarch64 (ARM 64-bit)
ubuntu_aarch64_configs=(
    "command -v picom|.config/linux/picom/picom-arch_aarch64.conf|~/.config/picom.conf|picom configuration"
    "|.config/linux/x11/xsessionrc.d/cursor.2x|~/.xsessionrc.d/cursor|Cursor size (2x HiDPI)"
)

# Ubuntu amd64 (x86_64)
ubuntu_amd64_configs=(
    "command -v picom|.config/linux/picom/picom-ubuntu_x64.conf|~/.config/picom.conf|picom configuration"
    "|.config/linux/x11/xsessionrc.d/cursor.1x|~/.xsessionrc.d/cursor|Cursor size (standard DPI)"
)


# Configure Claude Code statusline
configure_claude_code_statusline() {
    if ! command -v claude >/dev/null 2>&1; then
        log_info "Claude Code not found, skipping Claude statusline configuration"
        return 0
    fi

    if ! command -v jq >/dev/null 2>&1; then
        log_warn "jq not found, skipping Claude statusline configuration"
        return 0
    fi

    local script_source="$cur_path/.config/shared/cc/statusline.sh"
    local script_target="$HOME/.config/cc/statusline.sh"
    local settings_dir="$HOME/.claude"
    local settings_file="$settings_dir/settings.json"
    local temp_file
    local statusline_command

    copy_config "$script_source" "$script_target" "Claude Code statusline script"
    chmod +x "$script_target"
    ensure_dir "$settings_dir"

    statusline_command="$script_target"
    temp_file=$(mktemp)
    register_temp "$temp_file"

    if [ -f "$settings_file" ]; then
        if ! jq --arg cmd "$statusline_command" '.statusLine = {type: "command", command: $cmd}' "$settings_file" > "$temp_file"; then
            rm -f "$temp_file"
            log_warn "Failed to update Claude Code settings.json, skipping Claude statusline configuration"
            return 0
        fi
    else
        if ! jq -n --arg cmd "$statusline_command" '{statusLine: {type: "command", command: $cmd}}' > "$temp_file"; then
            rm -f "$temp_file"
            log_warn "Failed to create Claude Code settings.json, skipping Claude statusline configuration"
            return 0
        fi
    fi

    if cmp -s "$temp_file" "$settings_file" 2>/dev/null; then
        rm -f "$temp_file"
        log_info "Claude Code statusline already configured"
        return 0
    fi

    if [ -f "$settings_file" ]; then
        local backup_path="$settings_file.backup.$timestamp"
        cp -p "$settings_file" "$backup_path"
        clean_old_backups "$settings_file"
        log_info "Backed up existing Claude Code settings to $(basename "$backup_path")"
    fi

    mv "$temp_file" "$settings_file"
    log_info "Configured Claude Code statusline"
}

# Main installation function
main() {
    local start_time=$(date +%s)
    # Check for required core dependencies. Branch-specific tools (git, jq,
    # cmp, chmod, sed, awk) are checked at their call sites; mapfile is a
    # bash builtin. Failing branch-specific commands degrade gracefully via
    # process_configs' error handling.
    check_dependencies find cp mv diff date dirname basename sort grep tail mktemp

    # Ensure the nvim submodule is initialized; an empty source dir would
    # otherwise clobber the user's existing ~/.config/nvim with nothing.
    if [ -f "$cur_path/.gitmodules" ] && command -v git >/dev/null 2>&1; then
        local _sub_status
        if _sub_status=$(git -C "$cur_path" submodule status .config/shared/nvim 2>/dev/null); then
            # Submodule line starts with '-' when not initialized.
            if [[ "$_sub_status" == -* ]]; then
                log_info "Initializing nvim submodule..."
                git -C "$cur_path" submodule update --init --recursive .config/shared/nvim ||
                    { log_error "Failed to initialize nvim submodule"; exit 1; }
            fi
        fi
        # Final guard: refuse to proceed if the submodule dir is still empty.
        if [ -d "$cur_path/.config/shared/nvim" ] && [ -z "$(ls -A "$cur_path/.config/shared/nvim" 2>/dev/null)" ]; then
            log_error "nvim submodule is empty. Run: git -C \"$cur_path\" submodule update --init --recursive .config/shared/nvim"
            exit 1
        fi
    fi

    log_info "Starting configuration installation (Copy Mode)..."
    log_info "Operating System: $os"
    log_info "Architecture: $arch"
    if [[ "$os" == "Linux" ]]; then
        log_info "Distribution: $distro"
    fi

    # Process shared configurations
    log_info "Processing shared configurations..."
    process_configs shared_configs

    # Check and install TPM (Tmux Plugin Manager)
    if command -v tmux >/dev/null 2>&1; then
        local tpm_dir="$HOME/.tmux/plugins/tpm"
        if [ ! -d "$tpm_dir" ]; then
            log_info "Installing TPM (Tmux Plugin Manager)"
            if command -v git >/dev/null 2>&1; then
                git clone https://github.com/tmux-plugins/tpm.git "$tpm_dir" || \
                    log_warn "Failed to clone TPM, please install it manually"
            else
                log_warn "git not found, cannot install TPM automatically"
            fi
        fi

        # Cloning TPM does not install the plugins from ~/.tmux.conf; only the
        # user can trigger that, from inside tmux.
        if [ -f "$tpm_dir/tpm" ] && tmux_plugins_missing; then
            log_warn "tmux plugins are not installed yet — start tmux and press C-a I (prefix + I) to install them"
            log_info "  Until then the Catppuccin theme and tmux-resurrect stay inactive (default status bar)."
        fi
    fi

    # Process directory configurations
    log_info "Processing directory configurations..."
    process_configs shared_dir_configs

    # Process Zsh file configurations
    log_info "Processing Zsh file configurations..."
    if command -v zsh >/dev/null 2>&1; then
        ensure_zdotdir
    fi
    process_configs zsh_files

    # Process .zshrc.pre only if grml-zsh is installed
    if [[ -f /etc/zsh/zshrc ]] && grep -q "grml" /etc/zsh/zshrc 2>/dev/null; then
        log_info "Detected grml-zsh, installing .zshrc.pre..."
        process_configs zshrc_pre_files
    else
        log_info "grml-zsh not detected, skipping .zshrc.pre"
    fi

    # Process OS-specific configurations
    if [[ "$os" == "Darwin" ]]; then
        log_info "Processing macOS configurations..."
        process_configs macos_configs

        # Check optional macOS dependencies. JankyBorders serves both WMs
        # (yabai 6.0+ dropped its built-in window border), but the brew install
        # path only exists on Homebrew machines — the hackintosh builds it from
        # source (see .config/macos/yabai/README.md) — so only hint when
        # AeroSpace is in use.
        if command -v aerospace &> /dev/null && ! command -v borders &> /dev/null; then
            log_warn "borders not found — install with: brew install felixkratz/formulae/borders"
        fi

        if [ -f "$cur_path/.config/macos/Brewfile" ]; then
            log_info "Brewfile found — run: brew bundle --file $cur_path/.config/macos/Brewfile"
        fi

        # macOS system defaults (run once)
        if [ -f "$cur_path/.config/macos/defaults.sh" ]; then
            log_info "Setting macOS system defaults..."
            "$BASH" "$cur_path/.config/macos/defaults.sh"
        fi
    elif [[ "$os" == "Linux" ]]; then
        log_info "Processing Linux configurations..."

        if [ -f "$cur_path/.config/linux/Brewfile" ]; then
            log_info "Linux Brewfile found — run: brew bundle --file $cur_path/.config/linux/Brewfile"
        fi

        process_configs linux_configs

        # GNOME 机器：把系统自带截图界面绑到 Super+S（快速设置让位）。
        if command -v gnome-shell >/dev/null 2>&1; then
            log_info "GNOME Shell found, applying GNOME screenshot keybinding..."
            apply_gnome_screenshot_keybinding ||
                log_warn "Failed to apply GNOME screenshot keybinding; continuing"
        fi

        # Foot is the Wayland default terminal beyond niri (Fedora/GNOME
        # included): deploy its config whenever `foot` exists. The per-entry
        # `command -v foot` guard inside process_config handles absence, and
        # DMS machines keep deploying it since DMS does not rewrite foot.ini.
        process_configs linux_wayland_terminal_configs

        # Wayland helper scripts, desktop entries, portal preferences and
        # XDG autostart overrides deploy on any niri machine — DMS-managed
        # ones included, since they wrap apps rather than the shell.
        if command -v niri >/dev/null 2>&1; then
            log_info "niri found, processing Wayland configurations..."
            # __HOME__ expansion for desktop entries happens inside
            # process_config (before copy_config), so it covers exactly the
            # managed targets and stays idempotent.
            process_configs linux_wayland_configs

            # DMS (DankMaterialShell) owns the niri config and the shell stack:
            # the repo only deploys its own fragment (muscle-memory binds plus
            # the DMS cheatsheet binding) and then wires it into the
            # DMS-managed config.kdl. dms-niri-setup is idempotent, backs up
            # config.kdl before edits and no-ops on non-DMS machines.
            if uses_dms_shell; then
                process_config "" ".config/linux/dms/niri-repo.kdl" "~/.config/niri/niri-repo.kdl" "DMS niri repo fragment" ||
                    log_warn "Failed to deploy DMS niri repo fragment; continuing"
                process_config "" ".config/linux/dms/settings.txt" "~/.config/dms/settings.txt" "DMS settings manifest" ||
                    log_warn "Failed to deploy DMS settings manifest; continuing"
                install_niri_outputs_for_platform ||
                    log_warn "Failed to deploy per-machine niri outputs; continuing"
                deploy_dms_service_drop_in ||
                    log_warn "Failed to deploy DMS service drop-in; continuing"
                deploy_dms_input_method_drop_in ||
                    log_warn "Failed to deploy DMS input-method drop-in; continuing"
                if [ "$(niri_platform_key 2>/dev/null)" = "fedora_x64" ]; then
                    deploy_fedora_proxy_environment ||
                        log_warn "Failed to deploy Fedora x64 proxy environment; continuing"
                fi
                log_info "DMS detected; wiring the repo fragment into the DMS-managed niri session"
                bash "$cur_path/.config/scripts/dms-niri-setup" ||
                    log_warn "dms-niri-setup failed; continuing with remaining configurations"
            fi
        else
            log_warn "niri not found, skipping niri and Wayland helper configurations"
        fi

        # Save AwesomeWM external dependencies before copying
        # (copy_config backs up the entire dir, which would overwrite freshly cloned deps)
        local awesome_external_deps=(collision)
        local -a awesome_deps=()
        local awesome_deps_save_dir=""
        local awesome_config_dir
        if command -v awesome >/dev/null 2>&1; then
            awesome_config_dir="$HOME/.config/awesome"
            if [ -d "$awesome_config_dir" ]; then
                # Create temp dir lazily (only when there's something to save).
                if command -v mktemp >/dev/null 2>&1; then
                    awesome_deps_save_dir=$(mktemp -d)
                else
                    awesome_deps_save_dir="/tmp/awesome_deps_$$"
                    mkdir -p "$awesome_deps_save_dir"
                fi
                register_temp "$awesome_deps_save_dir"
                local dep
                for dep in "${awesome_external_deps[@]}"; do
                    if [ -d "$awesome_config_dir/$dep" ]; then
                        log_info "Saving AwesomeWM dependency: $dep"
                        cp -a "$awesome_config_dir/$dep" "$awesome_deps_save_dir/$dep"
                        awesome_deps+=("$dep")
                    fi
                done
            fi
        fi

        # Process Linux directory configurations
        log_info "Processing Linux directory configurations..."
        process_configs linux_dir_configs

        if command -v niri >/dev/null 2>&1 && is_repo_niri_platform; then
            log_info "Processing Wayland directory configurations..."
            install_niri_config_for_platform
            process_configs linux_wayland_dir_configs
            install_waybar_config_for_platform
        elif command -v niri >/dev/null 2>&1; then
            log_info "DMS-managed or non-Ubuntu niri detected; keeping live niri, waybar, mako, fuzzel and swaylock configs"
        fi

        # Restore AwesomeWM external dependencies after copying
        if [ ${#awesome_deps[@]} -gt 0 ] && [ -d "$awesome_deps_save_dir" ]; then
            awesome_config_dir="$HOME/.config/awesome"
            local dep
            for dep in "${awesome_deps[@]}"; do
                if [ -d "$awesome_deps_save_dir/$dep" ]; then
                    log_info "Restoring AwesomeWM dependency: $dep"
                    cp -a "$awesome_deps_save_dir/$dep" "$awesome_config_dir/$dep"
                fi
            done
            rm -rf "$awesome_deps_save_dir"
        fi

        # Check and install Alacritty themes
        if command -v alacritty >/dev/null 2>&1; then
            local alacritty_config_dir="$HOME/.config/alacritty"
            local alacritty_themes_dir="$alacritty_config_dir/themes"

            if [ ! -d "$alacritty_themes_dir" ]; then
                log_info "Installing Alacritty themes"
                if command -v git >/dev/null 2>&1; then
                    # HTTPS for parity with TPM clone (no SSH key required).
                    git clone --depth 1 https://github.com/alacritty/alacritty-theme.git "$alacritty_themes_dir" || \
                        log_warn "Failed to clone alacritty-themes, please install it manually"
                else
                    log_warn "git not found, cannot install alacritty-themes automatically"
                fi
            fi
        fi

        # Process architecture and distro-specific configurations
        if [[ "${distro:-}" == "arch" ]]; then
            log_info "Processing Arch Linux configurations..."
            process_configs arch_x86_64_configs
        elif [[ "${distro:-}" == "ubuntu" ]]; then
            # Warn when the Ubuntu system package is missing, but do not install it automatically.
            if command -v dpkg >/dev/null 2>&1 && ! dpkg -l redshift 2>/dev/null | grep -q '^ii'; then
                log_warn "redshift is not installed; skipping redshift-dependent behavior"
            fi

            if [[ "${arch:-}" == "aarch64" ]]; then
                log_info "Processing Ubuntu ARM64 configurations..."
                process_configs ubuntu_aarch64_configs
            elif [[ "${arch:-}" == "x86_64" ]]; then
                log_info "Processing Ubuntu AMD64 configurations..."
                process_configs ubuntu_amd64_configs
            fi
        fi
    else
        log_warn "Unsupported operating system: $os"
    fi

    configure_claude_code_statusline

    local end_time=$(date +%s)
    local duration=$((end_time - start_time))
    if [ "$warn_count" -gt 0 ]; then
        log_warn "Installation completed with $warn_count warning(s); review the messages above"
    fi
    log_info "Installation completed in $duration seconds"
}

# install.sh needs Bash >= 4.3: process_configs uses a nameref (`local -n`)
# and clean_old_backups uses `mapfile`. macOS ships Bash 3.2 at /bin/bash, so a
# plain `./install.sh` dies before deploying anything with
# "local: -n: invalid option". When the running interpreter is too old, hand
# off to a modern Bash instead of failing; on Intel macOS with MacPorts that is
# /opt/local/bin/bash (`sudo port install bash`). DOTFILES_BASH overrides the
# lookup (also used by tests to stub the interpreter).
ensure_modern_bash() {
    [ "${BASH_VERSINFO[0]:-0}" -ge 4 ] && return 0

    local candidate modern_bash=""
    for candidate in "${DOTFILES_BASH:-}" /opt/local/bin/bash /usr/local/bin/bash /opt/homebrew/bin/bash; do
        [ -n "$candidate" ] || continue
        if [ -x "$candidate" ]; then
            modern_bash=$candidate
            break
        fi
    done

    if [ -n "$modern_bash" ]; then
        log_info "Bash ${BASH_VERSION} is too old; re-executing with $modern_bash"
        exec "$modern_bash" "$script_path" "$@"
    fi

    log_error "install.sh requires Bash >= 4.3, but found ${BASH_VERSION:-unknown}"
    log_error "Install a modern Bash and re-run, e.g. on Intel macOS:"
    log_error "  sudo port install bash"
    log_error "  /opt/local/bin/bash ./install.sh"
    exit 1
}

# Run main function
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    ensure_modern_bash "$@"
    main "$@"
fi
