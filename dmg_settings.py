# dmgbuild 配置：带安装引导背景 + 应用程序快捷方式的 DMG
# 用 dmgbuild -s dmg_settings.py -D ... 生成

# 要放进 DMG 的真实文件（不含 symlink）
files = [
    ("dist/NBAScoreboard.app", "NBAScoreboard.app"),
    ("Resources/安装提示.txt", "安装提示.txt"),
]

# /Applications 符号链接，用户把 App 拖上去即完成安装
symlinks = {"应用程序": "/Applications"}

# 图标中心位置（对应背景图 660x400 里两个虚线框中心）
icon_locations = {
    "NBAScoreboard.app": (150, 230),
    "应用程序": (510, 230),
    "安装提示.txt": (558, 360),  # 右下角空白处，避开标题
}

# Finder 窗口
show_status_bar = False
show_tab_view = False
show_toolbar = False
show_pathbar = False
show_sidebar = False
window_rect = ((200, 120), (660, 400))

view = "icon-view"
icon_size = 80
label_based_icon_positions = False

background = "Resources/dmg-background.png"
badge_icon = "dist/NBAScoreboard.app/Contents/Resources/AppIcon.icns"
text_width = 130
