# dotfiles

[![License: MITNC-1.1](https://img.shields.io/badge/License-MITNC--1.1-red.svg)](https://github.com/the-shop/mitnc/blob/v1.1/LICENSE)

macOS 下的 Zsh、Fish、Git、Vim 和 Conda 配置。

## 结构

```text
dotfiles/
├── install.sh
├── Brewfile
├── configs/
│   ├── .zshrc
│   ├── .zprofile
│   ├── .zsh_scripts
│   ├── config.fish
│   ├── .gitconfig
│   ├── .gitignore_global
│   ├── .vimrc
│   └── .condarc
└── scripts/
    ├── link_icloud.sh
    ├── link_fish.sh
    ├── link_obsidian.sh
    ├── clear_vscode_cache.sh
    ├── clean_icon_cache.sh
    ├── remove_localized.sh    # 手工清理 .localized
    ├── delocalize-guard.c     # 常驻守护的源码（编译成 bin/）
    ├── refresh-finder.m       # 清理后刷新 Finder
    ├── localized_guard.sh     # 编译 + 安装守护
    └── bin/                   # 编译产物，已 gitignore
```

## 安装

```bash
./install.sh
```

安装器会链接核心配置：

- Zsh: `~/.zshrc`、`~/.zprofile`、`~/.zsh_scripts`
- Fish: `~/.config/fish/config.fish`
- Git: `~/.gitconfig`、`~/.gitignore_global`
- Vim: `~/.vimrc`
- Conda: `~/.condarc`

并安装「系统文件夹保持英文」的常驻守护（见下文）。

已有配置会暂存到 `$TMPDIR/dotfiles-install.*`。安装成功后立即删除临时文件；安装失败时自动恢复原配置。正确的符号链接会直接跳过，如果目标是目录则拒绝删除。

Git 提交使用 GitHub noreply 邮箱，可以保留 GitHub 账号关联，同时不公开真实邮箱。

### 参数

```text
--dry-run        只显示将要执行的操作
--yes            跳过交互询问
--with-icloud    创建 ~/iCloud
--with-obsidian  创建 ~/Obsidian
--all             启用所有可选链接
```

例如：

```bash
./install.sh --dry-run --all
./install.sh --yes --with-icloud
```

也可以只安装 Fish 配置：

```bash
./scripts/link_fish.sh
```

## 系统文件夹显示英文

系统语言是中文时，Finder 会把 Desktop、Documents、Downloads 这些自带文件夹显示成
桌面、文稿、下载。真实文件名一直是英文，翻译来自
`/System/Library/CoreServices/SystemFolderLocalizations/zh_CN.lproj`，而 Finder 只有在
文件夹里存在一个空的隐藏标记 `.localized` 时才套用翻译。所以让文件夹保持英文的唯一办法
就是让这个标记始终不存在——它不是一个可以关掉的偏好设置。

麻烦在于 macOS 自己会把它写回来：系统更新/安装时，标准文件夹里的 `.localized` 会被重新
写入（本机 `/Applications`、`/Library`、`/Users`、`/System` 下的标记时间戳都与系统安装
时间完全一致），于是文件夹又变回中文。所以除了手工脚本，还有一个常驻守护。

### 在新电脑上

```bash
xcode-select --install                                   # 没有编译工具时先装
git clone git@github.com:mikukko/dotfiles.git
cd dotfiles
./install.sh                                             # 就这一条
```

`install.sh` 会顺带把守护装好：链接配置 → 编译 `scripts/bin/delocalize-guard` → 安装
LaunchAgent 并立即清一次现有的 `.localized` → 跑自检。

plist 记录了仓库的绝对路径。移动仓库后，重新运行
`./scripts/localized_guard.sh` 即可。机器上还没有 `cc` 时 `install.sh` 会跳过守护
并提示，装好 Xcode Command Line Tools 后再单独执行那个脚本。

### 守护做了什么

LaunchAgent 用 `WatchPaths` 直接盯住下面这 10 个
`.localized` 路径 —— 只有该路径真的出现时才触发，平时零开销，出现即删除；另有
`RunAtLoad`（登录时）和每 5 分钟兜底。清理记录写在 `~/Library/Logs/remove-localized.log`，
带标记文件的创建时间，方便回溯是哪次系统更新写回来的。

覆盖目录：`~/Desktop`、`~/Documents`、`~/Downloads`、`~/Movies`、`~/Music`、`~/Pictures`、
`~/Public`、`~/Applications`、`~/Library`、`/Applications`
（不想要 `~/Library`，就从 `remove_localized.sh` 的列表里删掉那一行再重装守护）。

```bash
./scripts/localized_guard.sh            # 编译 + 安装 + 自检（幂等）
./scripts/localized_guard.sh --check    # 只跑自检
./scripts/localized_guard.sh --status   # 状态 + 最近的清理记录
./scripts/localized_guard.sh --uninstall
```

手工清一次（例如刚装完系统、还没装 dotfiles 时）：

```bash
./scripts/remove_localized.sh
```

注意：守护之所以是**编译出来的二进制**（`scripts/delocalize-guard.c`）而不是 shell 脚本，
是因为 `~/Desktop`、`~/Documents`、`~/Downloads` 受 macOS 的 TCC 保护，从 LaunchAgent 里运行
的 shell 脚本删除这些目录下的文件会被拒绝（`rm: Operation not permitted`），换成编译并
ad-hoc 签名的二进制就正常。万一某个目录将来不再被自动清理，自检会把它列出来，按提示给
它一次性授权「系统设置 → 隐私与安全性 → 完全磁盘访问」即可。

### Finder 侧边栏刷新

系统更新后，Finder 可能先于守护启动。此时窗口标题已切回英文，个人收藏仍可能沿用中文。
安装脚本生成的 LaunchAgent 调用
`scripts/bin/delocalize-guard --quiet --refresh-finder`。同一轮成功删除至少一个标记后，
守护向当前会话的 Finder 发送一次 SIGTERM，由系统重新启动 Finder，并在
`~/Library/Logs/remove-localized.log` 记录结果。空检查、全部失败或 Finder 尚未启动时跳过。
10 秒内未确认新进程只记日志，不追加信号。

窗口会短暂消失，可能中断正在进行的文件操作。安装和 `--check` 会创建测试标记，
也可能触发刷新，请避开文件传输。日常查看用 `./scripts/localized_guard.sh --status`。
手工清理脚本默认不刷新，需要时加 `--restart-finder`。

## 可选依赖

```bash
brew bundle --file ./Brewfile
```

配置中对 Homebrew、Java、pyenv 和 Starship 都有存在性检查，未安装时不会影响 Shell 启动。

## 维护脚本

维护脚本需要单独执行：

```bash
./scripts/clear_vscode_cache.sh
./scripts/clean_icon_cache.sh
./scripts/remove_localized.sh                  # 手工清一次
./scripts/localized_guard.sh --status  # 守护状态 + 最近的清理记录
./scripts/localized_guard.sh --check   # 检查守护是否正常工作
```

`clean_icon_cache.sh` 会请求管理员权限。执行清理脚本前请先阅读其内容。
