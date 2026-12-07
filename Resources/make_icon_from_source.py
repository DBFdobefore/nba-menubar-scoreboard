#!/usr/bin/env python3
"""把用户提供的篮球比分图转成 macOS 规范 AppIcon.icns。

修复两点：
1. 原图四角是白色不透明背景 -> 改为透明，避免 Finder 里出现白边；
2. 原图主体铺满 1024 画布 -> 缩到约 82% 并居中，和常规 App 图标视觉大小一致。
"""

from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent
SOURCE = ROOT / "IconSource.png"
FINAL_PNG = ROOT / "AppIcon-preview.png"
ICONSET = ROOT / "AppIcon.iconset"
ICNS = ROOT / "AppIcon.icns"
CANVAS = 1024
CONTENT = 840          # 主体缩放后的边长（约 82%）
OFFSET = (CANVAS - CONTENT) // 2


def premultiplied_resize(rgba: Image.Image, size: tuple[int, int]) -> Image.Image:
    """按预乘 alpha 缩放，避免白色透明像素在边缘渗出白边。"""
    arr = np.asarray(rgba).astype(np.float32)
    rgb, a = arr[..., :3], arr[..., 3:4] / 255.0
    premul = np.concatenate([rgb * a, arr[..., 3:4]], axis=2)
    premul_img = Image.fromarray(np.clip(premul, 0, 255).astype(np.uint8), "RGBA")
    resized = np.asarray(premul_img.resize(size, Image.Resampling.LANCZOS)).astype(np.float32)
    out_a = resized[..., 3:4]
    out_rgb = resized[..., :3] / np.maximum(out_a / 255.0, 1e-6)
    out = np.concatenate([np.clip(out_rgb, 0, 255), out_a], axis=2).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def build_clean_source() -> Image.Image:
    src = Image.open(SOURCE).convert("RGBA")
    if src.size != (CANVAS, CANVAS):
        src = src.resize((CANVAS, CANVAS), Image.Resampling.LANCZOS)

    # 从左上角灌水填充近白色背景；白色比分文字被深色底板包围，不会被误删。
    flood = src.convert("RGB")
    ImageDraw.floodfill(flood, (0, 0), (0, 0, 0), thresh=20)
    arr = np.asarray(flood)
    bg = np.all(arr == 0, axis=2)

    # 向外扩 1px 去掉抗锯齿白边，再轻微羽化。
    bg_img = Image.fromarray(np.where(bg, 255, 0).astype(np.uint8), "L")
    bg_img = bg_img.filter(ImageFilter.MaxFilter(3))
    alpha_img = Image.fromarray(255 - np.asarray(bg_img, dtype=np.uint8), "L")
    alpha_img = alpha_img.filter(ImageFilter.GaussianBlur(0.6))

    cleaned = src.copy()
    cleaned.putalpha(alpha_img)
    return cleaned


def main() -> None:
    cleaned = build_clean_source()
    scaled = premultiplied_resize(cleaned, (CONTENT, CONTENT))

    final = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    final.paste(scaled, (OFFSET, OFFSET), scaled)
    final.save(FINAL_PNG)
    print(f"Cleaned preview: {FINAL_PNG}")

    ICONSET.mkdir(parents=True, exist_ok=True)
    for png in ICONSET.glob("*.png"):
        png.unlink()

    sizes = {
        "icon_16x16.png": 16,
        "icon_16x16@2x.png": 32,
        "icon_32x32.png": 32,
        "icon_32x32@2x.png": 64,
        "icon_128x128.png": 128,
        "icon_128x128@2x.png": 256,
        "icon_256x256.png": 256,
        "icon_256x256@2x.png": 512,
        "icon_512x512.png": 512,
        "icon_512x512@2x.png": 1024,
    }
    for name, side in sizes.items():
        premultiplied_resize(final, (side, side)).save(ICONSET / name)

    import subprocess
    subprocess.run(["iconutil", "-c", "icns", str(ICONSET), "-o", str(ICNS)], check=True)
    print(f"Generated: {ICNS}")


if __name__ == "__main__":
    main()
