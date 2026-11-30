# niri / Wayland 试用配置

目标：在 Linux 上按平台并行试用 niri，不删除 AwesomeWM；优先保留当前 Awesome 的常用肌肉记忆，同时接受 niri 的 scrollable columns 模型。

## 当前定位

- 当前本机已通过上游 flake 重新构建并切到 `niri 26.04 (3819182)`。
- AwesomeWM 仍是可回退桌面；本目录只提供 niri 试用配置。
- Niri 配置维护 Ubuntu x86_64 与 aarch64 两个平台；公共部分（input/layout/blur/window-rule/binds 等）抽到 `.config/linux/niri/common.kdl`，屏幕输出单独放在各平台的 `outputs.kdl`，平台 `config.kdl` 只保留输出 include、公共 include 和必要的硬件覆盖（如 aarch64 关 blur、钉钉再次不透明）。检测到 Ubuntu x86_64 / aarch64 的 niri 后，`install.sh` 复制平台 KDL 为 `~/.config/niri/config.kdl`，同时部署 `common.kdl` 和 `outputs.kdl` 并将公共 include 路径改写成 live 布局使用的 `common.kdl`；不会把 README 或整个平台目录复制到 live。仅 Ubuntu 且未检测到 DMS（`command -v dms`）时部署本仓库的 Niri 配置；DMS 机器（如 openSUSE、装了 dms 的 Ubuntu）保留 DMS 自管的 Niri 配置，其它发行版保留现有 live 配置。
- Waybar / Mako 第一版沿用 Catppuccin Mocha 色系，便于和现有 Awesome 外观保持接近。
- Fuzzel 是 niri 会话下的首选 launcher，使用 CJK 字体、fuzzy match 与更清晰的深色主题；Rofi 仅作为 fallback。
- `picom`、`xrandr`、`xinput`、`feh`、`xautolock` 不进入 niri 配置：Wayland 下分别由 niri/output/input、`swaybg`、`swayidle`/`swaylock` 等替代。
- 当前 Ubuntu x86_64 双 2K 外接屏按旧 X11 `Xft.dpi=124` 的观感近似设置为 niri `scale 1.25`，并沿用 `cursor.1x` 的 `XCURSOR_SIZE=32`。
- niri 的多屏 workspace 不是 i3/Sway 式全局编号列表；每个显示器都有自己的一条垂直 workspace 轨道。需要跨屏时，用 monitor 级快捷键移动焦点、列或整个 workspace。
- `xwayland-satellite` 由 apt 提供（avengemedia/danklinux PPA，0.8.2ppa1，2026-08-29 起替代 Nix 版）；niri 26.04 会在需要运行 X11 应用时按需自动拉起它，因此本仓库不手动 autostart 该进程。
- Portal 偏好由 `.config/linux/xdg-desktop-portal/niri-portals.conf` 维护，安装到 `~/.local/share/xdg-desktop-portal/niri-portals.conf`；其中 `FileChooser=gtk` 用来避免 GNOME portal 在缺少 Nautilus 时影响文件选择器。
- **Overview 美化**（Mod+O）：`layout { background-color "transparent" }` 保持日常桌面干净，`overview {}` 使用暗底色 `#1e1e2e` 压暗 overview 背景并加 workspace 卡片阴影。`place-within-backdrop` 经测试在 niri 26.04 上 `load-config-file` 后不生效（含新 surface），待 niri 更新后重新评估 awall 双壁纸方案。
- **环境变量**：fcitx 输入法变量（`QT_IM_MODULE`/`XMODIFIERS`/`SDL_IM_MODULE`/`GLFW_IM_MODULE`/`INPUT_METHOD`/`LC_CTYPE`）不再由仓库配置注入——正常登录路径下由 im-config 写入 `/etc/environment`，经 sddm → niri-session 的 `systemctl --user import-environment`（无参数）进入 systemd 用户环境，niri.service 与其 spawn 的所有进程自动继承。`common.kdl` 的 `environment {}` 只保留 `XCURSOR_SIZE` 与会话标识（`XDG_SESSION_TYPE=wayland`、`XDG_CURRENT_DESKTOP=niri`、`XDG_SESSION_DESKTOP=niri`）。`GTK_IM_MODULE` 故意不设置，让 Wayland GTK 走 text-input 协议（fcitx5 偏好）；但 sddm/niri-session 的 `systemctl --user import-environment`（无参数）会把 im-config 在登录环境注入的 `GTK_IM_MODULE=fcitx` 导入 systemd 用户会话，因此 `wayland-autostart` 在 import 之后显式 `systemctl --user unset-environment GTK_IM_MODULE` 把它单独清掉，否则 fcitx5 会持续弹出"建议取消设置 GTK_IM_MODULE"的 Wayland 检测提示。`ZDOTDIR` 由安装器写入 `~/.zshenv`（`ensure_zdotdir`），经 login shell 进入会话，让 niri spawn 的 shell（含 `Mod+Return` 拉起的终端）也走优化后的 zsh 配置：否则 zsh 落到默认 `~/.zshrc` 且没有 `.zshenv` 的 `skip_global_compinit`，会跑 Ubuntu 全局 compinit，交互启动实测 4.2s（优化配置 0.18s）。`environment {}` 强制设置会话标识还有一层作用：从 shell 手动启动 niri 时会继承错误的会话环境（`XDG_SESSION_TYPE=tty`、`XDG_CURRENT_DESKTOP=awesome`），会导致应用/toolkit 无法走 text-input-v3 接入 fcitx5、输入法无法输入中文；强制覆盖后会话按纯 Wayland/niri 身份运行。
- **光标**：`cursor { xcursor-size 32; hide-when-typing }` 让 niri 在 autostart 执行前就使用正确尺寸，并在键盘输入时自动隐藏鼠标；与 `XCURSOR_SIZE=32` 环境变量互补。
- **键盘**：`repeat-delay 300` + `repeat-rate 40`（niri 默认 600ms/25 偏慢，长按 hjkl 导航与编辑器内移动明显迟钝）；`numlock` 开机启用。
- **触摸板**：`input { touchpad { ... } }` 启用 `tap`（轻点点击）、`natural-scroll`（自然滚动）、`dwt`（打字时禁用）、`click-method "clickfinger"`（点击区不分左右、用指头数量区分左/中/右键）、`scroll-method "two-finger"`（双指滚动）、`accel-speed 0.3`（指针略加速）、`drag-lock`（tap-and-drag 时短暂抬指不掉拖动，便于跨屏拖窗口/选区文本）。aarch64 内屏 2880x1800@120 + scale 2.0 下默认 `scroll-factor 1.0` 滚动偏慢，显式提升到 `1.5`；x86_64 桌面无触摸板时此项无副作用。
- **焦点环**：`focus-ring` 使用 Catppuccin Mocha 蓝 `#89b4fa`（活动）/灰 `#45475a`（非活动）/红 `#f38ba8`（紧急，用于 IM 闪动等需要注意的窗口）。
- **动画**：`animations {}` 按 `workspace-switch`/`window-open`/`window-close`/`window-resize` 分别配置 spring 参数（damping-ratio 0.7-0.8、stiffness 700-800），过渡更顺滑。

## 配置部署边界

本仓库不负责安装 niri 或其它桌面软件，也不检测显示管理器、desktop entry 或系统服务。`install.sh` 通过 `command -v` 判断 niri 是否存在：检测到 niri 即部署 Wayland 辅助脚本、桌面入口、portal 偏好、XDG autostart 覆盖与 Foot 终端配置（它们包装应用而非桌面外壳，DMS 机器同样需要；Foot 按单文件部署，保留 `~/.config/foot` 目录内 DMS 等第三方放入的额外文件如 `dank-colors.ini`）；Niri 平台 KDL 与 Waybar、Mako、Fuzzel、Swaylock 桌面外壳栈仅在 Ubuntu 且未检测到 DMS（`command -v dms`）时部署——DMS 机器的外壳栈（状态栏 / 通知 / launcher / 锁屏）由 DMS 接管，其余非 Ubuntu 发行版保留现有 live 配置。当前是否处于 Wayland 会话不会影响部署。

DMS 机器额外部署仓库自己的 niri 片段（`.config/linux/dms/niri-repo.kdl` → `~/.config/niri/niri-repo.kdl`，只含键位）和本机屏幕文件（`<平台>/outputs.kdl` → `~/.config/niri/outputs.kdl`）。按方案 B，仓库屏幕文件是 DMS 机器的权威配置：`dms-niri-setup` 把 `outputs.kdl` include 到所有 `dms/*.kdl` 之前，把键位片段 include 到所有 `dms/*.kdl` 之后；不覆盖 `config.kdl` 的其它内容，也不改写 `dms/outputs.kdl`。逐键取舍表与「不安装清单」见 `.config/linux/dms/README.md`（根 README 同名一节）。

Wayland 自动色温固定使用 `gammastep`；命令缺失时自启动脚本打印提示并跳过，不回退其它色温程序。夜间使用温和色温 5500K（默认 4800K 会把外接屏压得过暗），亮度保持上限 `-b 1.0:1.0`（gammastep 亮度范围 0.1~1.0，无法提亮）；所有平台（含 aarch64 MediaTek）统一启用。

Waybar 亮度模块（`backlight`）仅用于 aarch64（MediaTek 笔记本有背光设备）：共享的 `.config/linux/waybar/config` 不含该模块（x86/桌面无背光不显示），aarch64 专用变体 `.config/linux/waybar/config.aarch64` 在 `modules-right` 加入 `backlight`。`install.sh` 通过 `install_waybar_config_for_platform()` 按 `arch` 选择部署对应版本（其余 `style.css`/`mocha.css`/`README.md` 两平台共用）。

## 平台配置

公共配置（input/layout/blur/window-rule/binds 等）放在 `.config/linux/niri/common.kdl`，**不含任何 `output`**。每台机器的屏幕单独放在该平台目录的 `outputs.kdl`。平台 `config.kdl` 只 `include "outputs.kdl"` 和 `include "../common.kdl"`；aarch64 还在 include 之后覆盖全局透明度 / blur 与钉钉不透明。

| 机器 | 屏幕文件 | 布局 |
| --- | --- | --- |
| Ubuntu x86_64 桌面（当前环境） | `.config/linux/niri/ubuntu_x64/outputs.kdl` | DP-1 Dell D2421DS 左、HDMI-A-2 AOC Q24P1W1 右，均为 `2560x1440@59.951`、scale 1.25、右屏 `x=2048` |
| Ubuntu aarch64 笔记本 | `.config/linux/niri/ubuntu_aarch64/outputs.kdl` | eDP-1 `2880x1800@120` scale 2.0 在左；DP-2 AOC U27U2G6R4B `3840x2160@59.997` scale 2.0 在右，`x=1440` |
| Fedora x86_64 桌面（DMS） | `.config/linux/niri/fedora_x64/outputs.kdl` | 双屏上下布局：DP-3 AOC U27U2G6R4B `3840x2160@59.997`、scale 2（逻辑 1920x1080）在上 `x=0 y=0`；DP-2 BOE 0x0B17 笔记本屏 `2560x1600@240.000`、scale 1.5（逻辑 1706x1066）、VRR 开启，居中放在 AOC 正下方 `x=107 y=1080`。仅 DMS 机器部署，作为 `~/.config/niri/outputs.kdl` 权威屏幕配置 |

Fedora x64 还在 `fedora_x64/proxy.conf` 中提供代理环境变量模板，代理地址由本机 `~/.config/dotfiles/proxy_env` 注入，部署到 `~/.config/environment.d/proxy.conf`。详见 `.config/linux/dms/README.md` 的「桌面身份与代理」。

非 DMS 的 Ubuntu 上，`install.sh` 把 `outputs.kdl`、`common.kdl` 和改写过 include 的 `config.kdl` 复制到 `~/.config/niri/`。DMS 机器不覆盖 `config.kdl` 和 `dms/outputs.kdl`，只部署本机 `~/.config/niri/outputs.kdl`，并由 `dms-niri-setup` 在所有 `dms/*.kdl` 之前 include 它，使仓库屏幕配置优先。没有对应平台文件的机器保持 live 屏幕不动。

新增机器时增加平台目录和 `outputs.kdl`，再在 `niri_platform_key` 里映射；不要把 output 写回 `common.kdl`。用 `niri validate -c <平台 config.kdl>` 验证。

## 配置验证

仓库只负责配置部署，不创建或检查显示管理器的 niri 会话入口。配置可使用以下命令验证：

```bash
command -v niri
niri --version
niri validate -c ~/.config/niri/config.kdl
```

## 快捷键映射

| Awesome 习惯 | niri 动作 |
| --- | --- |
| `Mod+Return` | 打开终端：默认 foot，缺失时回退 Alacritty |
| `Mod+e` | 打开文件管理器：Dolphin → 系统默认 → Nautilus/Thunar/PCManFM → Yazi |
| `Mod+c` | 启动 launcher：优先 `fuzzel`，缺失时回退 `rofi-launch` |
| `Mod+q` | 关闭当前窗口 |
| `Mod+Alt+l` | 锁屏：swaylock（复用当前壁纸） |
| `Mod+Shift+w` | 随机切换 Wayland 壁纸 |
| `Mod+o` | 显示/关闭 niri overview 总览 |
| `Mod+Tab` | 切换到焦点历史中的上一个窗口 |
| ``Mod+` `` | 聚焦焦点历史中的上一个 workspace |
| `Mod+Shift+n` | 切换通知免打扰（mako `do-not-disturb` mode，critical 通知保持可见） |
| `Mod+h/l` | 左/右聚焦窗口列（到边界后切到左/右显示器） |
| `Mod+j/k` | 下/上聚焦窗口（到边界后切 workspace） |
| `Mod+Minus/Equal` | 缩小/放大当前列宽 |
| `Mod+Shift+Minus/Equal` | 缩小/放大当前窗口高度 |
| `Mod+Shift+j/k` | 当前列内上下移动窗口 |
| `Mod+Shift+h/l` | 移动当前列到左/右（到边界后自动移到左/右显示器） |
| `Mod+a/d` | 左/右聚焦显示器 |
| `Mod+1..9` | 聚焦指定 workspace |
| `Mod+Shift+1..9` | 移动当前窗口到指定 workspace |
| `Mod+Ctrl+Shift+a/d` | 移动当前 workspace 到左/右显示器 |
| `Mod+Ctrl+F` | 切换浮动 |
| `Mod+f` | 扩展当前列到可用宽度（全屏交给应用内 `F11`） |
| `Mod+m` | 最大化到屏幕边缘 |
| `Mod+s` | 截图标注（slurp 选区 → grim → Satty 标注） |
| `Mod+v` | 剪贴板历史检索（cliphist list → fuzzel 选择 → 写回剪贴板） |
| `Mod+Shift+q` | 退出 niri，会有确认 |

终端、文件管理器、launcher、锁屏、壁纸切换、overview、退出、截图标注等一次性动作均禁用按键重复，避免长按时重复启动或连续切换。窗口/ workspace 间垂直切换使用 `Mod+j/k`（优先切窗口，到边界后切 workspace），workspace 间直接跳转用数字键或 `Mod+滚轮`，不再保留 `Page_Up/Page_Down` 及其 Shift 组合；左右切列统一使用 `Mod+h/l`（到边界后切到左/右显示器）或 `Mod+横向滚轮`，不再保留重复的 `Mod+Alt+h/l`；`Mod+a/d` 仍可作为「显式只切显示器」的补充。

浮动切换、浮动/平铺焦点切换、列标签模式以及窗口并入/移出列等不易从按键直接判断的操作，已在 `Mod+Shift+/` 热键面板中补充中文说明。niri 26.04 会监视配置文件并自动重载，不必绑定热重载快捷键；脚本若要立刻生效再调用 `niri msg action load-config-file`。

## 自启动

niri 只调用一个入口：

```kdl
spawn-sh-at-startup "~/.config/scripts/wayland-autostart"
```

该脚本会逐项检查命令是否存在；缺失时向 stderr 打印提示并继续。实际启动的应用会把最近一次启动的 stdout、stderr 和退出码分别写入 `~/.local/state/niri/autostart/<app>.log`，每次重新启动覆盖对应日志，避免持续累积：

- `waybar`
- `mako`
- `fcitx5`
- `swaybg` 随机壁纸（优先 `~/Pictures/wall`，回退系统 `/usr/share/backgrounds`，镜像 Awesome 会话的 `randomize_wallpaper` 来源）
- `gammastep` 自动色温（`~/.local/state/niri/autostart/gammastep.log`）
- `swayidle`：空闲 10 分钟锁屏，系统主动睡眠前也调用 `lock-wayland`；waybar `idle_inhibitor` 激活期间自动锁屏被抑制。**不自动 DPMS 关屏**（与 DMS 侧 `acMonitorTimeout=0` 基线对齐：niri 在 `power-off-monitors` 期间不回收客户端 dmabuf，实测以 ~3.6 GiB/h 积压 shmem 并触发 OOM，详见 `memory/desktop.md`）；自动挂起也已移除（挂起唤醒瞬间的网络/显示风暴会让 Electron 应用以未捕获的 `net::ERR_INTERNET_DISCONNECTED` 静默退出）。
- KDE 或 GNOME polkit agent（若存在）
- `blueman-applet`、`udiskie -t` 等托盘/辅助服务（若存在）。音量控制不再依赖 `pasystray`：由 waybar `pulseaudio` 模块（左键静音、滚轮调音量、右键 `pavucontrol`）覆盖，因此 niri 会话不残留 XWayland 客户端。
- `wl-clip-persist` + `cliphist` 剪贴板管理：`clipboard-wayland start` 直接启动 `wl-clip-persist --clipboard regular --ignore-event-on-error` 持有当前剪贴板，并以独立的 `wl-paste --watch cliphist store` 记录历史；父脚本监管并共同清理三个子进程。`--ignore-event-on-error` 避免 persist 读新选区失败时把上一份文本写回当前剪贴板（截图刚复制成功、Ctrl+V 仍贴旧文本）。安装版 persist 0.5.0 没有 `--read-timeout` / `--restore-clipboard-on-error`，不要写这两个参数。缺少其中一个依赖时，另一项功能仍可降级运行；`Mod+v` 调用 `clipboard-wayland history`，通过 fuzzel 检索历史并写回剪贴板。`wl-clip-persist` 不在 Ubuntu apt 源，2026-08-29 起由源码编译安装到 `/usr/local/bin`（更新方式：`git pull && cargo build --release` 后覆盖）；`cliphist` 用 apt 安装（0.5.0）。
  - **X11 轮询剪贴板桥（2026-09-07）**：niri + xwayland-satellite 不向 X11 应用送达 Wayland 剪贴板事件，钉钉（CEF 109，XWayland）等 X11 应用粘贴不到截图图片/文本（实测 X11 侧 TARGETS 只有 `UTF8_STRING`，无 `image/png`）。`clipboard-wayland start` 在有 `xclip` + `DISPLAY` 时额外启动一个轮询守护：每 0.5s 探测两侧剪贴板，双向同步文本与 `image/png`、`image/jpeg`、`image/gif`，用内容哈希去抖防止双向回环；同一选区同时有 `image/png|jpeg|gif` 与文本时只同步图片，避免 DMS 截图附带的缓存路径把 `image/png` 清掉（2026-10-08，钉钉因此贴出路径）。缺 `xclip` 或纯 Wayland 会话时自动跳过，不影响其它功能。2026-09-09：所有 `xclip`/`wl-paste`/`wl-copy` 读写套 `timeout --foreground 2`——xclip 在 selection owner 失联时会无限阻塞，桥曾卡在 `xclip -t TARGETS -o` 超过一天，Wayland 侧已有截图但钉钉贴不到。`--foreground` 避免 timeout 把已经 fork 出去持有剪贴板的 xclip/wl-copy 子进程一起杀掉。DMS 机器不启动这条桥。仅在 Ubuntu + DMS 下，`niri-repo.kdl` 单独启动 `clipboard-wayland mirror-images`，把 Wayland 新图片写进 X11；复制文本时先比对 X11 的 UTF8_STRING，内容缺失或过期才补写；同样适用于浏览器的多格式选区，历史仍交给 DMS。

缺依赖不会中断 niri 启动。

#### 禁用 GNOME/X11 遗留 XDG autostart（2026-08-26）

niri 会话经 systemd 集成（`niri.service` → `xdg-desktop-autostart.target`），`systemd-xdg-autostart-generator` 会处理 `/etc/xdg/autostart/` 下的条目。部分发行版条目用 `NotShowIn=` 排除法（如 `NotShowIn=KDE;GNOME;`），niri 不在排除列表中被命中拉起。本仓库用 `Hidden=true` 同名覆盖文件禁用以下四项（部署到 `~/.config/autostart/`，`X-GNOME-Autostart-enabled` 对 systemd 无效）：

- `org.gnome.Evolution-alarm-notify.desktop`（EDS 提醒；同时它是 evolution D-Bus 三件套的触发源）
- `nm-applet.desktop`（网络托盘；waybar network 模块已覆盖，且脚本侧 `run_once_logged nm-applet` 一并移除，消除双启动路径）
- `print-applet.desktop`（打印队列托盘）
- `geoclue-demo-agent.desktop`（地理位置授权代理，无位置类应用时无用）

`at-spi-dbus-bus`（无障碍总线）保留：freedesktop 通用依赖，且有 D-Bus 二次激活路径。EDS 三件套（evolution-source-registry / addressbook-factory / calendar-factory）是 D-Bus activated static 单元，disable 无效，须 live 侧 `systemctl --user mask`（见 memory/niri.md）。

`Mod+Shift+w` 调用 `wallpaper-wayland-next`，先结束当前 `swaybg`，再复用 `wallpaper-wayland` 重新随机选择壁纸；新壁纸路径仍会写入 `~/.local/state/dotfiles/current-wayland-wallpaper`，供锁屏背景复用。

如果 `gammastep` 进程存在但屏幕色温没有变化，先看日志：

```bash
tail -n 80 ~/.local/state/niri/autostart/gammastep.log
gammastep -m drm -p -l 30.6:114.3 -t 6500:5500 -b 1.0:1.0
```

`gammastep` 通过 `wlr-gamma-control` 协议为每个输出注册 gamma 表，但进程启动后不会自动为新接入的输出补注册。`wayland-autostart` 在启动 `gammastep` 时会记录当前 niri 输出数量到 `~/.local/state/niri/autostart/gammastep.outputs`；再次执行时若输出数量变化（热插拔）则自动重启 `gammastep`。热插拔显示器后色温未生效时，手动重新执行 `~/.config/scripts/wayland-autostart` 即可修复。

`lock-wayland` 锁屏主线为 `swaylock`（2026-08-29 起由 apt 提供，Nix profile 侧的 swaylock-effects 已移除；gtklock 方案曾于 2026-08-31 迁入又于 2026-09-02 回退，原因见 logs/trace.md）。脚本优先调用 `/usr/bin/swaylock`，锁屏背景优先复用 `wallpaper-wayland` 记录的当前壁纸；若记录缺失，会尝试从当前 `swaybg -i <图片>` 进程解析图片路径；两者都不可用时才退回 Catppuccin Mocha 的纯色背景 `11111b`。解锁密码来自系统 PAM 账户认证；它不是 GNOME Keyring/KWallet/浏览器保存密码。解锁环配色由 `.config/linux/swaylock/config` 提供：Catppuccin Mocha 蓝 `#89b4fa` 默认环 / 绿 `#a6e3a1` 验证中 / 红 `#f38ba8` 错误，与 niri focus-ring 对齐；swaylock 1.8 主线版不支持 `--effect-blur`（swaylock-effects fork 功能），背景模糊暂不可用。若手动补 `/etc/pam.d/swaylock`，使用 PAM 的 `include` 控制语法：

```pam
auth include common-auth
account include common-account
session include common-session
```

## 终端入口

`Mod+Return` 调用 `~/.config/scripts/terminal-wayland`：

- **全平台（含 x86_64）** — 默认使用 `foot`（Wayland 原生终端，字体/透明度/快捷键/主题与 shared Alacritty 观感对齐）；`alacritty` 仅在 foot 缺失时回退（2026-08-29 起由 apt 提供，不再特判 Nix profile 路径）

2026-08-31 起 niri/Wayland 会话默认终端统一为 foot。此前仅 aarch64+Wayland 优先 foot（mtgpu 下 alacritty 0.18.0-dev 在缩放输出内屏 2x 字形损坏、foot 渲染正常），其他平台优先 alacritty；现全平台统一 foot 优先，aarch64 行为不变。

历史上 aarch64 终端优先级历经多次调整：曾因 mtgpu 字形问题优先 `kitty`（foot 兜底），后因用户以外接屏为主、alacritty 显示正常而改回 alacritty 全平台默认；现因 foot 字体配置已对齐 alacritty 观感、且 foot 在 Wayland 渲染更稳定，恢复并推广为全平台 foot 优先。

兜底终端采用 alacritty（普通冷启动，Wayland-only）。历史上曾用 kitty 作兜底，并实现「常驻单实例 + `kitty @ launch --type=os-window`」快速开窗（冷启动 ~1.5s → 开窗 ~0.4s），但常驻实例维护成本高（残留 socket 导致 bind 失败的恶性循环、登录需多开一个常驻窗口）价值有限，已整体移除 kitty 改回 foot 兜底；foot 上位的现在由 `terminal-wayland` 直接 `exec foot`。

## 浏览器入口

Google Chrome 不会自动检测 Wayland，默认走 X11（ozone/x11）平台，在纯 Wayland 会话（无 `$DISPLAY`）里直接运行会报 `Missing X server or $DISPLAY`。用 `~/.config/scripts/browser-wayland` 启动浏览器：Wayland 会话下会自动追加 `--ozone-platform=wayland --enable-wayland-ime` 走原生 Wayland（保留 HiDPI 缩放，`--enable-wayland-ime` 让 Chrome 接入 fcitx5 的 text-input-v3 以支持中文输入），X11 会话下则原样透传、不加这些 flag。脚本自动在 `google-chrome-stable` / `google-chrome` 之间选择可用二进制；两者都缺失时通知并报错。另外，MediaTek mtgpu 驱动在缩放输出下会让 Chrome 合成时整屏横向撕裂，因此 aarch64（`uname -m`）下额外追加 `--disable-gpu-compositing` 关闭 GPU 合成（其它平台保留 GPU 合成以保性能）。

fuzzel（`Mod+c`）走 drun 模式，读的是 desktop 入口而不是直接调包装脚本，因此 `.config/linux/desktop-entries/google-chrome.desktop` 覆盖了系统入口，把 `Exec` 改为调用 `browser-wayland`（含「新建窗口/隐身窗口」子动作），部署到 `~/.local/share/applications/google-chrome.desktop`。这样从 fuzzel 菜单启动的 chrome 同样走原生 Wayland；该覆盖在 X11 Awesome 会话下也会命中，但因为 `browser-wayland` 会按会话透传，X11 下行为不变。`install.sh` 会把脚本与 desktop 入口随其它 Wayland 辅助文件一起部署。

### Trae CN（Electron IDE）

Trae CN 是 Electron 应用，与 Chrome 同类：默认走 X11 平台，纯 Wayland 会话下直接启动报 `Missing X server or $DISPLAY`。`~/.config/scripts/trae-cn-wayland` 包装脚本在 Wayland 会话下追加 `--ozone-platform=wayland --enable-wayland-ime --enable-features=WaylandWindowDecorations`（`--enable-wayland-ime` 提供 Fcitx5/Rime 输入法支持，`WaylandWindowDecorations` 让合成器绘制标题栏），X11 会话原样透传。同样用 `.config/linux/desktop-entries/trae-cn.desktop` 覆盖系统入口，`Exec` 改调 `trae-cn-wayland`，部署到 `~/.local/share/applications/`，fuzzel 菜单即走 Wayland。

### Obsidian（Electron，`/opt/Obsidian`）

Obsidian 位于 `/opt/Obsidian/obsidian`（1.13.7）。两平台共用该路径但安装物不同：x86_64 用官方 deb（`/opt` 归 root，需 sudo 安装），aarch64 上游**不发 deb**（obsidian-releases 的 arm64 只有 AppImage / tar.gz），由官方 `obsidian-<ver>-arm64.tar.gz` 解压到同一路径填充（本机 `/opt` 属主是 rikoo，解压无需 sudo）：

```bash
curl -L -o /tmp/obsidian.tar.gz \
  https://github.com/obsidianmd/obsidian-releases/releases/download/v1.13.7/obsidian-1.13.7-arm64.tar.gz
tar -xzf /tmp/obsidian.tar.gz -C /tmp
mkdir -p /opt/Obsidian && cp -a /tmp/obsidian-1.13.7-arm64/. /opt/Obsidian/
```

`~/.config/scripts/obsidian-wayland` 在 Wayland 会话下追加 `--ozone-platform=wayland --enable-wayland-ime --disable-vulkan`：原生 Wayland 保留 HiDPI 缩放；`--enable-wayland-ime` 提供 Fcitx5/Rime 输入法支持；`--disable-vulkan` 为必需——新版在 Wayland 会话下自动选 ozone-wayland，但默认 Vulkan 路径与 Wayland surface factory 不兼容，gpu 进程报错后不弹窗（直接裸 exec `/opt/Obsidian/obsidian` 会启动即退出，已实测 2026-09-02）。新 Chromium（≥ 13x）默认 text-input v3，不再需要 AppImage 时代加的 `--wayland-text-input-version=3`。X11 会话原样透传。二进制缺失时 wrapper 会 `notify-send` + stderr 提示并退出 127，不再静默失败（`OBSIDIAN_WAYLAND_BIN` 是给测试用的路径覆盖钩子）。`.config/linux/desktop-entries/obsidian.desktop` 提供 fuzzel 入口（`Exec` 走 wrapper）；`.config/linux/desktop-entries/md.obsidian.Obsidian.desktop`（`Hidden=true`）隐藏系统入口，避免 fuzzel 出现第二个 "Obsidian"。

2026-09-26 本机（aarch64 / MediaTek mtgpu）实测两件事：① **静默无窗口的根因**是 wrapper 指向本机不存在的 `/opt/Obsidian`——该版本 wrapper 在 x86_64 机器写入仓库（2026-09-02），2026-09-04 起被 `install.sh` 铺到本机，于是 fuzzel 点开只得到 `exec: /opt/Obsidian/obsidian: not found` + exit 127，而 entry 里 `StartupNotify=false` 让失败完全不可见；② **旧 AppImage 是另一个问题**：4 月的 `~/AppImages/obsidian.appimage`（Electron 33 / Chromium 130，asar 虽被自动更新到 1.13.7）在 mtgpu 的 EGL 上 ANGLE `eglCreateContext failed` → GPU 进程反复崩溃 → `GPU process isn't usable. Goodbye.` 直接退出（试过原生 Wayland、XWayland、`--disable-gpu-compositing`、`--use-angle=gl`/`swiftshader`、`--disable-gpu`、`--no-sandbox`、`--in-process-gpu`、Mesa EGL 覆盖、`--render-node-override` 均无窗口，X11 路径还 core dump）；换官方 1.13.7 arm64 构建（Chromium 150）后 GPU 进程仍初始化失败但 Chromium 会回退软件渲染，窗口正常出现（`niri msg windows` App ID `md.obsidian.Obsidian`）。结论：**wrapper 的 flag 组合不变，换成官方新构建即可用**。

### ChatGPT（Electron deb）

ChatGPT 桌面版为 deb 安装（`/usr/lib/chatgpt/ChatGPT`，26.901，Chromium 152）。Electron 默认 `--ozone-platform=x11`，在 niri 下以 XWayland 运行，fcitx5 只能走 XIM——XIM preedit 不同步会在 ChatGPT 的 React 输入框里出现"打一半就上屏"和多余空格（2026-09-07 实测）。`~/.config/scripts/chatgpt-wayland` 在 Wayland 会话下追加 `--ozone-platform=wayland --enable-wayland-ime` 走原生 Wayland（Chromium 152 默认 text-input v3，fcitx5 经 niri 正常服务），X11 原样透传。`.config/linux/desktop-entries/chatgpt.desktop` 覆盖系统入口，`Exec` 走 wrapper；与 Obsidian 不同，本应用无需 `--disable-vulkan`（已实测，2026-09-07）。

## 窗口规则

- 全局窗口默认启用 0.88 透明度和 niri 背景模糊，并设置 `draw-border-with-background false`，避免半透明窗口聚焦时把蓝色 focus ring 背景透出来。透明由各应用自身透明度（如 alacritty 的 `background_opacity 0.82`）与全局 0.88 叠加。同一全局规则还通过 `popups { background-effect { blur true } }`（niri 26.04）为应用弹出菜单（下拉、右键菜单等）启用背景模糊；popup 效果默认 non-xray（模糊下层窗口而非壁纸），XWayland 应用是否生效取决于其 popup surface 类型。
- Polkit、`pinentry`、`ssh-askpass` 等认证窗口强制浮动并覆盖为 1.0 不透明度，确保密码提示清晰且边界明确。
- `layer-rule` 为 waybar 和 fuzzel 启用背景模糊（`background-effect { blur true }`），弹出层视觉焦点集中。
- 钉钉主窗口默认使用 2/3 列宽并覆盖为 1.0 不透明度，减少 Qt/CEF 经 XWayland 在 mtgpu 上叠加透明合成产生黑块或重绘异常的风险；不强制浮动、不强制聚焦，也不固定输出，会议窗口和对话框仍由应用自身管理（2026-08-29 曾试验钉钉窗口浮动，实测后回退）。aarch64 平台配置在后置的全局 0.90 透明规则之后再次覆盖钉钉为 1.0，确保最终生效。
- 启用 focus-follows-mouse（2026-08-31 用户决策）：指针进入哪个窗口即聚焦哪个窗口，配合 scrollable columns 横向滑动更顺手；同日加 `max-scroll-amount="0%"` 禁止聚焦引发的视图滚动跟随——鼠标靠近屏幕边缘不会把视图滚走，只有完全可见的窗口会被 hover 激活。2026-08-29 曾禁用（当时为使用偏好），与钉钉 @ 候选框消失无关（该问题已由 `open-focused false` 修复）；若弹层异常复发，先复查钉钉 open-focused 规则而非本项。显式切换焦点仍用 `Mod+h/l/j/k`。
- 钉钉弹窗不抢焦点：event-stream 实测钉钉各弹窗（@ 候选框、菜单、预览等）是 XWayland 受管窗口，map 时 niri 默认把键盘焦点给它们，随后弹窗迅速自毁（@ 候选框表现为出现后立即消失，与鼠标无关）；且弹窗的 X 窗口标题不稳定（同一弹窗先后出现过 `MainMenuPanelView` / `Form` / `com.alibabainc.dingtalk` 等），无法按 title 定向。因此对钉钉 app-id 整体设置 `open-focused false`——该属性只作用于新 map 的窗口，已打开的主窗口不受影响，所有新弹窗从出生起不持有键盘焦点（X11 弹窗「不带输入焦点」的正常模式）。代价：重启钉钉或新开钉钉窗口时不会自动聚焦，需手动点一下。
- 钉钉弹窗（表情面板等）除主窗口外全部浮动：Wayland 与 xwayland-satellite 不翻译 X11 的 EWMH 窗口类型提示（`_NET_WM_WINDOW_TYPE_DIALOG/POPUP_MENU` 等），niri 只自动浮动固定尺寸窗口，resizable 弹窗会平铺成新列——表情面板即因此出现在右侧新窗口。按社区对弹窗大户的标准做法，用 `exclude title=r#"^钉钉|钉钉$"#` 排除标题「钉钉」的主窗口（实测稳定，兼容未读数等前后缀），其余钉钉窗口全部 `open-floating true`；与 `open-focused false` 互不冲突。残余：偶发的同名「钉钉」弹窗会陪主窗口一起平铺。
- Cherry Studio 默认列宽为 2/3 屏，保留较宽的对话阅读区域，同时还能露出相邻列。
- Chrome 默认列宽为 2/3 屏，适合网页阅读和文档页面；透明度和背景模糊不做 Chrome 特例，统一使用全局窗口效果。Chrome 画中画与 firefox PiP 一样浮动显示：PiP 窗口可缩放，不浮动会平铺成新列；标题随 Chrome UI 语言本地化（英文 `Picture in picture` / 中文 `画中画`），规则两种标题都匹配（与 `aerospace.toml` 的 PiP 规则一致）。
- VS Code 默认列宽为 1.0，适合代码、终端和侧边栏同时展开。
- Trae（`trae-cn`）默认列宽为 1.0，与 VS Code 一致，占满整个 workspace 宽度。

钉钉规则在 DMS 机器上的例外（2026-09-28）：DMS 重新生成的 `~/.config/niri/config.kdl` 只 include `dms/*.kdl`，上面钉钉规则所在的 `common.kdl` 不再被加载（`install.sh` 在 DMS 机器也按设计跳过 niri 配置部署），@ 候选框会退化为「闪现即消失」，弹窗也会平铺成新列（主窗口 `Mod+F` 展开后弹窗落到可视区外）。DMS 机器改用 DMS 自管通道重建这套规则（不会被子系统重生成覆盖）：

```bash
# 弹窗不抢焦点（@ 候选框不消失）
dms config windowrules add niri '{"name":"DingTalk popups keep keyboard focus","matchCriteria":{"appId":"^com\\.alibabainc\\.dingtalk$"},"actions":{"openFocused":false},"enabled":true}'
# 钉钉窗口默认浮动（弹窗作为浮层覆盖主窗口）
dms config windowrules add niri '{"name":"DingTalk windows float","matchCriteria":{"appId":"^com\\.alibabainc\\.dingtalk$"},"actions":{"openFloating":true},"enabled":true}'
# 主窗口再改回平铺（必须放在上一条之后）
dms config windowrules add niri '{"name":"DingTalk main window stays tiled","matchCriteria":{"appId":"^com\\.alibabainc\\.dingtalk$","title":"^钉钉|钉钉$"},"actions":{"openFloating":false},"enabled":true}'
```

DMS 规则模型暂无 `exclude` 编辑入口，所以用「通用浮动 + 主窗口标题改回平铺」表达仓库那条 `exclude title` 的语义：niri 按出现顺序处理规则、后面的规则覆盖前面的，而同一条 `match` 节点内的 `app-id` 与 `title` 是 AND 关系。代价与仓库配置相同：标题以「钉钉」开头/结尾的弹窗仍会平铺，主窗口进入标题不含「钉钉」的页面时会浮动。用 `dms config windowrules list niri` 查看、`dms config windowrules remove niri <id>` 撤销；规则文件是 `~/.config/niri/dms/windowrules.kdl`（改动前先备份）。

## Portal

`niri-portals.conf` 使用 GNOME/GTK portal 组合：

```ini
[preferred]
default=gnome;gtk;
org.freedesktop.impl.portal.Access=gtk;
org.freedesktop.impl.portal.Notification=gtk;
org.freedesktop.impl.portal.Secret=gnome-keyring;
org.freedesktop.impl.portal.FileChooser=gtk;
```

这样可以继续使用 GNOME portal 的截图/屏幕共享等能力，同时把文件选择器固定到 GTK backend，避免当前机器缺少 Nautilus 时出现文件选择器不可用。

主 niri 会话必须通过 `niri --session` 启动；该参数会把会话环境导入 systemd/D-Bus 并启动 niri 需要的 D-Bus 服务。仅使用 `Exec=niri` 会让 GNOME portal 只注册 Settings、缺少 ScreenCast 接口，表现为 `CreateSession failed`，钉钉会议 SDK 的原生 Wayland/PipeWire 捕获也会失败。修改 display manager 的 session entry 后需要注销并重新登录才能生效。

`wayland-autostart` 不再直接按进程是否存在来启动 portal：旧 portal 可能跨会话存活，或者在 niri 注册 ScreenCast 兼容服务前过早启动并永久停留在 Settings-only 状态。脚本会等待 `org.gnome.Mutter.ScreenCast` D-Bus 名称出现，再依次重启 `xdg-desktop-portal-gnome.service` 和 `xdg-desktop-portal.service`，最后确认 backend 已暴露 ScreenCast 接口。处理结果按 `NIRI_SOCKET` 记录在 `~/.local/state/niri/autostart/portal.niri-session`，同一 niri 会话重复执行脚本时不会无故中断正在使用的 portal；详细日志在同目录的 `portal.log`。

## 钉钉屏幕共享

Wayland 下钉钉会议共享只显示鼠标、画面全黑时，优先确认 PipeWire / WirePlumber / xdg-desktop-portal 正常运行。钉钉 `8.2.8.260904001` 起，x86_64 与 aarch64 的会议 SDK `libmeeting_sdk.so` 都内置了原生 Wayland/PipeWire 捕获；保留真实 `XDG_SESSION_TYPE=wayland` 与 `WAYLAND_DISPLAY` 即可。x86_64 + `8.2.8.260904001` 已实测可用，仓库不再保留旧的 X11 LD_PRELOAD 抓屏回退。

Qt/CEF 界面仍由 `QT_QPA_PLATFORM=xcb` 和默认 ozone=x11 跑在 XWayland，不会切换 CEF 的原生 Wayland 后端。这与会议 SDK 的原生捕获互不干扰。

日常启动可直接使用 `Mod+C` 打开应用启动器并选择钉钉。仓库通过用户级 `.config/linux/desktop-entries/com.alibabainc.dingtalk.desktop` 覆盖系统入口，以 `env GTK_IM_MODULE=fcitx /opt/apps/com.alibabainc.dingtalk/files/Elevator.sh %u` 启动：官方 `Elevator.sh` 已设置 `QT_QPA_PLATFORM=xcb`、钉钉运行库路径及自带 `libgbm.so`/`libcef.so` preload，可配合 niri portal 时序修复完成原生 Wayland/PipeWire 共享；进程级 `GTK_IM_MODULE=fcitx` 则让钉钉内嵌 CEF 109（通过 `libgtk-3` X11 后端）加载 `im-fcitx5.so` 走 D-Bus，避免全局清除 `GTK_IM_MODULE` 后回退到 `im-xim.so`（一旦 `xwayland-satellite` 崩溃重启导致 fcitx5 丢失 `:1` X11 连接，或触发 `fcitx5#1641` XIM sync 竞争死锁，就会出现 Qt 搜索框能输中文而 CEF 聊天框/文档无法输入中文的问题），同时不会触发 fcitx5 的 Wayland 全局环境变量自检警告。

`dingtalk-wayland` 只保留为排障脚本，不再启动钉钉。需要检查 ScreenCast/PipeWire 或安全清理残留进程时使用：

```bash
~/.config/scripts/dingtalk-wayland status
~/.config/scripts/dingtalk-wayland stop
```

`stop` 会通过 `/proc/<pid>/exe` 精确查找当前用户的 `com.alibabainc.dingtalk` 与 `tblive`，先发送 SIGTERM 并最多等待 5 秒；仍存活时再发送 SIGKILL（钉钉作为 Electron 应用常响应慢）。清理后请再用 Mod+C / 官方 `Elevator.sh` 启动。portal 的启动顺序仍由 `wayland-autostart` 统一管理，排障脚本不会自行重启 portal，也不再使用可能误杀诊断 shell 的宽泛 `pkill -f`。

### 钉钉保持 XWayland 模式

钉钉基于 CEF 109（Chromium 109），默认 ozone=x11，在 niri Wayland 双屏混 DPI（DP-2 scale 1.25、eDP-1 scale 2.0）下走 XWayland 会出现坐标映射错位，表现为鼠标双光标、点击落不到窗口。曾尝试在 Wayland 会话下切原生 Wayland 后端解决该问题，但实测 CEF 109 的 Wayland 后端有两个不可接受的缺陷：

1. **搜索崩溃**：点击搜索创建新 webview 时渲染进程必崩，crash dump 在 `~/.config/DingTalk/dump/8.1.1-Release.6020301/`，日志表现为 `CefExecuteProcess exit_code<<0` + `active_to_render_terminated`。
2. **缩放不动态更新**：多 output 混 DPI 下 `deviceScaleFactor` 不动态更新，内屏 scale 2.0 不生效，钉钉内容在外屏正常、在内屏过小且 `--force-device-scale-factor` 在 Wayland 下无效。

因此钉钉保持 XWayland 模式（不追加 ozone/wayland 相关 flag），坐标错位问题改为通过使用习惯规避（避免窗口跨屏）。这不妨碍会议 SDK 使用原生 portal/PipeWire 捕获。aarch64 额外保留 `--disable-gpu-compositing`（与 Chrome 一致，规避 mtgpu 缩放输出撕裂，XWayland 下同样有效）。

Qt 模块（系统托盘、文件选择器、通知）保留 `QT_QPA_PLATFORM=xcb`：钉钉自带的 Qt 插件依赖 xcb，切到 wayland 会导致托盘和文件对话框失效。

## 截图标注

`Mod+s` 调用 `~/.config/scripts/screenshot-wayland`：先用 `slurp` 选取区域，再用 `grim -t ppm` 截图，随后打开 Satty 做涂鸦、箭头、文字等标注，并默认把输出文件名指向 `~/Pictures/Screenshots`。Satty 分支里 `Enter` 保存到文件，复制命令使用 `wl-copy -t image/png`（Satty 用 `sh -c` 执行该字符串，必须显式带 MIME，避免 persist/cliphist 接到无类型或半截数据后把旧文本写回当前剪贴板），文字标注字体显式使用 `Noto Sans CJK SC`，避免 Satty 没有字体 fallback 时中文标注不可见。脚本启动 Satty 前会清掉 `GTK_IM_MODULE`，让 GTK4/Wayland 使用 text-input 输入法路径；不要在这里强制 `GTK_IM_MODULE=fcitx`。Satty 官方 README 说明 IME 已支持，但字体必须覆盖目标字符；如果缺少 `satty`、`grim`、`slurp` 或 `wl-copy`，脚本会直接失败并用通知提示缺少的依赖，不再回退到其它标注工具。`Ctrl+Print` 和 `Alt+Print` 继续保留 niri 原生的整屏/当前窗口截图。

## 验证

```bash
niri validate -c .config/linux/niri/ubuntu_x64/config.kdl
niri validate -c .config/linux/niri/ubuntu_aarch64/config.kdl
./tests/niri_config_test.sh
```

进入 niri 后：

```bash
niri msg outputs
niri msg workspaces
```

## 回退

在登录界面重新选择 AwesomeWM 即可。这个试用配置不删除 Awesome、picom 或 X11 配置。
