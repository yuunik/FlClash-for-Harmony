#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
make_splash_assets.py
=====================

用已定稿的 Squircle 应用图标派生开屏启动页素材，保证「开屏 = 图标底材铺满整屏 + 中央标识」：

- splash_bg.png   ：只用图标外围底材拟合出的平滑极光场，铺满 1080x1920。
                    不用模糊整图的做法，避免把中央标识糊成「重影」。
- splash_logo.png ：图标本体（丝带 + 圆环 + 横杠）按径向羽化裁出，叠在拟合底上边缘不可见。
- 同时打印背景平均色，供 color.json 的 start_window_background / splash_background 使用。

用法：python make_splash_assets.py <icon_light.png> <icon_dark.png> <输出目录>
"""

import os
import sys

import numpy as np
from PIL import Image, ImageFilter

W, H = 1080, 1920
LOGO_BOX = 1056          # 标识贴图边长
FADE_START = 0.72        # 径向羽化起点（占半径比例）
FIT_DEGREE = 3           # 底材曲面拟合的多项式阶数
RING = 0.14              # 只用外围 14% 环带参与拟合


def fit_plate(icon: Image.Image, size: int = 384) -> np.ndarray:
    """
    用图标外围环带的像素拟合一个低阶多项式曲面作为「纯底材」。
    这样中央标识（丝带/圆环/横杠）不会以任何形式进入背景。
    """
    small = icon.resize((size, size), Image.LANCZOS)
    arr = np.asarray(small).astype(np.float64)
    rgb, a = arr[..., :3], arr[..., 3]

    yy, xx = np.mgrid[0:size, 0:size]
    u = xx / (size - 1) * 2 - 1
    v = yy / (size - 1) * 2 - 1
    border = (np.minimum.reduce([xx, yy, size - 1 - xx, size - 1 - yy]) < size * RING) & (a > 200)

    terms = [(i, j) for i in range(FIT_DEGREE + 1) for j in range(FIT_DEGREE + 1) if i + j <= FIT_DEGREE]
    A = np.stack([(u ** i) * (v ** j) for i, j in terms], axis=-1)
    A_fit = A[border]
    coef = [np.linalg.lstsq(A_fit, rgb[border][:, c], rcond=None)[0] for c in range(3)]
    field = np.stack([A @ coef[c] for c in range(3)], axis=-1)
    return np.clip(field, 0, 255)


def plate_to_screen(field: np.ndarray) -> Image.Image:
    """把方形底材场按「铺满高度再横向裁切」的规则映射到 1080x1920。"""
    img = Image.fromarray(field.astype(np.uint8), mode="RGB")
    big = img.resize((H, H), Image.BICUBIC)
    left = (big.width - W) // 2
    return big.crop((left, 0, left + W, H)).filter(ImageFilter.GaussianBlur(3))


def radial_logo(icon: Image.Image) -> Image.Image:
    logo = icon.resize((LOGO_BOX, LOGO_BOX), Image.LANCZOS)
    arr = np.asarray(logo).astype(np.float32)
    yy, xx = np.mgrid[0:LOGO_BOX, 0:LOGO_BOX]
    c = (LOGO_BOX - 1) / 2.0
    r = np.sqrt((xx - c) ** 2 + (yy - c) ** 2) / (LOGO_BOX / 2.0)
    ramp = np.clip(1.0 - (r - FADE_START) / (1.0 - FADE_START), 0.0, 1.0)
    ramp = ramp * ramp * (3 - 2 * ramp)
    arr[..., 3] *= ramp
    return Image.fromarray(arr.astype(np.uint8), mode="RGBA")


def build(icon_path: str, out_dir: str, key: str) -> None:
    icon = Image.open(icon_path).convert("RGBA")
    bg = plate_to_screen(fit_plate(icon))
    logo = radial_logo(icon)

    bg_path = os.path.join(out_dir, f"splash_bg_{key}.png")
    logo_path = os.path.join(out_dir, f"splash_logo_{key}.png")
    bg.save(bg_path, optimize=True)
    logo.save(logo_path, optimize=True)

    preview = bg.convert("RGBA")
    preview.alpha_composite(logo, ((W - LOGO_BOX) // 2, (H - LOGO_BOX) // 2))
    preview.convert("RGB").save(os.path.join(out_dir, f"splash_preview_{key}.png"), optimize=True)

    mean = np.asarray(bg).reshape(-1, 3).mean(axis=0)
    print(f"[{key}] {bg_path} + {logo_path}  平均色=#{int(mean[0]):02X}{int(mean[1]):02X}{int(mean[2]):02X}")


def main(argv):
    if len(argv) < 4:
        print(__doc__)
        return 2
    os.makedirs(argv[3], exist_ok=True)
    build(argv[1], argv[3], "light")
    build(argv[2], argv[3], "dark")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
