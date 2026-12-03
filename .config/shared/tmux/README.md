# Tmux 配置

## 依赖

- [TPM](https://github.com/tmux-plugins/tpm) — 插件管理器
  ```bash
  git clone https://github.com/tmux-plugins/tpm.git ~/.tmux/plugins/tpm
  ```

## 安装位置

- `~/.tmux.conf`

## 主题

Catppuccin Mocha，与桌面主题保持一致。

`default-terminal` 在 TPM 加载后显式设为 `tmux-256color`（避免被 `tmux-sensible` 重置为 `screen-256color` 导致 Neovim 斜体/波浪下划线异常）。`terminal-features` 启用 24-bit 真彩色（RGB）、同步输出（Sync）与下划线样式（`usstyle`）：两个主力终端（aarch64 的 foot、x64 的 alacritty）均以 `TERM=xterm-256color` 运行（SSH 远程兼容），因此规则按 `xterm-256color` 匹配，另保留 `alacritty` / `foot` 原生 TERM 兜底。真彩色生效后 tmux 会为 pane 自动设置 `COLORTERM=truecolor`，tmux 内的 nvim 等程序可直接使用真彩色与 LSP 波浪下划线；Sync 让 tmux 整屏重绘原子提交，可减少大输出滚动时的闪烁。同时启用 `allow-passthrough on` 以透传 yazi 在 foot/alacritty 中的 Sixel/Kitty 图片预览与 OSC 序列，并在 `update-environment` 追加 `NIRI_SOCKET`（`WAYLAND_DISPLAY` 已由现代 tmux 内置），确保重连会话后新窗口继承最新 Wayland/niri socket。

## 状态栏

- 左侧显示带图标的 session 名（catppuccin session 模块），`status-left-length 20` 截断保护，OMX / 自动生成的长 session 名不会挤占 tab 区域。
- 中间 window 列表使用 catppuccin `rounded` 样式，并启用状态图标（`@catppuccin_window_flags icon`）：当前窗口 / 上一个窗口 / activity / bell / zoom / mark / silent 等状态以 Nerd Font 图标显示，图标顺序对齐 tmux `#F`（`#!~[*-]MZ`）。
- 外层终端（foot / alacritty）窗口标题通过 `set-titles` 显示 `session · 窗口序号:窗口名`（如 `0 · 1:zsh`）。`automatic-rename` / `allow-rename` 关闭后窗口名固定在创建值（通常就是 shell 名），只显示窗口名会让同 session 的多个窗口标题完全一样，所以标题里带上窗口序号，niri 任务切换时才能真正区分。
- 右侧显示 Prefix/Copy 状态和日期时间，不显示当前 shell 或命令名。
- 本地 tab 不加 `L:` 前缀；本地默认显示项目名，路径末尾是 `current` 等通用名称时，必要时显示父级/项目名。
- 远程优先显示 SSH `Host` 别名；如果没有可匹配的简单 `Host`/`HostName` 配置，无别名的 IPv4 只显示最后两段，例如 `192.168.1.1` 显示为 `1.1`。
- 如果远程主机是 FQDN 且没有别名，则只显示短主机名；标题格式保持为 `远程名:路径`。
- 标题会自动截断，避免单个 tab 过长挤占其它窗口。
- 远程当前目录的准确度取决于远端 shell 是否通过终端标题或 OSC 7 上报路径；否则会退回 tmux 当前能看到的路径信息。
- 暂不引入 CPU / RAM / Battery 状态栏模块，避免为了状态栏额外增加 tmux 插件依赖。

## 快捷键

| 快捷键 | 功能 |
|--------|------|
| `Ctrl+a` | 前缀键 |
| `Ctrl+a + Ctrl+a` | 向嵌套 tmux / 远程 tmux 发送前缀键 |
| `Ctrl+a + w` | 打开 session / window / pane 树状选择器 |
| `Ctrl+a + Tab` | 回到上一个窗口 |
| `Ctrl+a + n` / `Ctrl+a + p` | 下一个 / 上一个窗口（tmux 内建默认键，未改动） |
| `Ctrl+a + h/j/k/l` | 切换到左/下/上/右窗格（可连按，免重复前缀） |
| `Ctrl+a + H/J/K/L` | 按 vim 方向调整 pane 大小（可连按，免重复前缀） |
| `Ctrl+a + \|` | 水平分割窗格 |
| `Ctrl+a + -` | 垂直分割窗格 |
| `Ctrl+a + c` | 在当前 pane 目录中新建窗口 |
| `Ctrl+a + <` / `Ctrl+a + >` | 当前窗口左移 / 右移（焦点跟随，可连按，配合自动重排编号） |
| `Ctrl+a + f` | 弹出临时 shell 浮窗（85% 圆角浮窗，退出即消失，继承当前目录） |
| `Ctrl+a + r` | 重新加载配置 |
| `Ctrl+a + [` / `Ctrl+a + Esc` | 进入复制/滚动模式（vim 键绑定） |
| `Ctrl+a + s` | 切换窗格同步输入 |
| `Ctrl+a + Space` | 切换窗格布局 |

在本地 Zsh 窗格里回看长输出：按 `Ctrl+a` 再按 `Esc` 进入复制模式，按 `[` 跳到上一处提示符，按 `]` 跳到下一处，`q` 返回。跳转依赖 Zsh 已写入的 OSC 133 提示符标记，旧回滚记录无法补标。

`Ctrl+a + w` 使用 tmux 内置树状选择器快速跳转 session / window / pane，`Ctrl+a + Tab` 用于在当前窗口和上一个窗口之间快速来回切换。窗口序号导航 `Ctrl+a + n` / `Ctrl+a + p`，以及 `q`（显示 pane 编号）/ `z`（当前 pane 最大化）/ `d`（detach 客户端）沿用 tmux 内建默认绑定，只把 pane 移动所需的 `h/j/k/l` 留给窗格操作，没有覆盖这些键。分屏和新窗口默认继承当前 pane 的目录，减少在项目内重复 `cd` 的操作。`h/j/k/l` 与 `H/J/K/L` 均为 repeat 绑定，按下前缀后 500ms 内可连按。复制模式启用 `set-clipboard on`，优先让 tmux 复制内容同步到终端剪贴板；鼠标拖选松开后立即复制并退出复制模式；`word-separators` 已去掉 `/`，按词选择时路径保持完整。`Ctrl+a + s` 切换当前窗口的窗格同步输入。状态栏右侧常驻显示 `Sync: ON/OFF`，切换窗口时随当前窗口更新。

## 会话管理

| 命令 | 功能 |
|------|------|
| `tmux a -t <name>` | 连接到指定会话 |
| `tmux new -s <name>` | 创建新会话 |
| `tmux ls` | 列出所有会话 |

当前 session 结束后会 detach 当前客户端，不会自动切回最近使用的其它 session。

## 插件

### 已安装

| 插件 | 功能 |
|------|------|
| `tmux-sensible` | 合理默认设置 |
| `tmux-prefix-highlight` | 前缀键激活时高亮状态栏 |
| `catppuccin/tmux` | Catppuccin Mocha 主题 |
| `tmux-resurrect` | 手动保存/恢复会话状态 |

### Resurrect 快捷键

| 快捷键 | 功能 |
|--------|------|
| `Ctrl+a + Ctrl+s` | 保存当前所有会话、窗口、窗格布局 |
| `Ctrl+a + Ctrl+r` | 恢复到上次保存的状态 |

## 插件安装

首次启动或添加插件后，按 `Ctrl+a + I` 安装插件。

## 常见问题

**是否自动保存 session？**

不自动保存。当前只保留 `tmux-resurrect` 的手动保存/恢复；需要保存时按 `Ctrl+a + Ctrl+s`，需要恢复时按 `Ctrl+a + Ctrl+r`。保存内容包括 pane 可见内容（`@resurrect-capture-pane-contents`），恢复后能看到保存时刻的屏幕内容而非空白。

**彻底清除保存的状态：**
```bash
rm -rf ~/.local/share/tmux/resurrect/
```
