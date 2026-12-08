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


## 2026-12-08 — 项目体检与可优化项修复

- 目的：修复 `niri:GNOME` 误触发 GNOME 截图键位、补齐 CI 的 TypeScript 类型检查、`ensure_zdotdir` 兼容带引号的 `ZDOTDIR` 导出、对齐 AeroSpace 焦点边框色、消除 `rofi_config_test.sh` 的 awk 告警并同步文档与 trace 归档。
- 改动（仓库）：
  1. `install.sh`：`apply_gnome_screenshot_keybinding` 先排除 `*niri*`/`*Niri*`（避免 DMS 的 `XDG_CURRENT_DESKTOP=niri:GNOME` 触发 GNOME `gsettings`）；`ensure_zdotdir` 识别带引号与不带引号的等价 `export ZDOTDIR=$HOME/.config/zsh`，避免重复追加。
  2. `.github/workflows/ci.yml`：新增 `npm --prefix scripts run typecheck` 门禁步骤。
  3. `.config/macos/aerospace/aerospace.toml` / `README.md` / `memory/desktop.md`：JankyBorders `active_color` 从 `0xffcba6f7` 对齐为全平台统一的 Catppuccin Mocha 蓝 `0xff89b4fa`。
  4. `README.md`：补充纯 GNOME 会话下 `Super+S` 截图键位部署说明与 CI `typecheck` 说明。
  5. 测试：`tests/install_wayland_test.sh`（覆盖 `niri:GNOME` 跳过）、`tests/install_zshenv_test.sh`（覆盖引号变体）、`tests/ci_workflow_test.sh`（断言 `typecheck`）、`tests/aerospace_config_test.sh`（断言蓝焦点色）、`tests/rofi_config_test.sh`（`section_body "[*]"` 消除 GNU awk 转义警告）。
  6. 依赖与归档：本地补装 `scripts/node_modules/@types/node`（gitignored）使 `typecheck` 恢复通过，并执行 `archive-trace` 将旧条目归档至 `logs/trace-archive/2026-12.md`。
- 改动（live 与仓库卫生）：
  1. 清理 2 个遗留 locked worktree（`agent-abadac0b49d991de1` / `agent-ac353777fda78475a`）、对应本地分支及远端旧分支 `origin/worktree-agent-ac353777fda78475a`、`origin/trae/solo-agent-6zP8Ie`；删除根目录 0 字节 `nvim.log`。
  2. 清理 live `~/.zshenv` 重复的 `export ZDOTDIR` 行（备份快照 `/home/rikoo/.zshenv.backup.20261208_234129_3310648`），复验 `ensure_zdotdir` 识别已有带引号行直接跳过且 `zsh -ic` 启动正常。
- 验证：新增/更新测试均先红后绿；`bash -n install.sh`、全部测试脚本与 `.config/scripts/*` 语法检查、`npm --prefix scripts run typecheck`、`./tests/run.sh fast`（PASS=55 FAIL=0 SKIP=1）、`git diff --check`、`ensure_zdotdir` 幂等检查全部通过。
- 回滚：基线 `0b0d285`（提交推送见本条对应 commit）。live `~/.zshenv` 恢复命令：
  ```bash
  cp /home/rikoo/.zshenv.backup.20261208_234129_3310648 ~/.zshenv
  ```
- 后续：本机 linuxbrew 版 `tmux` 与损坏的 linuxbrew `shellcheck` 属系统包环境项，按需自行切换至系统 apt 包。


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


## 2026-12-08 — GNOME 截图改常驻门户客户端并暂时去掉 satty

- 现象：按 Win+S 后 GNOME 自己把图存进 `~/Pictures/截图/`，脚本始终收不到门户结果；日志只有 `start`/`request`，`/tmp/dotfiles-screenshot-gnome-monitor-*` 372 字节内 0 条 Response。
- 根因：门户的 `org.freedesktop.portal.Request.Response` 是单播到发起请求的那条 D-Bus 连接，`gdbus` 返回句柄后立即退出，连接消失后信号被丢弃（dbus-monitor 也看不到）。
- 改动：按用户要求去掉 satty；门户调用改为内嵌 python3-gi 常驻客户端（订阅 Response + 120s 超时，输出 `code<TAB>path`），成功后 `wl-copy -t image/png` 复制并通知；日志保留 request/response/复制阶段。
- 验证：非交互探测脚本能收到 code 2（证明订阅与调用链路通）；`sh -n`、`tests/wayland_scripts_test.sh` PASS（新增：剪贴板复制用例、取消用例）。
- 改动（live）：`~/.config/scripts/screenshot-gnome` 已更新，替换前快照 `~/.config/scripts/screenshot-gnome.backup.20261208_194729_825439245`。
- 回滚：未提交。live 恢复：`cp ~/.config/scripts/screenshot-gnome.backup.20261208_194729_825439245 ~/.config/scripts/screenshot-gnome`
- 后续：用户确认可用后，再决定是否把 satty 标注加回来（门户已改常驻连接，satty 可基于返回的原图重新接入）。


## 2026-12-08 — 修复 GNOME 截图不弹 satty

- 现象：Win+S 能完成截图（文件落到 GNOME 自己的 `~/Pictures/截图/`），但 satty 标注窗口从不出现。
- 根因：`screenshot-gnome` 轮询等待门户 Response 时用了 `[ -n "$response" ] && break`；`set -e` 下首个轮询为空即返回 1 并直接终止脚本（早于用户选区完成），门户请求随之被放弃。原测试用“立刻回包”的假 monitor，首次轮询就命中，掩盖了该路径。
- 改动：改为 `if [ -n "$response" ]; then break; fi`；`require`/`decode_file_uri` 同样去掉会在 `set -e` 下中断的 `&&` 写法；新增脱敏日志（`~/.local/state/screenshot-gnome/screenshot-gnome.log`，记录 request/response/uri/satty 退出码与 stderr 截断）；测试的假 monitor 改为延迟 1 秒回包，覆盖“首轮为空”的回归。
- 验证：`sh -n`、`tests/wayland_scripts_test.sh` PASS（延迟回包用例通过，旧写法会失败）。live 端到端待用户按键复验。
- 改动（live）：`~/.config/scripts/screenshot-gnome` 已更新，替换前快照 `~/.config/scripts/screenshot-gnome.backup.20261208_194329_397186081`。
- 回滚：未提交。live 恢复：`cp ~/.config/scripts/screenshot-gnome.backup.20261208_194329_397186081 ~/.config/scripts/screenshot-gnome`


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
