# Trace

> 本文件只记录实际发生过的修改、验证证据与后续线索，不定义长期规则；若某条经验已稳定复用，应提升到 `AGENTS.md` 或 `memory/`。

## 维护规则

- 本文件总长度建议不超过 150 行。
- 最近变更摘要（按 `### 子条目` 计，每条变更算一条）最多保留 5 条；单日多变更可并列多条 `###`，归档时按子条目而非日期计数。
- 归档通过 `scripts/archive_trace.ts` 手动触发，或由 agent 按 `AGENTS.md` 验证策略在提交前执行：
  ```bash
  npm --prefix scripts run archive-trace -- --dry-run   # 预览
  npm --prefix scripts run archive-trace --              # 执行
  ```
- 旧条目按月份归档到 `logs/trace-archive/YYYY-MM.md`。
- 默认任务不得读取 `logs/trace-archive/` 全文。
- 长期有效的规则、方法论或决策边界，不应长期停留在 `logs/trace.md`；若跨多次任务仍有效，应提升到对应 `memory/` 规则文件。
- 每条变更记录必须包含回滚信息：commit hash（已提交时）或"未提交"标记；涉及 live 同步时记录 backup 快照路径，并附可直接复制执行的恢复命令（含确切备份文件名），例如：
  ```bash
  cp ~/.config/niri/common.kdl.backup.<时间戳> ~/.config/niri/common.kdl
  ```


## 2026-12-03 — 推送桌面、终端和开发工具配置

- Neovim 子模块 main 已推送至 `9a21acf`。父仓库 main 已推送 Fedora 双屏 `a2c0b1a`、Git `e2c7d60`、子模块指针与撤销测试 `91d460e`、Foot/tmux `665ab8f`、Starship `fc3197c`、Zsh `a7f70b2`。
- 验证：完整测试 65 项通过、0 项失败、1 项跳过（本机 Bash 5，旧 Bash 重执行场景不适用）。Zsh PATH 测试中的两个可选 Node 路径不存在。无 live 部署。
- 回滚锚点：父仓库发布前 `c5436fd`，子模块发布前 `7275065`。各主题可依提交号单独回退。


## 2026-12-03 — Neovim 持久撤销与 Starship 只读目录提示

- Neovim 子模块启用 undofile，并更新模块说明；Starship 目录格式接入已有的只读图标和颜色。同步提示符说明并补充两个回归检查。
- 验证：两个检查均先红后绿。隔离状态目录中由两个 Neovim 进程验证写入后重开撤销；Starship 在同一目录权限为 0555 和 0755 时分别显示和隐藏锁。文档测试、父仓库和子模块 diff --check 通过。
- 回滚：未提交，父仓库基线 `c5436fd`，Neovim 子模块基线 `7275065`（detached HEAD）。未同步 live。


## 2026-12-03 — 删除不用的 Zsh cpg 和 mvg

- 从共享函数和使用说明移除 cpg、mvg。核对 runfree 仍供 open、pdf 和经由 open 的 preview 使用。
- 验证：独立 Zsh 加载后检查函数表，语法、函数回归、文档测试及 diff --check 均通过。
- 回滚：未提交，基线 `c5436fd`。未同步 live。


## 2026-12-03 — 删除未使用的 Zsh cpp 辅助函数

- 按用户使用习惯移除 `functions.zsh` 的 `cpp`，同步删除 Zsh README 中的 rsync/cpp 条目和对应测试；macOS Brewfile 中的 rsync 未动，因为它不只服务该函数。
- 验证：Zsh 函数回归、仓库文档测试、Zsh 语法检查和 `git diff --check` 通过。
- 回滚：未提交，基线 `c5436fd`。未同步 live。


## 2026-12-03 — 修复 Zsh 历史方向键与 preview、y 的退出行为

- Vi 初始化后恢复插入模式的前缀历史搜索；preview 取消时返回 fzf 状态；y 保留失败状态，使用局部变量并清理临时文件。同步模块说明。
- 验证：旧实现未通过新增测试，修复后 Zsh 回归、文档测试和语法检查通过，两个可选 Node 路径缺失按预期跳过。隔离终端加载实际 zsh-vi-mode，验证交错历史记录中的上下键搜索。
- 回滚：未提交，基线 `c5436fd`。未同步 live。


## 2026-12-08 — GNOME 会话截图改用门户并绑定 Win+S

- 目的：当前会话是 GNOME Shell 46（Mutter）而非 niri，`screenshot-wayland` 的 slurp/grim 链路因缺 wlr-screencopy 无法抓屏，用户要求可用 Win+S 截图。
- 排查：`grim -o eDP-1` 报 `compositor doesn't support wlr-screencopy-unstable-v1`；`flameshot full` 20s 超时无输出，且其二进制不含 `org.freedesktop.portal.Screenshot`，故 GNOME Wayland 下不可用；GNOME 门户的 `Screenshot` 非交互模式返回 code 2，只支持交互式。
- 改动（仓库）：
  1. 新增 `.config/scripts/screenshot-gnome`：`dbus-monitor` 监听 `org.freedesktop.portal.Request` → `gdbus` 调 `Screenshot`（interactive=true）→ awk 解析 Response（取消 code 1 直接退出）→ `satty` 标注 → 存 `~/Pictures/Screenshots` 并 `wl-copy`，临时图只在临时目录时清理。
  2. `install.sh`：新增 `linux_gnome_configs` 与 `apply_gnome_screenshot_keybinding`，仅在 `command -v gnome-shell` 且 `XDG_CURRENT_DESKTOP` 含 GNOME 时解绑 `toggle-quick-settings`，并注册 media-keys 自定义键 `custom-screenshot` = `<Super>s`。
  3. 测试：`tests/wayland_scripts_test.sh` 新增结构断言与两个隔离用例（假 gdbus/dbus-monitor/satty，覆盖成功与取消）；`tests/install_wayland_test.sh` 新增部署+绑定用例与“非 GNOME 会话不写 gsettings”用例。
  4. 文档：根 `README.md` 结构树、`.config/scripts/README.md` 清单同步。
- 验证：`bash -n install.sh`、`sh -n .config/scripts/screenshot-gnome`、`tests/wayland_scripts_test.sh`、`tests/install_wayland_test.sh`、`tests/repo_docs_test.sh` 全部 PASS。人工 Win+S 端到端（门户选区 → satty）待用户按键确认。
- 改动（live）：新增 `~/.config/scripts/screenshot-gnome`（原文件不存在，无备份）；gsettings：`toggle-quick-settings` 由 `['<Super>s']` 改为 `[]`，`custom-keybindings` 追加 `custom-screenshot/`，其 command 指向 live 脚本、binding `<Super>s`。
- 回滚：未提交（仓库基线 `HEAD` 未变）。live 恢复命令：
  ```bash
  gsettings set org.gnome.shell.keybindings toggle-quick-settings "['<Super>s']"
  gsettings set org.gnome.settings-daemon.plugins.media-keys custom-keybindings "['/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0/', '/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom1/', '/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom2/', '/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom3/', '/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom4/', '/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom5/']"
  rm -f ~/.config/scripts/screenshot-gnome
  ```
- 后续：live 仍保留两条失效的 flameshot 自定义键（custom0 `Shift+Ctrl+Alt+R`、custom5 `Print`，均执行 `flameshot gui`），需要时再清理。


## 2026-12-08 — 修复 GNOME 截图不弹 satty

- 现象：Win+S 能完成截图（文件落到 GNOME 自己的 `~/Pictures/截图/`），但 satty 标注窗口从不出现。
- 根因：`screenshot-gnome` 轮询等待门户 Response 时用了 `[ -n "$response" ] && break`；`set -e` 下首个轮询为空即返回 1 并直接终止脚本（早于用户选区完成），门户请求随之被放弃。原测试用“立刻回包”的假 monitor，首次轮询就命中，掩盖了该路径。
- 改动：改为 `if [ -n "$response" ]; then break; fi`；`require`/`decode_file_uri` 同样去掉会在 `set -e` 下中断的 `&&` 写法；新增脱敏日志（`~/.local/state/screenshot-gnome/screenshot-gnome.log`，记录 request/response/uri/satty 退出码与 stderr 截断）；测试的假 monitor 改为延迟 1 秒回包，覆盖“首轮为空”的回归。
- 验证：`sh -n`、`tests/wayland_scripts_test.sh` PASS（延迟回包用例通过，旧写法会失败）。live 端到端待用户按键复验。
- 改动（live）：`~/.config/scripts/screenshot-gnome` 已更新，替换前快照 `~/.config/scripts/screenshot-gnome.backup.20261208_194329_397186081`。
- 回滚：未提交。live 恢复：`cp ~/.config/scripts/screenshot-gnome.backup.20261208_194329_397186081 ~/.config/scripts/screenshot-gnome`


## 2026-12-08 — GNOME 截图改常驻门户客户端并暂时去掉 satty

- 现象：按 Win+S 后 GNOME 自己把图存进 `~/Pictures/截图/`，脚本始终收不到门户结果；日志只有 `start`/`request`，`/tmp/dotfiles-screenshot-gnome-monitor-*` 372 字节内 0 条 Response。
- 根因：门户的 `org.freedesktop.portal.Request.Response` 是单播到发起请求的那条 D-Bus 连接，`gdbus` 返回句柄后立即退出，连接消失后信号被丢弃（dbus-monitor 也看不到）。
- 改动：按用户要求去掉 satty；门户调用改为内嵌 python3-gi 常驻客户端（订阅 Response + 120s 超时，输出 `code<TAB>path`），成功后 `wl-copy -t image/png` 复制并通知；日志保留 request/response/复制阶段。
- 验证：非交互探测脚本能收到 code 2（证明订阅与调用链路通）；`sh -n`、`tests/wayland_scripts_test.sh` PASS（新增：剪贴板复制用例、取消用例）。
- 改动（live）：`~/.config/scripts/screenshot-gnome` 已更新，替换前快照 `~/.config/scripts/screenshot-gnome.backup.20261208_194729_825439245`。
- 回滚：未提交。live 恢复：`cp ~/.config/scripts/screenshot-gnome.backup.20261208_194729_825439245 ~/.config/scripts/screenshot-gnome`
- 后续：用户确认可用后，再决定是否把 satty 标注加回来（门户已改常驻连接，satty 可基于返回的原图重新接入）。


## 2026-12-08 — GNOME 截图改为系统自带界面 + Super+S

- 决策（用户）：GNOME 自带截图界面的批注能力已够用，不再依赖 satty，也不需要自建脚本，只保留键位绑定。
- 改动（仓库）：
  1. 删除 `.config/scripts/screenshot-gnome` 及 `install.sh` 的 `linux_gnome_configs` 部署项。
  2. `apply_gnome_screenshot_keybinding` 改为纯键位：解绑 `toggle-quick-settings`，并把 `show-screenshot-ui` 设为 `['Print', '<Super>s']`（保留默认 Print）；仍只在 GNOME 会话执行。
  3. `tests/install_wayland_test.sh` 改为断言 shell 键位写入、并断言不再注册 media-keys 自定义键/部署脚本；`tests/wayland_scripts_test.sh` 移除 GNOME 脚本相关用例（README 与 scripts README 的 GNOME 条目同时撤回，故两文件回到 HEAD 状态）。
- 改动（live）：`show-screenshot-ui=['Print', '<Super>s']`、`toggle-quick-settings=@as []`、`custom-keybindings` 移除 `custom-screenshot/`；删除 live `~/.config/scripts/screenshot-gnome` 及两份 backup。
- 验证：`bash -n install.sh`、`./tests/install_wayland_test.sh`、`./tests/wayland_scripts_test.sh`、`./tests/repo_docs_test.sh`、`./tests/run.sh fast`（PASS=55 FAIL=0 SKIP=1）均通过；`gsettings get` 复核键位已生效。实际按键体验（含批注）待用户确认。
- 回滚：未提交。live 恢复默认键位：
  ```bash
  gsettings set org.gnome.shell.keybindings show-screenshot-ui "['Print']"
  gsettings set org.gnome.shell.keybindings toggle-quick-settings "['<Super>s']"
  ```
  仓库恢复：`git checkout -- install.sh tests/install_wayland_test.sh`（会丢弃本轮 install.sh/测试改动）。
