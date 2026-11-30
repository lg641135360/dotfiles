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


## 2026-11-30 — 修复 Ubuntu DMS + niri 下钉钉粘贴截图和浏览器文本

- niri 调用 `clipboard-wayland mirror-images`。脚本仅在 Ubuntu 安装 DMS 时启用，必要时从 systemd 用户环境获取 DISPLAY；会话内监听退出后等待 2 秒重启。
- 支持 PNG、JPEG、GIF。对包含 UTF-8 文本的选区，先核对 X11 文本副本，缺失或过期时补写，已有相同文本时保留原格式。去重状态只保存类型和摘要。
- 验证：Wayland 脚本、DMS 接线、niri、Waybar、安装、仓库文档测试以及 shell/KDL 语法与 diff 检查。此前 live 验证确认 X11 UTF8_STRING 与 Wayland 文本逐字节一致，钉钉输入框内粘贴仍待确认。
- 回滚：仓库改动前基线为 `a631cac`，本条与实现同次提交。最近一次 live 脚本替换前的恢复命令如下（仅适用于父进程 1220177 仍为该镜像的会话）。各阶段记录见 `logs/trace-archive/2026-11.md`。
  ```sh
  cp ~/.config/scripts/clipboard-wayland.backup.20261130_162856 ~/.config/scripts/clipboard-wayland
  kill -TERM 1220177
  niri msg action spawn -- "$HOME/.config/scripts/clipboard-wayland" mirror-images
  ```

## 2026-11-19 — 修复高优先级配置优化项（非 DMS swayidle 防 OOM / Zsh 去 fork 与 TERMINAL / Git 去重 / install.sh 去 eval）

- 目的：落地全仓库只读审查识别出的 4 类高优先级配置优化，统一非 DMS 与 DMS 侧防 DPMS OOM 基线、压低 Zsh 启动 fork、清理 Git 重复配置及收紧 `install.sh` 安全与一致性。
- 改动（仓库，测试先行）：
  1. 非 DMS Wayland 防 DPMS OOM：`.config/scripts/wayland-autostart` 移除 `swayidle` 的 `timeout 900 'niri msg action power-off-monitors'` 与 `resume`（与 DMS 侧 `acMonitorTimeout=0` 对齐，避免 niri 在 DPMS off 期间持续积压 dmabuf/shmem）；同步 `.config/linux/niri/README.md`、`memory/niri.md`、`tests/wayland_scripts_test.sh`。
  2. Zsh 启动与环境变量：`.config/shared/zsh/env.zsh` 与 `.config/shared/zsh/aliases.zsh` 将 `[[ -x "$(command -v ...)" ]]` 替换为零 fork 的 `(( $+commands[...] ))`；`TERMINAL` 改为 Linux 下优先 `foot`、缺失回退 `alacritty`；`FZF_DEFAULT_OPTS` 改为幂等直接赋值（去前导空格、避免重复 source 叠加）；同步 `.config/shared/zsh/README.md`、`memory/alacritty.md`、`tests/zsh_plugins_test.sh`、`tests/zsh_path_test.sh`。
  3. Git 配置去重：`.config/shared/git/config` 合并重复的 `[log]` 区块与重复的 `abbrevCommit = true`；`tests/git_config_test.sh` 增加唯一性回归断言。
  4. `install.sh` / `dms-niri-setup` / `dnf.txt` 一致性：`install.sh` 用 `check_config_available` 取代 `eval "$check_cmd"`，macOS 分支改用 `"$BASH"` 调用 `defaults.sh`；`.config/scripts/dms-niri-setup` 生成 DMS 默认键位时改为优先 `--terminal foot`、回退 `alacritty`；`.config/linux/packages/dnf.txt` 头部用途注释同步为 `niri + DMS 主力`；同步 `tests/install_macos_test.sh`、`tests/dms_niri_setup_test.sh`。
- 改动（live）：无（仅 `repo-change`，未同步 live `~/.config`、未重载服务、未提交推送）。
- 验证：先红（6 个目标测试均按预期失败）后绿；`bash -n install.sh`、`sh -n .config/scripts/wayland-autostart`、`sh -n .config/scripts/dms-niri-setup`、`zsh -n .config/shared/zsh/env.zsh .config/shared/zsh/aliases.zsh`、`git diff --check` 均通过；`./tests/run.sh fast` **PASS=54 FAIL=0 SKIP=1**。
- 回滚信息：未提交（基线 `7cd7167`）。仓库回滚可执行 `git checkout -- install.sh .config/ memory/ tests/ logs/trace.md`。


## 2026-11-19 — 优化 tmux 配置（tmux-256color + usstyle / swap-window 跟随 / allow-passthrough / Wayland env）

- 目的：优化 tmux 3.8 下的 Neovim 斜体与波浪下划线支持、窗口移动手感、yazi 图片透传及重连后的 Wayland/niri 环境变量同步，并减少 `tmux-tab-title` ASCII 长度计算的外部进程开销。
- 改动（仓库，测试先行）：
  1. `.config/shared/tmux/.tmux.conf`：在 TPM 之后显式设 `default-terminal "tmux-256color"`（防止 `tmux-sensible` 重置为 `screen-256color`）；`terminal-features` 补充 `:usstyle`；开启 `allow-passthrough on`；`update-environment` 追加 `NIRI_SOCKET`（实测 tmux 3.8 已内置 `WAYLAND_DISPLAY`，避免重复项）；`bind -r <` / `bind -r >` 改为 `swap-window -d -t -1/+1`（焦点跟随 + 可连按）；合并重复的 `# Window settings` 注释并修正节编号 `8 → 7`。
  2. `.config/shared/tmux/tmux-tab-title`：`strlen()` 对纯 ASCII 字符串改用 POSIX 内置 `${#1}`，仅含非 ASCII 字符时回落 `awk`。
  3. `.config/shared/tmux/README.md`、`memory/tmux.md`、`tests/tmux_status_test.sh`：同步文档、长期记忆与回归断言（含 `default-terminal` 位于 TPM 之后的顺序守卫）。
- 改动（live）：无（`~/.tmux.conf` 在 IDE 沙箱白名单外，同步命令交用户手动执行）。
- 验证：先红后绿；`sh -n .config/shared/tmux/tmux-tab-title`、`./tests/tmux_status_test.sh`、隔离 socket `tmux -L test-config-check -f .config/shared/tmux/.tmux.conf start-server` 语法加载测试、`git diff --check` 均通过。
- 回滚信息：未提交（基线 `7cd7167`）。仓库回滚可执行 `git checkout -- .config/shared/tmux/ memory/tmux.md tests/tmux_status_test.sh logs/trace.md`。


## 2026-11-19 — tmux 二次优化（重载幂等 / tab-title 跳过非 SSH ps / 浮窗样式）

- 目的：消除 `C-a r` 重复重载导致的数组选项堆积，降低 `tmux-tab-title` 在本地 pane 的轮询开销，并放大/圆角化临时 shell 浮窗。
- 改动（仓库，测试先行）：
  1. `.config/shared/tmux/.tmux.conf`：在 `update-environment` 与 `terminal-features` 追加前分别加 `set -gu update-environment`、`set -su terminal-features` 保证 `C-a r` 幂等；`C-a f` 浮窗改为 `display-popup -E -w 85% -h 85% -b rounded -d "#{pane_current_path}"`。
  2. `.config/shared/tmux/tmux-tab-title`：单次 `tmux display-message` 顺带取 `#{pane_current_command}`，并用参数展开切分 tab 字段（修复空 `pane_title` 时 `set --` 吞字段）；仅在命令为 `ssh` / `mosh-client` 或空值时才调 `ps`，本地非 SSH pane 跳过 `ps | awk`。
  3. `.config/shared/tmux/README.md`、`tests/tmux_status_test.sh`：同步浮窗说明，并补充重载幂等顺序守卫与 stub 行为测试。
- 改动（live）：无（按 `AGENTS.md` / `memory/tmux.md` 边界，live 同步命令交用户手动执行）。
- 验证：先红后绿；`sh -n .config/shared/tmux/tmux-tab-title`、`./tests/tmux_status_test.sh`、隔离 socket `tmux -L test-reload-check` 连续 `source-file` 两次幂等验证、`git diff --check` 均通过。
- 回滚信息：未提交（基线 `abf89d3`）。仓库回滚可执行 `git checkout -- .config/shared/tmux/ tests/tmux_status_test.sh logs/trace.md`。


## 2026-11-11 — 新增 GitHub Actions CI 门禁（fast 套件 + whitespace / 语法检查）

- 目的：此前测试只在本地手动跑，推送前漏跑 `./tests/run.sh fast` 就会把回归带到 `origin/main`；补远端兜底。
- 改动（仓库）：
  1. 新增 `.github/workflows/ci.yml`：push(main) / PR / workflow_dispatch 触发；`actions/checkout@v4`（`submodules: recursive` + `fetch-depth: 2`）；Node 22 并 `npm --prefix scripts install`（`archive_trace_test.sh` 走 `npx tsx`，且 `scripts/package-lock.json` 被 gitignore）；apt 补装 zsh（缺失时 `zsh_path_test` 会退化为 SKIP）；`git diff --check HEAD^..HEAD`；按 shebang 选择 `sh -n` / `bash -n`；最后 `./tests/run.sh fast`。
  2. 新增 `tests/ci_workflow_test.sh`：断言工作流存在、含 push/PR 触发、跑 fast、做 range 形式 whitespace 检查、初始化 submodule，并要求 README 记录 CI。
  3. `README.md`：结构树补 `.github/`，「运行测试」补 CI 说明（明确 nvim 测试不在 CI 中跑）。
  4. 首跑失败后的修复 `tests/oom_watch_test.sh`：`assert_output_contains 'tmpfs mount=/tmp'` 把主机布局写死，改为钉行格式 `ts=… tmpfs mount=<path> used_kb=N avail_kb=N total_kb=N` 并要求至少上报一行，不再钉具体挂载点。
- 改动（live）：无。
- 验证：本地 `./tests/run.sh fast` PASS=54 FAIL=0 SKIP=1；`tests/ci_workflow_test.sh`、`tests/repo_docs_test.sh`、`tests/oom_watch_test.sh` PASS；`python3 -c 'yaml.safe_load(...)'` 解析通过；74 个 shell 文件 shebang 语法检查通过；`git diff --check` OK。
- CI 首跑（run 42939995673 / `83bf9e2`）失败在 `tests/oom_watch_test.sh`：runner 的 `/tmp` 落在根分区，`df -kP /tmp` 报 `mount=/` 而不是 `/tmp`。用 `ubuntu:24.04` 容器以非 root（uid 1001）复现并验证修复，容器内整套 fast 为 PASS=49 FAIL=0 SKIP=6（缺 lua/luajit 等环境项）。
- CI 二跑（run 42944078425 / `a41e49c`）通过：job step 全绿、无 annotation，badge 转为 `CI - passing`。
- 未验证：真机（Ubuntu 26.04 桌面 / Fedora DMS）上的 CI 等价环境未单独复跑，仅覆盖本机与容器。
- 附带发现（本轮不修）：容器内以 root 跑 `install.sh` 时，`process_config` 的 `cp -p` 会把源文件属主/权限带到 `mktemp` 临时文件，配合 `fs.protected_regular` 在写回 `__HOME__` 渲染结果时报 `Permission denied`；线上 runner 以非 root 运行不触发，`tests/install_wayland_test.sh` 在 runner 身份下通过。后续可把该 `cp -p` 改为不保留权限。
- 提交：CI 门禁 `83bf9e2`，测试修复 `a41e49c`（均已推送 `origin/main`）。
- 回滚：`git revert a41e49c`（仅撤销 tmpfs 断言修复）；`git revert 83bf9e2`（撤销 CI 门禁；会与本条 trace 冲突，优先用 `git revert -n` 后手工处理 trace）；未提交时 `git checkout -- tests/oom_watch_test.sh`。
