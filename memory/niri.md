# niri / Wayland

## 当前有效基线

### 平台与部署

- 桌面主线是 niri + Wayland，覆盖 x86_64 与 aarch64；AwesomeWM + X11 进入维护模式，仅作 mtgpu 或 Wayland 故障时的回退路径。
- `install.sh` 的部署矩阵：
  - 检测到 `niri` 的机器：部署 Wayland 辅助脚本、desktop entry、portal 偏好、XDG autostart 覆盖和 Foot 配置；这些属于应用包装/会话辅助，不等同于外壳栈。
  - Ubuntu 且未检测到 `dms`：额外部署仓库维护的 niri KDL、Waybar、Mako、Fuzzel、Swaylock 外壳栈。
  - 检测到 `dms` 的 Ubuntu，以及非 Ubuntu 发行版：保留现有 live 的 niri/外壳栈配置，避免覆盖 DMS 或发行版自管文件；Alacritty 同样由 DMS/openSUSE 自管时跳过复制。
  - DMS 机器（不限发行版）额外走仓库的 DMS 接入层：部署 `.config/linux/dms/niri-repo.kdl` 为 `~/.config/niri/niri-repo.kdl`，并运行幂等脚本 `dms-niri-setup`（补 `dms/*.kdl` 的 include、把仓库屏幕 `outputs.kdl` 排在 DMS 片段之前、把仓库键位片段排在最后、`dms setup binds`、重建钉钉窗口规则）。2026-10-06 起有效；逐键取舍与「不安装清单」见 `.config/linux/dms/README.md`。
  - Foot 始终按单文件部署（`foot.ini`、`README.md`），保留 `~/.config/foot` 内第三方文件，例如 DMS 的 `dank-colors.ini`。
- niri 配置维护 `.config/linux/niri/ubuntu_x64/`、`.config/linux/niri/ubuntu_aarch64/` 和公共 `.config/linux/niri/common.kdl`。`common.kdl` 不含 output。每台机器的屏幕在各自的 `outputs.kdl`：Ubuntu x64 桌面是双 2K（DP-1 左、HDMI-A-2 右），Ubuntu aarch64 笔记本是 eDP-1 + DP-2 4K60。Fedora x86_64 桌面（DMS，单屏 DP-3 4K 27 寸）已入库为 `.config/linux/niri/fedora_x64/outputs.kdl`，安装器映射 `fedora_x86_64` → `fedora_x64`。非 DMS 机器复制整份平台配置；DMS 机器只部署 `~/.config/niri/outputs.kdl`，并让它排在所有 `dms/*.kdl` 之前作为仓库权威屏幕配置，不改 `dms/outputs.kdl`。
- 仓库只负责配置部署，不安装 niri、DMS 或其它桌面软件，也不创建显示管理器 session entry。当前会话类型不影响安装器是否部署 niri 辅助文件。

### 包来源与组件边界

- Ubuntu x64 当前 niri / xwayland-satellite 走 avengemedia/danklinux PPA；niri session entry 使用绝对路径 `/usr/bin/niri-session`，避免 PATH 命中旧 Nix 版本。
- niri 不复用 `picom`、`xrandr`、`xinput`、`feh`、`xautolock`；对应职责由 niri output/input、Wayland 合成、`swaybg`、`swayidle`/`swaylock` 承担。
- Wayland 主线使用 Fuzzel + Catppuccin Mocha + CJK 字体，Rofi 仅作 fallback。终端统一优先 Foot，缺失时回退 Alacritty。
- Satty 通过 `cargo install --git https://github.com/Satty-org/Satty --locked` 安装；`wl-clip-persist` 以源码方式安装到 `/usr/local/bin`，`cliphist` 使用系统包。仓库不再依赖 Nix profile 提供 niri 链路组件。

### 输出布局

- Ubuntu aarch64 笔记本：内屏 eDP-1 为 `2880x1800@120`、scale 2.0、逻辑坐标左侧 `x=0`；外接 DP-2 当前使用 `3840x2160@59.997`（4K60）、scale 2.0、逻辑坐标 `x=1440`。文件是 `ubuntu_aarch64/outputs.kdl`。
- Ubuntu x86_64 桌面（当前环境）：DP-1（Dell D2421DS）左、HDMI-A-2（AOC Q24P1W1）右，均为 `2560x1440@59.951`、scale 1.25，右屏逻辑坐标 `x=2048`。文件是 `ubuntu_x64/outputs.kdl`，DMS 机器上该文件作为仓库权威屏幕配置；不和其他机器共用。接口名漂移时先用 `niri msg outputs` 对照实际名称。
- Fedora x86_64 桌面（当前主机）：双屏上下布局。DP-3 AOC U27U2G6R4B `3840x2160@59.997`、scale 2（逻辑 1920x1080）在上 `x=0 y=0`；DP-2 BOE 0x0B17 笔记本屏 `2560x1600@240.000`、scale 1.5（逻辑 1706x1066）、VRR 开启，居中放在 AOC 正下方 `x=107 y=1080`（2026-10-18 从 DMS 自动生成的右侧 x=1920 布局改为仓库权威上下布局）。文件是 `fedora_x64/outputs.kdl`。 `XDG_CURRENT_DESKTOP=niri:GNOME` 由 DMS 片段 `niri-repo.kdl` 下发，Chrome 等程序依赖它读取 gsettings 代理（2026-10-11 去掉后 Chrome 无法联网，已恢复）。
- 当前 aarch64 外屏 AOC U27U2G6R4B 已稳定提供 4K60（2026-10-06 实测 `niri msg outputs` 中 `3840x2160@59.997` 为 preferred 且运行稳定，VRR 不支持）；不要复用旧 Dell S2721DGF 的 120Hz modeline，否则可能黑屏或无信号。此前 4K30 记录（档位轨迹 1440p60→1080p60→4K30→4K60）已被实测推翻。

## 会话组件与运行规则

### 自启动与外壳

- niri 只调用 `~/.config/scripts/wayland-autostart`。该脚本按命令存在性启动 Waybar、Mako、fcitx5、壁纸、gammastep、swayidle、polkit agent、可选的 blueman/udiskie，并把最近一次启动日志写入 `~/.local/state/niri/autostart/`。
- gammastep 使用 5500K 的温和夜间色温和 `-b 1.0:1.0`；不启用托盘 indicator。`gammastep-indicator.service` 若全局 enabled，需用 `systemctl --user mask`，仅 disable 不足以阻止冲突。
- swayidle 在空闲 600 秒后锁屏并在 `before-sleep` 前锁屏；waybar idle inhibitor 会整体抑制这条链。不再自动执行 `niri msg action power-off-monitors` 关屏（与 DMS 侧 `acMonitorTimeout=0` 基线一致，规避 niri 在 DPMS off 期间持续积压 dmabuf/shmem 触发 OOM）。自动挂起不作为当前方案。
- niri 通过 systemd 集成拉起 XDG autostart，因此仓库用 `Hidden=true` 覆盖 GNOME/X11 遗留入口。当前仓库覆盖 Evolution alarm、nm-applet、print-applet 和 geoclue demo agent；`at-spi-dbus-bus` 保留。EDS 的 D-Bus activated 单元需要 live 侧 mask + stop，单纯 disable/stop 不可靠。

### 剪贴板与输入法

- `clipboard-wayland start` 统一管理 `wl-clip-persist`、`cliphist` watcher 和 X11 轮询桥；`Mod+V` 打开历史，`Mod+Shift+V` 保留给浮动/平铺焦点切换。
- 在有 `xclip` 和 `DISPLAY` 时，轮询桥每 0.5 秒双向同步文本及 PNG/JPEG/GIF，使用内容哈希去抖；同一选区同时有图片和文本时只同步图片（`wl-copy` / `xclip -i` 会替换整个 selection，DMS 截图附带的缓存路径否则会清掉 `image/png`，钉钉就贴出路径）。读写统一套 `timeout --foreground 2`，防止 X11 selection owner 失联时无限阻塞。纯 Wayland 或缺依赖时桥自动跳过。
- Wayland 输入法变量主要由 im-config 写入 `/etc/environment`，经 `niri-session` 导入 systemd 用户环境；仓库不再重复注入 `QT_IM_MODULE` 等变量。`GTK_IM_MODULE` 与 `QT_IM_MODULE` 由 `wayland-autostart`（非 DMS）和 `niri-repo.kdl` 的 `spawn-sh-at-startup`（DMS）从 systemd 用户环境一并清除，让 GTK/Qt 都走 Wayland text-input-v3，只留 `XMODIFIERS=@im=fcitx` 给 XWayland/XIM；fcitx5 5.1+ 检测到任一残留就会弹"推荐不设置 GTK_IM_MODULE 和 QT_IM_MODULE"提示。Satty 启动前也必须 `unset GTK_IM_MODULE`。
- `ZDOTDIR` 和 `skip_global_compinit=1` 由安装器幂等写入 `~/.zshenv`，避免 niri spawn 的终端触发 Ubuntu 全局 compinit。

### 应用包装与入口

- Chrome、Trae CN、Obsidian、ChatGPT 通过 Wayland wrapper 在 Wayland 会话添加 ozone/IME 参数；X11 会话原样透传。对应 desktop entry 也走 wrapper。
- 钉钉保持 CEF 109 的 XWayland 模式，以规避多屏混 DPI 下原生 Wayland 的坐标和缩放问题；会议 SDK 仍使用原生 portal/PipeWire 捕获。日常启动走官方 `Elevator.sh`，仓库的 `dingtalk-wayland` 只用于检查 ScreenCast/PipeWire 状态和精确清理残留进程。
- niri 侧对钉钉设置 2/3 列宽、1.0 不透明度和 `open-focused false`；除主窗口外的钉钉弹窗浮动。aarch64 关闭 blur 并使用 0.90 全局透明度，钉钉再次覆盖为 1.0。
- DMS 机器上 live `config.kdl` 由 DMS 重新生成、只 include `dms/*.kdl`，仓库 `common.kdl` 不参与；钉钉规则改用 DMS 自管通道维护（`dms config windowrules add niri ...`，落在 `~/.config/niri/dms/windowrules.kdl`），并由 `dms-niri-setup` 幂等重建（按 appId + action 查重，不重复添加）。
- **DMS 机器的屏幕与键位分别由不同 include 顺序决定**：niri 的 `output` 是 multipart 配置，首个匹配项优先；因此方案 B 要求仓库 `outputs.kdl` 排在所有 `dms/*.kdl` 之前，作为仓库权威屏幕配置。niri 的 `binds {}` 则是后出现的同键绑定覆盖先出现的，所以 `~/.config/niri/niri-repo.kdl` 必须排在所有 `dms/*.kdl` 之后。2026-10-08 按本机 Ubuntu x64 的 live `binds.kdl` 修订（完整表见 `.config/linux/dms/README.md`）：片段声明 `Mod+E`=Thunar、`Mod+S`=`dms ipc call quickCapture screenshot region edit`、`Mod+Tab`=上一个窗口、`Mod+Ctrl+F`=切换浮动、`Mod+Shift+1..9`=移动窗口、`Mod+Shift+A/D`=窗口搬到左/右屏；`Mod+F`（最大化列）、`Mod+H/J/K/L`、`Mod+Shift+H/L`、`Mod+Shift+N`（记事本）不写入片段，沿用 live。`Mod+Space`/`Mod+M`/`Mod+C`/`Mod+Ctrl+C`/`Mod+Shift+W`/`Mod+Alt+L`/`Mod+V`/媒体与亮度键继续让给 DMS；DMS 2.1 的 `binds-next.kdl` 必须排在 `binds.kdl` 之前，`Mod+Shift+Slash` 由仓库片段固定调用 DMS 快捷键面板。
- **DMS 机器不用 spawn 仓库 `wayland-autostart`**（2026-10-06 实测决策）：环境导入由 `niri-session` 做（`systemctl --user import-environment` + `dbus-update-activation-environment --all`），fcitx5 走 XDG autostart（`~/.config/autostart/fcitx5.desktop`），状态栏/通知/锁屏/idle/壁纸/色温/polkit/**剪贴板历史**均由 DMS 提供（`dms clipboard history`，并带 `cliphist-migrate`）；`wl-clip-persist`/`cliphist` 只在非 DMS 的 Wayland 会话需要，DMS 机器不装（Fedora 清单已同步）。需要整份脚本链时再在 `niri-repo.kdl` 加回 `spawn-sh-at-startup "~/.config/scripts/wayland-autostart"`。
- **仅 Ubuntu + DMS + niri 单独镜像图片到 X11**（2026-11-30）：`niri-repo.kdl` spawn `clipboard-wayland mirror-images`。DMS 截图的 `image/png` 留在 Wayland，`xwayland-satellite` 0.8 不把它写成 X11 `CLIPBOARD`，钉钉（XWayland / CEF 109）只能贴到旧文本。镜像在 Wayland 出现 image/png、jpeg、gif 时用 `xclip -t` 写入 X11。复制文本时先比对 X11 的 UTF8_STRING，内容缺失或过期才补写；同样适用于浏览器的多格式选区。去重状态只记 `image <sha256>` 或 `text <sha256>`。清空或空文本时，仅当自己的 `xclip` 仍是 `CLIPBOARD` 主人才释放。不回写 Wayland，也不启动 persist / cliphist。niri 进程没有 `DISPLAY`，脚本会从 systemd 用户环境等待实际显示号。连续回送的同图按上次成功写入的 sha256 跳过：卫星读到新的 X11 `image/png` 后会推回 Wayland，不去重就会两边抢 `CLIPBOARD` 主人。`wl-paste --watch` 后不能加 `--`（wl-clipboard 2.2 会把它当成选项并退出）。
- **DMS 机器设置基线（2026-10-06，由 `.config/linux/dms/settings.txt` + `dms-niri-setup` 幂等下发）**：`acLockTimeout=600`（DMS 默认 0=Never，会丢掉仓库的自动锁屏基线；`IdleService.qml` 读这两个键，AC 组）/ `acMonitorTimeout=0`（**故意不自动关屏**，2026-11-05 定位到 niri 在 DPMS off 期间以 ~3.6 GiB/h 积压 dmabuf/shmem 并触发 OOM，详见 `memory/desktop.md`）/ `useAutoLocation=false`（本机 GeoClue2 不可用，避免反复重试）、`touchpadDragLock=true`（对齐仓库 input 的 drag-lock）、夜灯 `night.temperature=5500` + `night.enabled=true`（对齐 gammastep 5500K；它在 session 状态里，走 `dms ipc call night` 而不是 `settings set`）。其余界面偏好留在 DMS GUI / `dms backup create|restore`；`settings set` 只能改 `settings.json`（SettingsData），`wallpaperCyclingEnabled`/`nightMode*`/`displayGamma` 这类在 `session.json`，需 GUI 或专用 IPC。无电池机器不写 battery* 超时组。
- DMS 机器不安装 `waybar`/`mako`/`fuzzel`/`swaylock`/`swayidle`/`swaybg`/`gammastep`/`polkit-gnome`/`brightnessctl`/`playerctl`（均由 DMS 接管，双开会互相抢）：Fedora 的 `niri` 包会把 `waybar`/`swaylock`/`alacritty`/`fuzzel` 作为 weak dependency 拉进来，需 `sudo dnf install --setopt=install_weak_deps=False` 或事后 `dnf remove`。清单与「不安装清单」同步在 `.config/linux/packages/dnf.txt` 注释与根 README。
- 2026-09-28 已重建的钉钉三条（弹窗不抢焦点 `wr_1790561384874988781`（`open-focused false`）、窗口默认浮动 `wr_1790561738805679306`（`open-floating true`）、主窗口标题 `^钉钉|钉钉$` 改回平铺 `wr_1790561738813023192`）现由 `dms-niri-setup` 幂等重建（按 appId + action 查重）；顺序必须保持通用浮动规则在前、主窗口平铺在后（niri 按顺序处理、后者覆盖前者），DMS 无 `exclude` 编辑入口，用后两条正向规则表达仓库 `exclude title` 语义。

## 当前键位与视觉约定

- 主导航：`Mod+h/l` 切列，`Mod+j/k` 切窗口/到边界后切 workspace；`Mod+Tab` 返回焦点历史窗口，`Mod+grave` 返回焦点历史 workspace。
- `Mod+Space` 在 1/2 与 2/3 列宽间循环（**DMS 机器例外**：`Mod+Space` 是 DMS spotlight，列宽循环用 DMS 的 `Mod+R`）；非 DMS 机器上 `Mod+F` 扩展列宽、`Mod+s` 走 Satty、`Mod+Shift+N` 切免打扰、`Mod+h/j/k/l` 到边界后跨屏/跨 workspace。**DMS 机器（2026-10-08）**：`Mod+F` 最大化列，`Mod+Ctrl+F` 切换浮动，`Mod+H/J/K/L` 与 `Mod+Shift+H/L` 停在本屏，`Mod+Shift+A/D` 把窗口搬到另一块屏，`Mod+E` 开 Thunar，`Mod+S` 走 `dms ipc call quickCapture screenshot region edit`，`Mod+Shift+N` 是 DMS 记事本。`Mod+Alt+l` 在非 DMS 机器锁屏；`Mod+o` 是 overview。
- niri 26.04 已默认监视配置文件并自动重载，不增加专用热重载键。一次性动作应设置 `repeat=false`，连续的音量、亮度和尺寸调整保留按键重复。
- 全局窗口默认 `opacity 0.88` + blur；弹出菜单、Waybar 和 Fuzzel 使用背景模糊。aarch64 平台关闭 blur，以降低 mtgpu 负担。
- 壁纸优先 `~/Pictures/wall`，回退 `/usr/share/backgrounds`；锁屏使用当前壁纸，找不到时回退 `11111b`。锁屏主线为 swaylock，不再使用 gtklock。

## 历史决策与已废弃方案

- DMS 适配前曾以“Ubuntu x64 不装 DMS、Waybar + Mako + 脚本链”为基线；该决策已被 2026-09 的实际 DMS 环境取代。现在应以“Ubuntu 且无 DMS 部署外壳，DMS 机器保留自管配置”为准。
- niri 链路曾依赖 Nix/nixGL；2026-08-29 已迁移到 Ubuntu 包/PPA 和手工安装的 Satty、wl-clip-persist。排查运行版本时优先检查 session entry 和 `systemctl --user show niri.service -p FragmentPath`。
- gtklock 方案曾短期加入，后因用户决策于 2026-09-02 整体回退到 swaylock；不要恢复 gtklock 的配置或测试。
- aarch64 外屏曾使用 Dell S2721DGF 的 120Hz modeline；显示器更换为 AOC U27U2G6R4B 后该 modeline 已废弃。
- `focus-follows-mouse` 曾因钉钉弹窗问题短暂关闭，实测与问题无关；当前按用户偏好重新启用，并用 `max-scroll-amount="0%"` 禁止 hover 导致视图滚动。
- 钉钉旧版本曾需要 X11 LD_PRELOAD 屏幕共享 hook；当前版本已内置 Wayland/PipeWire capturer，hook 源码已删除，不应重新加入排障主线。

## 排障入口

- niri 配置：`niri validate -c ~/.config/niri/config.kdl`。钉钉 @ 候选框闪现即消失时，先跑 `dms config windowrules list niri` 确认钉钉 `open-focused false` 规则在生效集里（DMS 机器规则在 `~/.config/niri/dms/windowrules.kdl`，仓库 `common.kdl` 已被 DMS 配置取代、不再被 include）。
- 输出缩放：`niri msg outputs`，确认接口名、当前 mode 和 scale 是否命中平台 KDL。
- portal/屏幕共享：确认 `niri --session`、PipeWire、WirePlumber 和 xdg-desktop-portal；钉钉排障使用 `~/.config/scripts/dingtalk-wayland status`，不要用它作为日常启动器。
- gammastep：查看 `~/.local/state/niri/autostart/gammastep.log`；热插拔输出后可重新执行 `~/.config/scripts/wayland-autostart`。
- 剪贴板：检查 `clipboard-wayland start`、`wl-clip-persist`、`cliphist` 和 X11 桥；桥只在 `xclip + DISPLAY` 条件满足时运行。
- fcitx/GTK：先查 `systemctl --user show-environment`、`/etc/profile.d/fcitx5.sh` 和 `niri-session` 导入链，再查 Fcitx5 的 `/proc/<pid>/environ`。2026-10-29 核对 5.1.23 上游 `waylandmodule.cpp::selfDiagnose()`：通知读取**自身进程环境**，不是 systemd 当前环境；此前相反结论已纠正（历史 trace 保留）。DMS+niri 通过 `niri.service.d/10-input-method.conf` 在 niri 启动前清理 manager 环境，并用 `UnsetEnvironment` 清理 niri 环境，避免 XDG autostart 与异步清理竞态。安装后下次登录生效，不重启当前桌面；验证需确认 Fcitx5 进程两变量均不存在、通知不再出现。
