#!/bin/sh
set -eu

REPO_ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$REPO_ROOT/tests/lib/assert.sh"
. "$REPO_ROOT/tests/lib/sandbox.sh"

INSTALL_FILE=$REPO_ROOT/install.sh

test_install_deploys_wayland_trial_files() {
    assert_not_contains 'is_wayland_session()' "$INSTALL_FILE"
    assert_not_contains 'XDG_SESSION_TYPE' "$INSTALL_FILE"
    assert_not_contains 'WAYLAND_DISPLAY' "$INSTALL_FILE"
    assert_contains 'script_dir=' "$INSTALL_FILE"
    assert_contains 'cur_path=$script_dir' "$INSTALL_FILE"
    assert_contains 'linux_wayland_configs=(' "$INSTALL_FILE"
    assert_contains 'linux_wayland_dir_configs=(' "$INSTALL_FILE"
    assert_contains '|.config/scripts/wayland-autostart|~/.config/scripts/wayland-autostart|Wayland autostart script' "$INSTALL_FILE"
    assert_contains '|.config/scripts/file-manager-wayland|~/.config/scripts/file-manager-wayland|Wayland file manager selector' "$INSTALL_FILE"
    assert_contains '|.config/scripts/dingtalk-wayland|~/.config/scripts/dingtalk-wayland|DingTalk troubleshooting script' "$INSTALL_FILE"
    assert_contains '|.config/scripts/oom-watch|~/.config/scripts/oom-watch|Memory/OOM watch script' "$INSTALL_FILE"
    assert_contains '|.config/scripts/terminal-wayland|~/.config/scripts/terminal-wayland|Wayland terminal script' "$INSTALL_FILE"
    assert_contains '|.config/scripts/launcher-wayland|~/.config/scripts/launcher-wayland|Wayland launcher script' "$INSTALL_FILE"
    assert_contains '|.config/scripts/lock-wayland|~/.config/scripts/lock-wayland|Wayland lock script' "$INSTALL_FILE"
    assert_contains '|.config/scripts/screenshot-wayland|~/.config/scripts/screenshot-wayland|Wayland screenshot script' "$INSTALL_FILE"
    # GNOME 截图直接用系统自带界面，只改键位，不再部署脚本。
    assert_contains 'apply_gnome_screenshot_keybinding()' "$INSTALL_FILE"
    assert_contains 'toggle-quick-settings "[]"' "$INSTALL_FILE"
    assert_contains "show-screenshot-ui \"['Print', '<Super>s']\"" "$INSTALL_FILE"
    assert_not_contains 'linux_gnome_configs' "$INSTALL_FILE"
    assert_not_contains 'screenshot-gnome' "$INSTALL_FILE"
    assert_contains '|.config/scripts/browser-wayland|~/.config/scripts/browser-wayland|Wayland browser script' "$INSTALL_FILE"
    assert_contains '|.config/scripts/trae-cn-wayland|~/.config/scripts/trae-cn-wayland|Wayland Trae CN script' "$INSTALL_FILE"
    assert_contains '|.config/scripts/obsidian-wayland|~/.config/scripts/obsidian-wayland|Wayland Obsidian script' "$INSTALL_FILE"
    assert_contains '|.config/scripts/chatgpt-wayland|~/.config/scripts/chatgpt-wayland|Wayland ChatGPT script' "$INSTALL_FILE"
    assert_not_contains 'waybar-system-tooltip' "$INSTALL_FILE"
    # backlight 用 waybar 内置模块，不再部署独立 watcher 脚本。
    assert_not_contains 'waybar-backlight' "$INSTALL_FILE"
    assert_contains '|.config/linux/desktop-entries/google-chrome.desktop|~/.local/share/applications/google-chrome.desktop|Google Chrome Wayland desktop entry' "$INSTALL_FILE"
    assert_contains '|.config/linux/desktop-entries/trae-cn.desktop|~/.local/share/applications/trae-cn.desktop|Trae CN Wayland desktop entry' "$INSTALL_FILE"
    assert_contains '|.config/linux/desktop-entries/obsidian.desktop|~/.local/share/applications/obsidian.desktop|Obsidian Wayland desktop entry' "$INSTALL_FILE"
    assert_contains '|.config/linux/desktop-entries/md.obsidian.Obsidian.desktop|~/.local/share/applications/md.obsidian.Obsidian.desktop|Hide system Obsidian desktop entry' "$INSTALL_FILE"
    assert_contains '|.config/linux/desktop-entries/chatgpt.desktop|~/.local/share/applications/chatgpt.desktop|ChatGPT Wayland desktop entry' "$INSTALL_FILE"
    assert_contains '|.config/linux/desktop-entries/com.alibabainc.dingtalk.desktop|~/.local/share/applications/com.alibabainc.dingtalk.desktop|DingTalk Wayland desktop entry' "$INSTALL_FILE"
    # install.sh substitutes the __HOME__ placeholder in desktop entries with $HOME at deploy time.
    assert_contains '//__HOME__/$HOME' "$INSTALL_FILE"
    assert_contains '|.config/scripts/wallpaper-wayland|~/.config/scripts/wallpaper-wayland|Wayland wallpaper script' "$INSTALL_FILE"
    assert_contains '|.config/scripts/wallpaper-wayland-next|~/.config/scripts/wallpaper-wayland-next|Wayland wallpaper switcher' "$INSTALL_FILE"
    assert_contains '|.config/linux/xdg-desktop-portal/niri-portals.conf|~/.local/share/xdg-desktop-portal/niri-portals.conf|niri desktop portal preferences' "$INSTALL_FILE"
    # XDG autostart 覆盖：Hidden=true 禁用 GNOME/X11 遗留 autostart（niri 会话）。
    assert_contains '|.config/linux/xdg-autostart/org.gnome.Evolution-alarm-notify.desktop|~/.config/autostart/org.gnome.Evolution-alarm-notify.desktop|XDG autostart override: evolution-alarm-notify' "$INSTALL_FILE"
    assert_contains '|.config/linux/xdg-autostart/nm-applet.desktop|~/.config/autostart/nm-applet.desktop|XDG autostart override: nm-applet' "$INSTALL_FILE"
    assert_contains '|.config/linux/xdg-autostart/print-applet.desktop|~/.config/autostart/print-applet.desktop|XDG autostart override: print-applet' "$INSTALL_FILE"
    assert_contains '|.config/linux/xdg-autostart/geoclue-demo-agent.desktop|~/.config/autostart/geoclue-demo-agent.desktop|XDG autostart override: geoclue-demo-agent' "$INSTALL_FILE"
    # Block 1 (scripts/entries/portal/overrides) deploys on any niri machine.
    # Foot config is independent of niri: deployed whenever `foot` exists.
    assert_contains 'if command -v niri >/dev/null 2>&1; then' "$INSTALL_FILE"
    # Block 2 (niri KDL/shell stack) only on repo niri platforms.
    assert_contains 'if command -v niri >/dev/null 2>&1 && is_repo_niri_platform; then' "$INSTALL_FILE"
    assert_contains 'install_niri_config_for_platform()' "$INSTALL_FILE"
    assert_contains 'niri_platform_key()' "$INSTALL_FILE"
    assert_contains 'is_repo_niri_platform()' "$INSTALL_FILE"
    assert_contains 'uses_dms_shell()' "$INSTALL_FILE"
    assert_contains 'command -v dms >/dev/null 2>&1' "$INSTALL_FILE"
    assert_contains 'linux_wayland_terminal_configs=(' "$INSTALL_FILE"
    assert_contains 'command -v foot|.config/linux/foot/foot.ini|~/.config/foot/foot.ini|Foot' "$INSTALL_FILE"
    assert_contains 'command -v foot|.config/linux/foot/README.md|~/.config/foot/README.md|Foot README' "$INSTALL_FILE"
    assert_contains 'DMS detected; skipping Alacritty configuration copy' "$INSTALL_FILE"
    assert_contains 'DMS detected; skipping niri configuration copy' "$INSTALL_FILE"
    assert_contains 'keeping live niri, waybar, mako, fuzzel and swaylock configs' "$INSTALL_FILE"
    # DMS 机器：部署仓库 niri 片段并接线（include 顺序 / 键位 / 钉钉规则）。
    assert_contains '|.config/scripts/dms-niri-setup|~/.config/scripts/dms-niri-setup|DMS niri setup script' "$INSTALL_FILE"
    assert_contains '.config/linux/dms/niri-repo.kdl' "$INSTALL_FILE"
    assert_contains '.config/linux/dms/settings.txt' "$INSTALL_FILE"
    assert_contains 'bash "$cur_path/.config/scripts/dms-niri-setup"' "$INSTALL_FILE"
    assert_contains "printf 'ubuntu_x64'" "$INSTALL_FILE"
    assert_contains "printf 'fedora_x64'" "$INSTALL_FILE"
    assert_contains 'is_opensuse()' "$INSTALL_FILE"
    assert_contains 'skipping Alacritty configuration copy' "$INSTALL_FILE"
    assert_contains 'skipping niri configuration copy' "$INSTALL_FILE"
    assert_contains 'source="$cur_path/.config/linux/niri/$platform/config.kdl"' "$INSTALL_FILE"
    assert_contains 'common_source="$cur_path/.config/linux/niri/common.kdl"' "$INSTALL_FILE"
    assert_contains 'outputs_source="$cur_path/.config/linux/niri/$platform/outputs.kdl"' "$INSTALL_FILE"
    assert_contains 'install_niri_outputs_for_platform' "$INSTALL_FILE"
    assert_contains 'copy_config "$common_source" "$target_dir/common.kdl" "niri common config"' "$INSTALL_FILE"
    assert_contains 'sed ' "$INSTALL_FILE"
    assert_contains 'include "common.kdl"' "$INSTALL_FILE"
    assert_not_contains 'command -v niri|.config/linux/niri|~/.config/niri|niri' "$INSTALL_FILE"
    assert_contains 'install_waybar_config_for_platform()' "$INSTALL_FILE"
    assert_contains '"$src_dir/config.aarch64"' "$INSTALL_FILE"
    assert_contains 'copy_config "$config_src" "$target_dir/config" "waybar config (${arch:-generic})"' "$INSTALL_FILE"
    assert_contains 'command -v mako|.config/linux/mako|~/.config/mako|Mako' "$INSTALL_FILE"
    assert_contains 'command -v fuzzel|.config/linux/fuzzel|~/.config/fuzzel|Fuzzel' "$INSTALL_FILE"
    assert_contains 'command -v swaylock|.config/linux/swaylock|~/.config/swaylock|Swaylock' "$INSTALL_FILE"
}

test_install_copies_wayland_files_when_niri_exists_outside_wayland_session() {
    tmpdir=$(mktemp -d)
    home_dir=$tmpdir/home
    bin_dir=$tmpdir/bin

    mkdir -p "$home_dir" "$bin_dir"
    prepare_install_path "$bin_dir"

    (
        cd "$tmpdir"
        PATH=$bin_dir HOME=$home_dir DOTFILES_OS=Linux DOTFILES_DISTRO=ubuntu DOTFILES_ARCH=x86_64 XDG_SESSION_TYPE=x11 WAYLAND_DISPLAY= \
            /bin/bash "$REPO_ROOT/install.sh" >/dev/null 2>&1
    ) || fail "install.sh should use its own directory and deploy niri outside Wayland"

    assert_file_exists "$home_dir/.config/scripts/wayland-autostart"
    assert_file_exists "$home_dir/.config/scripts/file-manager-wayland"
    assert_file_exists "$home_dir/.config/scripts/oom-watch"
    assert_executable "$home_dir/.config/scripts/oom-watch"
    assert_file_exists "$home_dir/.config/niri/config.kdl"

    rm -rf "$tmpdir"
}

test_install_copies_ubuntu_x64_niri_config() {
    tmpdir=$(mktemp -d)
    home_dir=$tmpdir/home
    bin_dir=$tmpdir/bin

    mkdir -p "$home_dir" "$bin_dir"
    prepare_install_path "$bin_dir"

    PATH=$bin_dir HOME=$home_dir DOTFILES_OS=Linux DOTFILES_DISTRO=ubuntu DOTFILES_ARCH=x86_64 XDG_SESSION_TYPE=wayland /bin/bash "$REPO_ROOT/install.sh" >/dev/null 2>&1 ||
        fail "install.sh should succeed in Wayland session"

    assert_file_exists "$home_dir/.config/scripts/wayland-autostart"
    assert_file_exists "$home_dir/.config/niri/config.kdl"
    assert_file_exists "$home_dir/.config/niri/common.kdl"
    assert_file_not_exists "$home_dir/.config/niri/README.md"
    assert_contains '// Platform: ubuntu_x64' "$home_dir/.config/niri/config.kdl"
    assert_contains 'include "common.kdl"' "$home_dir/.config/niri/config.kdl"
    assert_contains 'include "outputs.kdl"' "$home_dir/.config/niri/config.kdl"
    assert_not_contains 'include "../common.kdl"' "$home_dir/.config/niri/config.kdl"
    assert_file_exists "$home_dir/.config/niri/outputs.kdl"
    assert_contains 'output "DP-1" {' "$home_dir/.config/niri/outputs.kdl"
    assert_contains 'output "HDMI-A-2" {' "$home_dir/.config/niri/outputs.kdl"
    assert_contains 'scale 1.25' "$home_dir/.config/niri/outputs.kdl"
    assert_not_contains 'output "DP-1"' "$home_dir/.config/niri/config.kdl"

    # Desktop entries get the __HOME__ placeholder substituted with the real $HOME.
    assert_file_exists "$home_dir/.local/share/applications/google-chrome.desktop"
    assert_contains "Exec=$home_dir/.config/scripts/browser-wayland %U" "$home_dir/.local/share/applications/google-chrome.desktop"
    assert_not_contains '__HOME__' "$home_dir/.local/share/applications/google-chrome.desktop"
    assert_file_exists "$home_dir/.local/share/applications/com.alibabainc.dingtalk.desktop"
    assert_contains 'Exec=env GTK_IM_MODULE=fcitx /opt/apps/com.alibabainc.dingtalk/files/Elevator.sh %u' "$home_dir/.local/share/applications/com.alibabainc.dingtalk.desktop"

    # XDG autostart overrides are deployed with Hidden=true.
    for autostart_override in \
        org.gnome.Evolution-alarm-notify \
        nm-applet \
        print-applet \
        geoclue-demo-agent; do
        assert_file_exists "$home_dir/.config/autostart/$autostart_override.desktop"
        assert_contains 'Hidden=true' "$home_dir/.config/autostart/$autostart_override.desktop"
    done

    rm -rf "$tmpdir"
}

test_install_preserves_arch_niri_config() {
    tmpdir=$(mktemp -d)
    home_dir=$tmpdir/home
    bin_dir=$tmpdir/bin

    mkdir -p "$home_dir" "$bin_dir"
    prepare_install_path "$bin_dir"
    mkdir -p "$home_dir/.config/niri"
    printf 'include "arch-existing.kdl"\n' >"$home_dir/.config/niri/config.kdl"
    printf 'arch common configuration\n' >"$home_dir/.config/niri/common.kdl"

    PATH=$bin_dir HOME=$home_dir DOTFILES_OS=Linux DOTFILES_DISTRO=arch DOTFILES_ARCH=x86_64 XDG_SESSION_TYPE=wayland /bin/bash "$REPO_ROOT/install.sh" >/dev/null 2>&1 ||
        fail "install.sh should succeed on Arch x64 Wayland"

    assert_file_exists "$home_dir/.config/scripts/wayland-autostart"
    assert_contains 'include "arch-existing.kdl"' "$home_dir/.config/niri/config.kdl"
    assert_contains 'arch common configuration' "$home_dir/.config/niri/common.kdl"

    rm -rf "$tmpdir"
}

test_install_preserves_opensuse_dms_niri_and_alacritty_configs() {
    tmpdir=$(mktemp -d)
    home_dir=$tmpdir/home
    bin_dir=$tmpdir/bin

    mkdir -p "$home_dir" "$bin_dir"
    prepare_install_path "$bin_dir"
    mkdir -p "$home_dir/.config/niri" "$home_dir/.config/alacritty"
    printf 'include "dms/layout.kdl"\n' >"$home_dir/.config/niri/config.kdl"
    printf 'dms common configuration\n' >"$home_dir/.config/niri/common.kdl"
    printf '[general]\nimport = ["~/.config/alacritty/dank-theme.toml"]\n' >"$home_dir/.config/alacritty/alacritty.toml"
    printf 'dms keys configuration\n' >"$home_dir/.config/alacritty/keys.toml"
    printf 'dms window configuration\n' >"$home_dir/.config/alacritty/window.toml"

    PATH=$bin_dir HOME=$home_dir DOTFILES_OS=Linux DOTFILES_DISTRO=opensuse-tumbleweed DOTFILES_ARCH=x86_64 XDG_SESSION_TYPE=wayland /bin/bash "$REPO_ROOT/install.sh" >/dev/null 2>&1 ||
        fail "install.sh should succeed on openSUSE Tumbleweed x64"

    assert_file_exists "$home_dir/.config/scripts/wayland-autostart"
    assert_contains 'include "dms/layout.kdl"' "$home_dir/.config/niri/config.kdl"
    assert_contains 'dms common configuration' "$home_dir/.config/niri/common.kdl"
    assert_contains 'dank-theme.toml' "$home_dir/.config/alacritty/alacritty.toml"
    assert_contains 'dms keys configuration' "$home_dir/.config/alacritty/keys.toml"
    assert_contains 'dms window configuration' "$home_dir/.config/alacritty/window.toml"

    rm -rf "$tmpdir"
}

test_install_preserves_dms_configs_on_ubuntu_x64() {
    tmpdir=$(mktemp -d)
    home_dir=$tmpdir/home
    bin_dir=$tmpdir/bin
    output=$tmpdir/output.log

    mkdir -p "$home_dir" "$bin_dir"
    prepare_install_path "$bin_dir"
    # DMS plus the full shell-stack commands exist: deployment paths would
    # run if not gated, so any leak below fails the assertions.
    for fake in dms waybar foot mako fuzzel swaylock; do
        printf '#!/bin/sh\nexit 0\n' >"$bin_dir/$fake"
        chmod +x "$bin_dir/$fake"
    done

    mkdir -p "$home_dir/.config/niri" "$home_dir/.config/alacritty"
    printf 'include "dms/layout.kdl"\n' >"$home_dir/.config/niri/config.kdl"
    printf '[general]\nimport = ["~/.config/alacritty/dank-theme.toml"]\n' >"$home_dir/.config/alacritty/alacritty.toml"
    printf 'dms keys configuration\n' >"$home_dir/.config/alacritty/keys.toml"
    printf 'dms window configuration\n' >"$home_dir/.config/alacritty/window.toml"
    mkdir -p "$home_dir/.config/niri/dms"
    printf 'binds {\n    Mod+Shift+Slash { show-hotkey-overlay; }\n}\n' >"$home_dir/.config/niri/dms/binds-next.kdl"
    printf 'binds {\n    Mod+T { spawn "foot"; }\n}\n' >"$home_dir/.config/niri/dms/binds.kdl"
    printf 'output "DP-1" {\n    scale 2\n}\n' >"$home_dir/.config/niri/dms/outputs.kdl"
    printf 'include "dms/outputs.kdl"\n' >>"$home_dir/.config/niri/config.kdl"
    dms_outputs_before=$(cat "$home_dir/.config/niri/dms/outputs.kdl")
    # DMS drops an optional dank-colors.ini next to foot.ini; per-file foot
    # deployment must preserve it instead of replacing the whole directory.
    mkdir -p "$home_dir/.config/foot"
    printf 'DMS optional colors\n' >"$home_dir/.config/foot/dank-colors.ini"

    PATH=$bin_dir HOME=$home_dir DOTFILES_OS=Linux DOTFILES_DISTRO=ubuntu DOTFILES_ARCH=x86_64 XDG_SESSION_TYPE=wayland /bin/bash "$REPO_ROOT/install.sh" >"$output" 2>&1 ||
        fail "install.sh should succeed on Ubuntu x64 with DMS"

    # Helper scripts, desktop entries, portal prefs and autostart overrides
    # still deploy: they wrap apps, not the shell.
    assert_file_exists "$home_dir/.config/scripts/wayland-autostart"
    assert_file_exists "$home_dir/.config/scripts/terminal-wayland"
    assert_file_exists "$home_dir/.local/share/applications/google-chrome.desktop"
    assert_file_exists "$home_dir/.local/share/xdg-desktop-portal/niri-portals.conf"
    assert_file_exists "$home_dir/.config/autostart/nm-applet.desktop"
    # foot is deployed per-file: foot.ini lands while a third-party
    # dank-colors.ini in the same directory is preserved.
    assert_file_exists "$home_dir/.config/foot/foot.ini"
    assert_contains 'DMS optional colors' "$home_dir/.config/foot/dank-colors.ini"

    # DMS-managed desktop shell stack must be preserved.
    assert_contains 'include "dms/layout.kdl"' "$home_dir/.config/niri/config.kdl"
    assert_file_not_exists "$home_dir/.config/niri/common.kdl"
    assert_file_not_exists "$home_dir/.config/waybar/config"
    assert_file_not_exists "$home_dir/.config/mako/config"
    assert_file_not_exists "$home_dir/.config/fuzzel/fuzzel.ini"
    assert_file_not_exists "$home_dir/.config/swaylock/config"
    assert_contains 'dank-theme.toml' "$home_dir/.config/alacritty/alacritty.toml"
    assert_contains 'dms keys configuration' "$home_dir/.config/alacritty/keys.toml"
    assert_contains 'dms window configuration' "$home_dir/.config/alacritty/window.toml"

    # Skip messages name DMS. (The "skipping niri configuration copy" guard
    # lives inside install_niri_config_for_platform, which Block 2 never
    # invokes on a DMS machine; the elif message covers it here.)
    assert_contains 'DMS detected; skipping Alacritty configuration copy' "$output"
    assert_contains 'keeping live niri, waybar, mako, fuzzel and swaylock configs' "$output"
    # 仓库片段落地并接线：config.kdl 里仓库 include 排在 dms 片段之后。
    assert_contains 'wiring the repo fragment into the DMS-managed niri session' "$output"
    assert_file_exists "$home_dir/.config/niri/niri-repo.kdl"
    assert_file_exists "$home_dir/.config/dms/settings.txt"
    # 片段=纯键位：DMS 机器的会话服务由 DMS/niri-session/XDG autostart 负责。
    assert_not_matches '^[[:space:]]*spawn-sh-at-startup.*wayland-autostart' "$home_dir/.config/niri/niri-repo.kdl"
    assert_contains 'Mod+Tab' "$home_dir/.config/niri/niri-repo.kdl"
    assert_contains 'Mod+Shift+Slash' "$home_dir/.config/niri/niri-repo.kdl"
    assert_contains 'keybinds" "toggle" "niri' "$home_dir/.config/niri/niri-repo.kdl"
    assert_contains 'include "niri-repo.kdl"' "$home_dir/.config/niri/config.kdl"
    assert_order 'include "dms/binds-next.kdl"' 'include "dms/binds.kdl"' "$home_dir/.config/niri/config.kdl"
    assert_order 'include "dms/layout.kdl"' 'include "niri-repo.kdl"' "$home_dir/.config/niri/config.kdl"
    # DMS 接线也使用方案 B：仓库 outputs.kdl 是权威屏幕配置，
    # dms-niri-setup 会把它排在所有 dms/*.kdl 之前；不覆盖 DMS 的 config.kdl
    # 其它内容，也不修改 dms/outputs.kdl。
    assert_file_exists "$home_dir/.config/niri/outputs.kdl"
    assert_contains 'output "DP-1" {' "$home_dir/.config/niri/outputs.kdl"
    assert_contains 'include "outputs.kdl"' "$home_dir/.config/niri/config.kdl"
    assert_order 'include "outputs.kdl"' 'include "dms/layout.kdl"' "$home_dir/.config/niri/config.kdl"
    assert_order 'include "outputs.kdl"' 'include "dms/outputs.kdl"' "$home_dir/.config/niri/config.kdl"
    assert_order 'include "dms/outputs.kdl"' 'include "niri-repo.kdl"' "$home_dir/.config/niri/config.kdl"
    assert_equals "$dms_outputs_before" "$(cat "$home_dir/.config/niri/dms/outputs.kdl")"
    assert_not_contains 'output "eDP-1"' "$home_dir/.config/niri/outputs.kdl"

    rm -rf "$tmpdir"
}

test_install_deploys_fedora_outputs_on_dms() {
    tmpdir=$(mktemp -d)
    home_dir=$tmpdir/home
    bin_dir=$tmpdir/bin
    output=$tmpdir/output.log

    mkdir -p "$home_dir" "$bin_dir"
    prepare_install_path "$bin_dir"
    for fake in dms waybar foot; do
        printf '#!/bin/sh\nexit 0\n' >"$bin_dir/$fake"
        chmod +x "$bin_dir/$fake"
    done

    mkdir -p "$home_dir/.config/niri/dms"
    printf 'include "dms/layout.kdl"\n' >"$home_dir/.config/niri/config.kdl"
    printf 'output "DP-3" {\n    scale 2\n}\n' >"$home_dir/.config/niri/dms/outputs.kdl"

    PATH=$bin_dir HOME=$home_dir DOTFILES_OS=Linux DOTFILES_DISTRO=fedora DOTFILES_ARCH=x86_64 XDG_SESSION_TYPE=wayland /bin/bash "$REPO_ROOT/install.sh" >"$output" 2>&1 ||
        fail "install.sh should succeed on Fedora x64 with DMS"

    assert_contains 'output "DP-3" {' "$home_dir/.config/niri/outputs.kdl"
    assert_contains 'mode "3840x2160@59.997"' "$home_dir/.config/niri/outputs.kdl"
    assert_contains 'scale 2' "$home_dir/.config/niri/outputs.kdl"
    assert_contains 'scale 2' "$home_dir/.config/niri/dms/outputs.kdl"
    assert_file_not_exists "$home_dir/.config/niri/common.kdl"
    assert_contains 'include "dms/layout.kdl"' "$home_dir/.config/niri/config.kdl"

    rm -rf "$tmpdir"
}

test_install_deploys_dms_service_gnome_identity_on_dms() {
    tmpdir=$(mktemp -d)
    home_dir=$tmpdir/home
    bin_dir=$tmpdir/bin
    output=$tmpdir/output.log

    mkdir -p "$home_dir" "$bin_dir"
    prepare_install_path "$bin_dir"
    for fake in dms waybar foot; do
        printf '#!/bin/sh\nexit 0\n' >"$bin_dir/$fake"
        chmod +x "$bin_dir/$fake"
    done

    PATH=$bin_dir HOME=$home_dir DOTFILES_OS=Linux DOTFILES_DISTRO=ubuntu DOTFILES_ARCH=x86_64 XDG_SESSION_TYPE=wayland /bin/bash "$REPO_ROOT/install.sh" >"$output" 2>&1 ||
        fail "install.sh should succeed on Ubuntu x64 with DMS"

    assert_contains 'XDG_CURRENT_DESKTOP=niri:GNOME' "$home_dir/.config/systemd/user/dms.service.d/override.conf"
    drop_in=$home_dir/.config/systemd/user/niri.service.d/10-input-method.conf
    assert_contains 'UnsetEnvironment=GTK_IM_MODULE QT_IM_MODULE' "$drop_in"
    assert_contains 'ExecStartPre=/usr/bin/systemctl --user unset-environment GTK_IM_MODULE QT_IM_MODULE' "$drop_in"

    rm -rf "$tmpdir"
}

test_install_skips_dms_service_drop_in_without_dms() {
    tmpdir=$(mktemp -d)
    home_dir=$tmpdir/home
    bin_dir=$tmpdir/bin
    output=$tmpdir/output.log

    mkdir -p "$home_dir" "$bin_dir"
    prepare_install_path "$bin_dir"
    for fake in waybar foot; do
        printf '#!/bin/sh\nexit 0\n' >"$bin_dir/$fake"
        chmod +x "$bin_dir/$fake"
    done

    PATH=$bin_dir HOME=$home_dir DOTFILES_OS=Linux DOTFILES_DISTRO=fedora DOTFILES_ARCH=x86_64 XDG_SESSION_TYPE=wayland /bin/bash "$REPO_ROOT/install.sh" >"$output" 2>&1 ||
        fail "install.sh should succeed without DMS"

    assert_file_not_exists "$home_dir/.config/systemd/user/dms.service.d/override.conf"
    assert_file_not_exists "$home_dir/.config/systemd/user/niri.service.d/10-input-method.conf"

    rm -rf "$tmpdir"
}

test_install_deploys_proxy_environment_on_fedora_x64() {
    tmpdir=$(mktemp -d)
    home_dir=$tmpdir/home
    bin_dir=$tmpdir/bin
    output=$tmpdir/output.log

    mkdir -p "$home_dir" "$bin_dir"
    prepare_install_path "$bin_dir"
    for fake in dms waybar foot; do
        printf '#!/bin/sh\nexit 0\n' >"$bin_dir/$fake"
        chmod +x "$bin_dir/$fake"
    done

    mkdir -p "$home_dir/.config/dotfiles"
    printf 'PROXY_HOST=10.0.0.5\nPROXY_PORT=7890\nSOCKS_PORT=7891\n' >"$home_dir/.config/dotfiles/proxy_env"

    PATH=$bin_dir HOME=$home_dir DOTFILES_OS=Linux DOTFILES_DISTRO=fedora DOTFILES_ARCH=x86_64 XDG_SESSION_TYPE=wayland /bin/bash "$REPO_ROOT/install.sh" >"$output" 2>&1 ||
        fail "install.sh should succeed on Fedora x64"

    assert_contains 'https_proxy=http://10.0.0.5:7890' "$home_dir/.config/environment.d/proxy.conf"
    assert_contains 'all_proxy=socks://10.0.0.5:7891' "$home_dir/.config/environment.d/proxy.conf"
    assert_not_contains '__PROXY' "$home_dir/.config/environment.d/proxy.conf"

    rm -rf "$tmpdir"
}

test_install_skips_proxy_environment_on_other_platforms() {
    tmpdir=$(mktemp -d)
    home_dir=$tmpdir/home
    bin_dir=$tmpdir/bin
    output=$tmpdir/output.log

    mkdir -p "$home_dir" "$bin_dir"
    prepare_install_path "$bin_dir"
    for fake in dms waybar foot; do
        printf '#!/bin/sh\nexit 0\n' >"$bin_dir/$fake"
        chmod +x "$bin_dir/$fake"
    done

    PATH=$bin_dir HOME=$home_dir DOTFILES_OS=Linux DOTFILES_DISTRO=ubuntu DOTFILES_ARCH=x86_64 XDG_SESSION_TYPE=wayland /bin/bash "$REPO_ROOT/install.sh" >"$output" 2>&1 ||
        fail "install.sh should succeed on Ubuntu x64"

    assert_file_not_exists "$home_dir/.config/environment.d/proxy.conf"

    rm -rf "$tmpdir"
}

install_extra_cmds="cmp"

test_install_restarts_dms_only_when_drop_in_changes() {
    tmpdir=$(mktemp -d)
    home_dir=$tmpdir/home
    bin_dir=$tmpdir/bin
    calls=$tmpdir/systemctl.calls

    mkdir -p "$home_dir" "$bin_dir"
    prepare_install_path "$bin_dir" "install_extra_cmds"
    for fake in dms waybar foot; do
        printf '#!/bin/sh\nexit 0\n' >"$bin_dir/$fake"
        chmod +x "$bin_dir/$fake"
    done
    printf '#!/bin/sh\necho "$*" >>"%s"\nexit 0\n' "$calls" >"$bin_dir/systemctl"
    chmod +x "$bin_dir/systemctl"

    run_install() {
        PATH=$bin_dir HOME=$home_dir DOTFILES_OS=Linux DOTFILES_DISTRO=ubuntu DOTFILES_ARCH=x86_64 XDG_SESSION_TYPE=wayland /bin/bash "$REPO_ROOT/install.sh" >/dev/null 2>&1 ||
            fail "install.sh should succeed"
    }

    run_install
    assert_contains '--user restart dms' "$calls"

    : >"$calls"
    run_install
    if [ -s "$calls" ]; then
        fail "second install with unchanged drop-in should not restart dms"
    fi

    rm -rf "$tmpdir"
}

test_install_input_method_drop_in_reload_and_recovery() {
    tmpdir=$(mktemp -d)
    home_dir=$tmpdir/home
    bin_dir=$tmpdir/bin
    calls=$tmpdir/systemctl.calls
    output=$tmpdir/output.log

    mkdir -p "$home_dir" "$bin_dir"
    prepare_install_path "$bin_dir" "install_extra_cmds"
    printf '#!/bin/sh\nexit 0\n' >"$bin_dir/dms"
    chmod +x "$bin_dir/dms"
    printf '#!/bin/sh\necho "$*" >>"%s"\nexit "${TEST_SYSTEMCTL_EXIT:-0}"\n' "$calls" >"$bin_dir/systemctl"
    chmod +x "$bin_dir/systemctl"

    run_input_method_install() {
        PATH=$bin_dir HOME=$home_dir DOTFILES_OS=Linux DOTFILES_DISTRO=ubuntu DOTFILES_ARCH=x86_64 \
            TEST_SYSTEMCTL_EXIT=${1:-0} /bin/bash "$REPO_ROOT/install.sh" >"$output" 2>&1 ||
            fail "install.sh should continue after a reload failure"
    }

    run_input_method_install
    drop_in=$home_dir/.config/systemd/user/niri.service.d/10-input-method.conf
    # Keep the DMS identity drop-in unchanged; only the input-method file differs.
    printf '\n# stale input-method drop-in\n' >>"$drop_in"
    : >"$calls"
    run_input_method_install
    IFS= read -r actual_calls <"$calls"
    assert_equals '--user daemon-reload' "$actual_calls"
    assert_equals 1 "$(wc -l <"$calls" | tr -d ' ')"
    assert_contains 'Input-method cleanup applies on next niri login' "$output"

    printf '\n# stale input-method drop-in\n' >>"$drop_in"
    : >"$calls"
    run_input_method_install 1
    IFS= read -r actual_calls <"$calls"
    assert_equals '--user daemon-reload' "$actual_calls"
    assert_equals 1 "$(wc -l <"$calls" | tr -d ' ')"
    assert_contains 'Input-method drop-in was copied, but daemon-reload failed' "$output"
    assert_contains 'systemctl --user daemon-reload' "$output"
    assert_contains 'Rerunning install.sh with an unchanged drop-in will not retry the reload' "$output"
    assert_not_contains 'Input-method cleanup applies on next niri login' "$output"

    # The documented recovery reloads units only; the next install stays a no-op.
    : >"$calls"
    PATH=$bin_dir HOME=$home_dir "$bin_dir/systemctl" --user daemon-reload ||
        fail "manual recovery should succeed"
    IFS= read -r actual_calls <"$calls"
    assert_equals '--user daemon-reload' "$actual_calls"
    : >"$calls"
    run_input_method_install
    [ ! -s "$calls" ] || fail "unchanged drop-ins should not reload or restart services"

    rm -rf "$tmpdir"
}

test_install_skips_proxy_environment_without_proxy_env_file() {
    tmpdir=$(mktemp -d)
    home_dir=$tmpdir/home
    bin_dir=$tmpdir/bin
    output=$tmpdir/output.log

    mkdir -p "$home_dir" "$bin_dir"
    prepare_install_path "$bin_dir"
    for fake in dms waybar foot; do
        printf '#!/bin/sh\nexit 0\n' >"$bin_dir/$fake"
        chmod +x "$bin_dir/$fake"
    done

    PATH=$bin_dir HOME=$home_dir DOTFILES_OS=Linux DOTFILES_DISTRO=fedora DOTFILES_ARCH=x86_64 XDG_SESSION_TYPE=wayland /bin/bash "$REPO_ROOT/install.sh" >"$output" 2>&1 ||
        fail "install.sh should succeed without proxy_env"

    assert_file_not_exists "$home_dir/.config/environment.d/proxy.conf"
    assert_contains 'proxy_env' "$output"

    rm -rf "$tmpdir"
}

test_install_rejects_non_numeric_proxy_port() {
    tmpdir=$(mktemp -d)
    home_dir=$tmpdir/home
    bin_dir=$tmpdir/bin
    output=$tmpdir/output.log

    mkdir -p "$home_dir" "$bin_dir"
    prepare_install_path "$bin_dir"
    for fake in dms waybar foot; do
        printf '#!/bin/sh\nexit 0\n' >"$bin_dir/$fake"
        chmod +x "$bin_dir/$fake"
    done
    mkdir -p "$home_dir/.config/dotfiles"
    printf 'PROXY_HOST=10.0.0.5\nPROXY_PORT=abc\n' >"$home_dir/.config/dotfiles/proxy_env"

    PATH=$bin_dir HOME=$home_dir DOTFILES_OS=Linux DOTFILES_DISTRO=fedora DOTFILES_ARCH=x86_64 XDG_SESSION_TYPE=wayland /bin/bash "$REPO_ROOT/install.sh" >"$output" 2>&1 ||
        fail "install.sh should succeed with an invalid proxy port"

    assert_file_not_exists "$home_dir/.config/environment.d/proxy.conf"
    assert_contains 'PROXY_PORT' "$output"

    rm -rf "$tmpdir"
}

test_proxy_env_template_has_no_unrendered_placeholders_after_install() {
    tmpdir=$(mktemp -d)
    home_dir=$tmpdir/home
    bin_dir=$tmpdir/bin
    output=$tmpdir/output.log

    mkdir -p "$home_dir" "$bin_dir"
    prepare_install_path "$bin_dir"
    for fake in dms waybar foot; do
        printf '#!/bin/sh\nexit 0\n' >"$bin_dir/$fake"
        chmod +x "$bin_dir/$fake"
    done
    mkdir -p "$home_dir/.config/dotfiles"
    printf 'PROXY_HOST=10.0.0.5\n' >"$home_dir/.config/dotfiles/proxy_env"

    PATH=$bin_dir HOME=$home_dir DOTFILES_OS=Linux DOTFILES_DISTRO=fedora DOTFILES_ARCH=x86_64 XDG_SESSION_TYPE=wayland /bin/bash "$REPO_ROOT/install.sh" >"$output" 2>&1 ||
        fail "install.sh should succeed with only PROXY_HOST"

    assert_contains 'http_proxy=http://10.0.0.5:7890' "$home_dir/.config/environment.d/proxy.conf"
    assert_contains 'all_proxy=socks://10.0.0.5:7891' "$home_dir/.config/environment.d/proxy.conf"
    assert_not_contains '__PROXY_' "$home_dir/.config/environment.d/proxy.conf"

    rm -rf "$tmpdir"
}

test_install_summarizes_warnings_at_end() {
    tmpdir=$(mktemp -d)
    home_dir=$tmpdir/home
    bin_dir=$tmpdir/bin
    output=$tmpdir/output.log

    mkdir -p "$home_dir" "$bin_dir"
    prepare_install_path "$bin_dir"
    for fake in dms waybar foot; do
        printf '#!/bin/sh\nexit 0\n' >"$bin_dir/$fake"
        chmod +x "$bin_dir/$fake"
    done

    PATH=$bin_dir HOME=$home_dir DOTFILES_OS=Linux DOTFILES_DISTRO=fedora DOTFILES_ARCH=x86_64 XDG_SESSION_TYPE=wayland /bin/bash "$REPO_ROOT/install.sh" >"$output" 2>&1 ||
        fail "install.sh should succeed without proxy_env"

    assert_contains 'Installation completed with' "$output"
    assert_contains 'warning(s)' "$output"

    rm -rf "$tmpdir"
}

test_install_applies_gnome_proxy_settings_from_proxy_env() {
    tmpdir=$(mktemp -d)
    home_dir=$tmpdir/home
    bin_dir=$tmpdir/bin
    output=$tmpdir/output.log
    calls=$tmpdir/gsettings.calls

    mkdir -p "$home_dir" "$bin_dir"
    prepare_install_path "$bin_dir"
    for fake in dms waybar foot; do
        printf '#!/bin/sh\nexit 0\n' >"$bin_dir/$fake"
        chmod +x "$bin_dir/$fake"
    done
    printf '#!/bin/sh\necho "$*" >>"%s"\nexit 0\n' "$calls" >"$bin_dir/gsettings"
    chmod +x "$bin_dir/gsettings"
    mkdir -p "$home_dir/.config/dotfiles"
    printf 'PROXY_HOST=10.0.0.5\nPROXY_PORT=7890\n' >"$home_dir/.config/dotfiles/proxy_env"

    PATH=$bin_dir HOME=$home_dir DOTFILES_OS=Linux DOTFILES_DISTRO=fedora DOTFILES_ARCH=x86_64 XDG_SESSION_TYPE=wayland /bin/bash "$REPO_ROOT/install.sh" >"$output" 2>&1 ||
        fail "install.sh should succeed with gsettings available"

    assert_contains 'set org.gnome.system.proxy mode manual' "$calls"
    assert_contains 'set org.gnome.system.proxy.http host 10.0.0.5' "$calls"
    assert_contains 'set org.gnome.system.proxy.http port 7890' "$calls"
    assert_contains 'set org.gnome.system.proxy.https host 10.0.0.5' "$calls"
    assert_contains 'set org.gnome.system.proxy.https port 7890' "$calls"
    assert_contains "set org.gnome.system.proxy ignore-hosts ['localhost', '127.0.0.1', '::1']" "$calls"

    rm -rf "$tmpdir"
}

test_install_skips_gnome_proxy_without_proxy_env_file() {
    tmpdir=$(mktemp -d)
    home_dir=$tmpdir/home
    bin_dir=$tmpdir/bin
    output=$tmpdir/output.log
    calls=$tmpdir/gsettings.calls

    mkdir -p "$home_dir" "$bin_dir"
    prepare_install_path "$bin_dir"
    for fake in dms waybar foot; do
        printf '#!/bin/sh\nexit 0\n' >"$bin_dir/$fake"
        chmod +x "$bin_dir/$fake"
    done
    printf '#!/bin/sh\necho "$*" >>"%s"\nexit 0\n' "$calls" >"$bin_dir/gsettings"
    chmod +x "$bin_dir/gsettings"

    PATH=$bin_dir HOME=$home_dir DOTFILES_OS=Linux DOTFILES_DISTRO=fedora DOTFILES_ARCH=x86_64 XDG_SESSION_TYPE=wayland /bin/bash "$REPO_ROOT/install.sh" >"$output" 2>&1 ||
        fail "install.sh should succeed without proxy_env"

    assert_file_not_exists "$calls"

    rm -rf "$tmpdir"
}

test_install_binds_gnome_screenshot_and_frees_super_s() {
    tmpdir=$(mktemp -d)
    home_dir=$tmpdir/home
    bin_dir=$tmpdir/bin
    calls=$tmpdir/gsettings.calls
    output=$tmpdir/output.log

    mkdir -p "$home_dir" "$bin_dir"
    prepare_install_path "$bin_dir"
    printf '#!/bin/sh\nexit 0\n' >"$bin_dir/gnome-shell"
    chmod +x "$bin_dir/gnome-shell"
    cat >"$bin_dir/gsettings" <<EOF
#!/bin/sh
printf '%s\n' "\$*" >>"$calls"
exit 0
EOF
    chmod +x "$bin_dir/gsettings"

    PATH=$bin_dir HOME=$home_dir DOTFILES_OS=Linux DOTFILES_DISTRO=ubuntu DOTFILES_ARCH=aarch64 \
        XDG_CURRENT_DESKTOP=ubuntu:GNOME /bin/bash "$REPO_ROOT/install.sh" >"$output" 2>&1 ||
        fail "install.sh should succeed on a GNOME session"

    # Super+S 本来就属于快速设置，绑定截图前必须先解绑。
    assert_contains 'set org.gnome.shell.keybindings toggle-quick-settings []' "$calls"
    # 直接绑系统自带截图界面，保留默认的 Print。
    assert_contains "set org.gnome.shell.keybindings show-screenshot-ui ['Print', '<Super>s']" "$calls"
    # 不应再注册 media-keys 自定义快捷键或部署截图脚本。
    assert_not_contains 'custom-keybindings' "$calls"
    assert_file_not_exists "$home_dir/.config/scripts/screenshot-gnome"

    rm -rf "$tmpdir"
}

test_install_skips_gnome_screenshot_outside_gnome_session() {
    tmpdir=$(mktemp -d)
    home_dir=$tmpdir/home
    bin_dir=$tmpdir/bin
    calls=$tmpdir/gsettings.calls
    output=$tmpdir/output.log

    mkdir -p "$home_dir" "$bin_dir"
    prepare_install_path "$bin_dir"
    printf '#!/bin/sh\nexit 0\n' >"$bin_dir/gnome-shell"
    chmod +x "$bin_dir/gnome-shell"
    printf '#!/bin/sh\necho "$*" >>"%s"\nexit 0\n' "$calls" >"$bin_dir/gsettings"
    chmod +x "$bin_dir/gsettings"

    # niri/X11 会话不该动 GNOME 的键位。
    PATH=$bin_dir HOME=$home_dir DOTFILES_OS=Linux DOTFILES_DISTRO=ubuntu DOTFILES_ARCH=aarch64 \
        XDG_CURRENT_DESKTOP=niri /bin/bash "$REPO_ROOT/install.sh" >"$output" 2>&1 ||
        fail "install.sh should succeed outside a GNOME session"

    assert_file_not_exists "$calls"

    # DMS + niri 会话为了 Chrome 代理探测把 XDG_CURRENT_DESKTOP 设为 niri:GNOME，
    # 它不是真正的 GNOME 会话，也不应该触发 GNOME 截图键位写入。
    PATH=$bin_dir HOME=$home_dir DOTFILES_OS=Linux DOTFILES_DISTRO=ubuntu DOTFILES_ARCH=x86_64 \
        XDG_CURRENT_DESKTOP=niri:GNOME /bin/bash "$REPO_ROOT/install.sh" >"$output" 2>&1 ||
        fail "install.sh should succeed on a DMS niri:GNOME session"

    assert_file_not_exists "$calls"

    rm -rf "$tmpdir"
}

test_install_keeps_live_niri_config_for_unmapped_platform() {
    tmpdir=$(mktemp -d)
    home_dir=$tmpdir/home
    bin_dir=$tmpdir/bin

    mkdir -p "$home_dir" "$bin_dir"
    prepare_install_path "$bin_dir"
    mkdir -p "$home_dir/.config/niri"
    printf 'include "existing-output.kdl"\n' >"$home_dir/.config/niri/config.kdl"

    PATH=$bin_dir HOME=$home_dir DOTFILES_OS=Linux DOTFILES_DISTRO=fedora DOTFILES_ARCH=x86_64 XDG_SESSION_TYPE=wayland /bin/bash "$REPO_ROOT/install.sh" >/dev/null 2>&1 ||
        fail "install.sh should keep the live niri config for an unmapped platform"

    assert_file_exists "$home_dir/.config/scripts/wayland-autostart"
    assert_file_exists "$home_dir/.config/niri/config.kdl"
    assert_contains 'include "existing-output.kdl"' "$home_dir/.config/niri/config.kdl"
    assert_file_not_exists "$home_dir/.config/niri/common.kdl"

    rm -rf "$tmpdir"
}

test_install_desktop_entries_are_idempotent() {
    tmpdir=$(mktemp -d)
    home_dir=$tmpdir/home
    bin_dir=$tmpdir/bin

    mkdir -p "$home_dir" "$bin_dir"
    prepare_install_path "$bin_dir"

    run=1
    while [ "$run" -le 2 ]; do
        PATH=$bin_dir HOME=$home_dir DOTFILES_OS=Linux DOTFILES_DISTRO=ubuntu DOTFILES_ARCH=x86_64 XDG_SESSION_TYPE=wayland \
            /bin/bash "$REPO_ROOT/install.sh" >/dev/null 2>&1 ||
            fail "install.sh run $run should succeed"
        run=$((run + 1))
    done

    app_dir=$home_dir/.local/share/applications
    assert_file_exists "$app_dir/google-chrome.desktop"
    assert_contains "Exec=$home_dir/.config/scripts/browser-wayland %U" "$app_dir/google-chrome.desktop"
    assert_not_contains '__HOME__' "$app_dir/google-chrome.desktop"

    # Re-running must not treat the substituted target as changed: the
    # placeholder is expanded before copy_config, so its identical-target
    # short-circuit applies and no backup/rewrite churn is created.
    [ -z "$(find "$app_dir" -maxdepth 1 -name '*.backup.*' 2>/dev/null)" ] ||
        fail "re-running install.sh must not back up unchanged desktop entries"

    # The placeholder substitution must preserve the final newline.
    last_byte=$(tail -c 1 "$app_dir/google-chrome.desktop" | od -An -tu1 | tr -d ' \n')
    assert_equals 10 "$last_byte"

    rm -rf "$tmpdir"
}

test_install_preserves_unmanaged_desktop_entries() {
    tmpdir=$(mktemp -d)
    home_dir=$tmpdir/home
    bin_dir=$tmpdir/bin

    mkdir -p "$home_dir/.local/share/applications" "$bin_dir"
    prepare_install_path "$bin_dir"
    printf 'Exec=__HOME__/third-party-binary\n' >"$home_dir/.local/share/applications/third-party.desktop"

    PATH=$bin_dir HOME=$home_dir DOTFILES_OS=Linux DOTFILES_DISTRO=ubuntu DOTFILES_ARCH=x86_64 XDG_SESSION_TYPE=wayland \
        /bin/bash "$REPO_ROOT/install.sh" >/dev/null 2>&1 ||
        fail "install.sh should succeed with an unmanaged desktop entry present"

    # Only repo-managed entries get the placeholder expanded; unrelated files
    # under ~/.local/share/applications must be left untouched.
    assert_contains '__HOME__' "$home_dir/.local/share/applications/third-party.desktop"

    rm -rf "$tmpdir"
}

test_install_skips_niri_and_wayland_files_when_niri_is_missing() {
    tmpdir=$(mktemp -d)
    home_dir=$tmpdir/home
    bin_dir=$tmpdir/bin
    output=$tmpdir/output.log

    mkdir -p "$home_dir" "$bin_dir"
    prepare_install_path "$bin_dir"
    rm -f "$bin_dir/niri"

    PATH=$bin_dir HOME=$home_dir DOTFILES_OS=Linux DOTFILES_DISTRO=ubuntu DOTFILES_ARCH=x86_64 \
        /bin/bash "$REPO_ROOT/install.sh" >"$output" 2>&1 ||
        fail "install.sh should succeed when niri is missing"

    assert_file_not_exists "$home_dir/.config/niri/config.kdl"
    assert_file_not_exists "$home_dir/.config/scripts/wayland-autostart"
    assert_contains 'niri not found' "$output"

    rm -rf "$tmpdir"
}

test_install_deploys_foot_config_without_niri() {
    tmpdir=$(mktemp -d)
    home_dir=$tmpdir/home
    bin_dir=$tmpdir/bin
    output=$tmpdir/output.log

    mkdir -p "$home_dir" "$bin_dir"
    prepare_install_path "$bin_dir"
    rm -f "$bin_dir/niri"
    # Foot is the Wayland default terminal beyond niri (e.g. Fedora GNOME):
    # its config must deploy on any machine with foot installed.
    printf '#!/bin/sh\nexit 0\n' >"$bin_dir/foot"
    chmod +x "$bin_dir/foot"

    PATH=$bin_dir HOME=$home_dir DOTFILES_OS=Linux DOTFILES_DISTRO=fedora DOTFILES_ARCH=x86_64 \
        /bin/bash "$REPO_ROOT/install.sh" >"$output" 2>&1 ||
        fail "install.sh should deploy foot config without niri"

    assert_file_exists "$home_dir/.config/foot/foot.ini"
    assert_file_exists "$home_dir/.config/foot/README.md"
    # niri-only Wayland helper files stay gated on niri.
    assert_file_not_exists "$home_dir/.config/niri/config.kdl"
    assert_file_not_exists "$home_dir/.config/scripts/wayland-autostart"
    assert_contains 'niri not found' "$output"

    rm -rf "$tmpdir"
}

test_install_deploys_wayland_trial_files
test_install_copies_wayland_files_when_niri_exists_outside_wayland_session
test_install_copies_ubuntu_x64_niri_config
test_install_preserves_arch_niri_config
test_install_preserves_opensuse_dms_niri_and_alacritty_configs
test_install_preserves_dms_configs_on_ubuntu_x64
test_install_deploys_fedora_outputs_on_dms
test_install_deploys_dms_service_gnome_identity_on_dms
test_install_skips_dms_service_drop_in_without_dms
test_install_deploys_proxy_environment_on_fedora_x64
test_install_skips_proxy_environment_on_other_platforms
test_install_skips_proxy_environment_without_proxy_env_file
test_install_summarizes_warnings_at_end
test_install_applies_gnome_proxy_settings_from_proxy_env
test_install_skips_gnome_proxy_without_proxy_env_file
test_install_binds_gnome_screenshot_and_frees_super_s
test_install_skips_gnome_screenshot_outside_gnome_session
test_install_rejects_non_numeric_proxy_port
test_proxy_env_template_has_no_unrendered_placeholders_after_install
test_install_restarts_dms_only_when_drop_in_changes
test_install_input_method_drop_in_reload_and_recovery
test_install_keeps_live_niri_config_for_unmapped_platform
test_install_desktop_entries_are_idempotent
test_install_preserves_unmanaged_desktop_entries
test_install_skips_niri_and_wayland_files_when_niri_is_missing
test_install_deploys_foot_config_without_niri

printf 'PASS: install wayland tests\n'
