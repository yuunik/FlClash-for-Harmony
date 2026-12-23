#!/usr/bin/env python3
# -*- coding: utf-8 -*-

import os
import sys

import numpy as np
from PIL import Image

VIEW = 240.0
LOGO_SIZE = 512
PREVIEW_W, PREVIEW_H = 1080, 1920
PREVIEW_LOGO_SIZE = 396
SUPERSAMPLE = 8

SHIFT_X = 120.0 - (36.52 + 203.18) / 2.0
SHIFT_Y = 120.0 - (8.31 + 231.08) / 2.0

SHAPES = (
    (59.68 + SHIFT_X, 100.95 + SHIFT_Y, 180.02 + SHIFT_X, 31.47 + SHIFT_Y, 23.16, 8.31 + SHIFT_Y, 124.11 + SHIFT_Y, (0x72, 0x6B, 0xF1), (0x5B, 0x5E, 0xE1)),
    (90.56 + SHIFT_X, 154.43 + SHIFT_Y, 150.74 + SHIFT_X, 119.69 + SHIFT_Y, 23.16, 96.53 + SHIFT_Y, 177.59 + SHIFT_Y, (0x41, 0x83, 0xF2), (0x1C, 0x76, 0xE0)),
    (121.44 + SHIFT_X, 207.92 + SHIFT_Y, 121.44 + SHIFT_X, 207.92 + SHIFT_Y, 23.16, 184.76 + SHIFT_Y, 231.08 + SHIFT_Y, (0x66, 0xB6, 0xF4), (0x4F, 0xA8, 0xE1)),
)

THEMES = {
    "light": (0xF7, 0xF9, 0xFB),
    "dark": (0x12, 0x12, 0x12),
}


def render_logo(size: int) -> Image.Image:
    hi = size * SUPERSAMPLE
    coord = (np.arange(hi, dtype=np.float64) + 0.5) * (VIEW / hi)
    px, py = np.meshgrid(coord, coord)
    rgba = np.zeros((hi, hi, 4), dtype=np.float64)

    for ax, ay, bx, by, r, gy0, gy1, c0, c1 in SHAPES:
        vx, vy = bx - ax, by - ay
        len_sq = vx * vx + vy * vy
        if len_sq > 0.0:
            t_seg = np.clip(((px - ax) * vx + (py - ay) * vy) / len_sq, 0.0, 1.0)
        else:
            t_seg = 0.0
        dx = px - (ax + t_seg * vx)
        dy = py - (ay + t_seg * vy)
        mask = (dx * dx + dy * dy) <= (r * r)
        t_grad = np.clip((py - gy0) / (gy1 - gy0), 0.0, 1.0)
        for ch in range(3):
            rgba[..., ch] = np.where(mask, c0[ch] + (c1[ch] - c0[ch]) * t_grad, rgba[..., ch])
        rgba[..., 3] = np.where(mask, 255.0, rgba[..., 3])

    reshaped = rgba.reshape(size, SUPERSAMPLE, size, SUPERSAMPLE, 4)
    alpha = reshaped[..., 3].mean(axis=(1, 3))
    weights = reshaped[..., 3:4] / 255.0
    w_sum = weights.sum(axis=(1, 3))
    rgb_premul = (reshaped[..., :3] * weights).sum(axis=(1, 3))
    rgb = np.divide(rgb_premul, w_sum, out=np.zeros_like(rgb_premul), where=w_sum > 0)
    out = np.dstack([np.round(rgb), np.round(alpha)]).clip(0, 255).astype(np.uint8)
    return Image.fromarray(out, mode="RGBA")


def main(argv: list) -> int:
    out_dir = argv[1] if len(argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "splash")
    os.makedirs(out_dir, exist_ok=True)
    logo = render_logo(LOGO_SIZE)
    preview_logo = render_logo(PREVIEW_LOGO_SIZE)

    for key, bg_rgb in THEMES.items():
        logo_path = os.path.join(out_dir, f"splash_logo_{key}.png")
        logo.save(logo_path, optimize=True)
        canvas = Image.new("RGBA", (PREVIEW_W, PREVIEW_H), (*bg_rgb, 255))
        ox = (PREVIEW_W - PREVIEW_LOGO_SIZE) // 2
        oy = (PREVIEW_H - PREVIEW_LOGO_SIZE) // 2
        canvas.alpha_composite(preview_logo, (ox, oy))
        canvas.convert("RGB").save(os.path.join(out_dir, f"splash_preview_{key}.png"), optimize=True)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
