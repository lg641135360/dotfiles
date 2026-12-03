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
