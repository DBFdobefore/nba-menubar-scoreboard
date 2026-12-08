# NBA 菜单栏实时比分

![NBA 菜单栏实时比分 App 图标](Resources/AppIcon-preview.png)

一个 macOS 菜单栏小工具：在屏幕顶部显示北京时间当日 NBA 比分，点开下拉面板查看全部比赛，支持关注多场轮播、主队置顶，并可一键跳转到直播吧技术统计页。

数据来自公开接口，纯个人项目，与 ESPN / 直播吧 / NBA 官方无关。

## 下载安装

前往 [Releases](https://github.com/DBFdobefore/nba-menubar-scoreboard/releases) 下载最新版本：

- `NBAScoreboard-*.dmg`：拖拽安装，双击后把 App 拖进「应用程序」快捷方式即可
- `NBAScoreboard-*.zip`：备用压缩包

要求：**macOS 13 或更新版本**，Apple Silicon（M 系列）与 Intel 芯片均支持。

由于安装包使用个人 ad-hoc 签名、没有 Apple 开发者证书，首次打开可能被 Gatekeeper 拦截。任选一种方式放行：

1. 在「应用程序」里右键点击 `NBAScoreboard` → 「打开」→ 弹窗里再点一次「打开」
2. 终端执行：

```bash
xattr -dr com.apple.quarantine /Applications/NBAScoreboard.app
```

放行一次后，以后即可正常双击运行。

## 功能

- **菜单栏实时比分**：显示「客队队标 比分 主队队标」；当日无比赛时显示「无比赛」
- **下拉面板**：按「我的球队 / 进行中 / 未开始 / 已结束」分区展示当日比赛
- **实时排名标签页**：面板顶部切到「排名」，查看东西部 30 队实时排名、胜负、胜率、胜差和近况
- **主队置顶**：设置里勾选主队，相关比赛优先显示；排名页也会给主队打星标
- **多场关注轮播**：点比赛行左侧圆点勾选，可多选，菜单栏每 5 秒轮播一场，并显示 `1/3` 序号
- **跳转技术统计**：点击比赛行其他区域，用默认浏览器打开直播吧对应比赛页
- **动态刷新**：有进行中比赛时 30 秒刷新一次，否则 5 分钟刷新一次；电脑唤醒后也会刷新
- **队标内置**：30 支球队队标打包在 App 内，离线也能显示
- **一键退出**：面板底部「退出 NBA 比分」按钮

## 快速开始（从源码构建）

需要 macOS 13+、Xcode Command Line Tools：

```bash
xcode-select --install
git clone https://github.com/DBFdobefore/nba-menubar-scoreboard.git
cd nba-menubar-scoreboard
bash build.sh
open dist/NBAScoreboard.app
```

构建脚本会分别编译 `arm64` 与 `x86_64`，再用 `lipo` 合成 universal 二进制，最后写入手写 `.app` bundle 并做 ad-hoc 签名。项目不依赖完整 Xcode 工程。

## 打包安装包

```bash
bash package.sh
```

`dist/` 下会生成：

- `NBAScoreboard-1.0-universal.dmg`（带安装引导背景、`/Applications` 快捷方式）
- `NBAScoreboard-1.0-universal.zip`

如果本机 Python 环境安装了 `dmgbuild`，DMG 会带自定义背景和图标布局；否则自动降级为普通压缩 DMG，仍包含「应用程序」快捷方式。

> 构建产物 `dist/` 已加入 `.gitignore`，不会提交到仓库；正式安装包通过 GitHub Release 发布。

## 项目结构

```text
.
├── Sources/
│   ├── App/           # App 入口、状态管理、轮询与轮播
│   ├── Models/        # 比赛模型、ESPN DTO、排名模型
│   ├── Services/      # 比分抓取、排名抓取、缓存、北京时间窗口、队名映射
│   ├── Support/       # 常量与命令行调试入口
│   └── UI/            # 菜单栏合成图、比分/排名标签页、比赛行、设置窗口
├── Resources/
│   ├── Logos/         # 30 支球队队标
│   ├── Info.plist
│   ├── IconSource.png         # 用户提供的原始图标素材
│   ├── AppIcon.icns           # 最终 macOS 图标
│   ├── AppIcon-preview.png    # 图标预览
│   ├── make_icon_from_source.py  # 生成透明圆角、合适尺寸的图标
│   ├── dmg-background.png     # DMG 背景
│   └── 安装提示.txt
├── build.sh           # universal App 构建
├── package.sh         # DMG / ZIP 打包
└── dmg_settings.py    # dmgbuild 布局配置
```

## 数据与口径

- **主源**：ESPN 公开 scoreboard JSON，无需 API key
- **兜底**：直播吧首页公开 HTML 解析；再失败读本地缓存
- **排名**：直接读取直播吧数据页 `https://data.zhibo8.cc/pc_main_data/` 排名标签背后的公开 JSON（`stats.qiumibao.com`），每 5 分钟刷新一次
- **缓存**：`~/Library/Application Support/NBAScoreboard/cache.json`（比分）与 `standings.json`（排名），超过 2 小时标记为陈旧
- **“当日”口径**：按北京时间日历日计算。ESPN 按美东赛程日索引，因此会并发查询 `[昨天, 今天, 明天]` 三个 key，再按北京时间过滤
- **关注场次**：保存在 `UserDefaults` 的 `selectedGameIDs`
- **主队选择**：保存在 `UserDefaults` 的 `favoriteTeams`

## 命令行调试

构建后可直接调用 App 内置二进制：

```bash
BIN="dist/NBAScoreboard.app/Contents/MacOS/NBAScoreboard"

"$BIN" --dump                       # 自动链路：ESPN -> 直播吧 -> 缓存
"$BIN" --dump --source espn         # 只看 ESPN
"$BIN" --dump --source live8        # 只看直播吧兜底
"$BIN" --dump --source cache        # 只看本地缓存
"$BIN" --dump --date 20261116       # 指定北京时间日期
"$BIN" --links                      # 检查每场比赛匹配到的直播吧链接
"$BIN" --title                      # 检查当前勾选场次的菜单栏轮播标题
"$BIN" --menubar-image              # 导出菜单栏合成图到 /tmp/nba_menubar_render.png
"$BIN" --standings                  # 打印东西部实时排名
```

调试主队设置窗口：

```bash
"$BIN" --show-settings
```

## 重新生成 App 图标

原始素材已放在 `Resources/IconSource.png`。脚本会把白色不透明背景处理为透明，并把主体缩到约 82% 居中，避免 Finder 中出现白边且图标比别的 App 大：

```bash
python3 Resources/make_icon_from_source.py
```

依赖：Python 3、Pillow、NumPy，以及 macOS 自带的 `iconutil`。

`make_icon.swift` 是早期纯矢量图标脚本，现已不使用，仅作记录。

## 已知限制

- ESPN 接口非官方、无 SLA，字段变化可能导致解析失效；此时会自动降级到直播吧 / 缓存
- 直播吧兜底无法提供节次、倒计时和逐节比分
- 菜单栏标题最多显示一场比赛，过长自动截断带队标时显示比分和 `1/3` 序号
- 个人 ad-hoc 签名，无法上架 App Store，也无法进行 Apple 公证

## 免责声明

本项目仅供个人学习与本地使用。比分、队标及相关内容版权归各自权利人所有。请勿用于商业用途或大规模分发。
