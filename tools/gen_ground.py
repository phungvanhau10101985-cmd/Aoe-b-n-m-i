#!/usr/bin/env python3
"""One continuous grass carpet for the map.

Tiles sample a seamless blade texture, so the ground reads as a lawn
instead of a grid of green diamonds. Original pixels, not the 1996 texture.
"""

from __future__ import annotations

import json
import random
from pathlib import Path

from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "terrain"
MAP = 28
TILE_W = 64
TILE_H = 32


def hash01(x: int, y: int) -> float:
    n = (x * 374761393 + y * 668265263) & 0xFFFFFFFF
    n = (n ^ (n >> 13)) * 1274126177 & 0xFFFFFFFF
    return (n & 255) / 255.0


def noise(x: float, y: float) -> float:
    x0, y0 = int(x), int(y)
    fx, fy = x - x0, y - y0
    v00 = hash01(x0, y0)
    v10 = hash01(x0 + 1, y0)
    v01 = hash01(x0, y0 + 1)
    v11 = hash01(x0 + 1, y0 + 1)
    vx0 = v00 + (v10 - v00) * fx
    vx1 = v01 + (v11 - v01) * fx
    return vx0 + (vx1 - vx0) * fy


def _wrap_blur(im: Image.Image, radius: float) -> Image.Image:
    size = im.size[0]
    big = Image.new("RGB", (size * 3, size * 3))
    for oy in range(3):
        for ox in range(3):
            big.paste(im, (ox * size, oy * size))
    big = big.filter(ImageFilter.GaussianBlur(radius=radius))
    return big.crop((size, size, size * 2, size * 2))


def make_lawn(size: int = 512) -> list[tuple[int, int, int, int]]:
    """Seamless lawn: soft olive patches plus a short blade grain."""
    rng = random.Random(1996)
    im = Image.new("RGB", (size, size))
    px = im.load()
    for y in range(size):
        for x in range(size):
            patch = noise(x / 56.0, y / 56.0) * 0.55 + noise(x / 18.0 + 4.0, y / 18.0) * 0.30
            clump = noise(x / 7.0, y / 7.0 + 2.0) * 0.15
            t = max(0.0, min(1.0, patch + clump))
            r = 86 + t * 34
            g = 106 + t * 34
            b = 28 + t * 30
            if t > 0.66:
                r += 10
                g += 8
            px[x, y] = (int(r), int(g), int(b))
    # Short blades, mostly leaning down-right, blended into the lawn.
    draw = im.load()
    for _ in range(size * size // 2):
        x = rng.randrange(size)
        y = rng.randrange(size)
        base = draw[x, y]
        light = rng.random() > 0.45
        shift = 16 if light else -18
        col = (
            max(40, min(160, base[0] + shift // 2)),
            max(70, min(170, base[1] + shift)),
            max(16, min(80, base[2] + shift // 3)),
        )
        dx, dy = rng.choice(((1, 1), (1, 0), (0, 1), (1, 2)))
        for i in range(rng.randint(2, 5)):
            draw[(x + dx * i) % size, (y + dy * i) % size] = col
    im = _wrap_blur(im, 1.05)
    # A light directional grain so the carpet reads as blades, not felt.
    out = im.load()
    for _ in range(size * size // 3):
        x = rng.randrange(size)
        y = rng.randrange(size)
        base = out[x, y]
        shift = 10 if rng.random() > 0.5 else -12
        col = (
            max(50, min(150, base[0] + shift // 2)),
            max(80, min(165, base[1] + shift)),
            max(18, min(70, base[2])),
        )
        out[x, y] = col
        out[(x + 1) % size, (y + 1) % size] = col
    im = _wrap_blur(im, 0.45)
    out = im.load()
    return [(*out[x, y], 255) for y in range(size) for x in range(size)]


def make_dirt(size: int = 256) -> list[tuple[int, int, int, int]]:
    im = Image.new("RGB", (size, size))
    px = im.load()
    for y in range(size):
        for x in range(size):
            n = noise(x / 14.0 + 20, y / 14.0 + 4) * 0.75 + noise(x / 4.0, y / 4.0) * 0.25
            px[x, y] = (int(148 + n * 36), int(108 + n * 26), int(52 + n * 16))
    im = _wrap_blur(im, 0.7)
    out = im.load()
    return [(*out[x, y], 255) for y in range(size) for x in range(size)]


def inside(wx: int, wy: int, gx: int, gy: int) -> bool:
    cx = (gx - gy) * (TILE_W // 2)
    cy = (gx + gy) * (TILE_H // 2)
    # A little overlap so neighboring diamonds share an edge instead of a gap.
    return abs(wx - cx) * (TILE_H // 2) + abs(wy - cy) * (TILE_W // 2) <= (TILE_W // 2) * (TILE_H // 2) + 24


def main() -> None:
    lawn = make_lawn()
    dirt = make_dirt()
    # Bounds of every tile pixel.
    min_x, min_y = 10**9, 10**9
    max_x, max_y = -10**9, -10**9
    for gy in range(MAP):
        for gx in range(MAP):
            cx = (gx - gy) * (TILE_W // 2)
            cy = (gx + gy) * (TILE_H // 2)
            min_x = min(min_x, cx - TILE_W // 2)
            max_x = max(max_x, cx + TILE_W // 2)
            min_y = min(min_y, cy - TILE_H // 2)
            max_y = max(max_y, cy + TILE_H // 2)
    width = max_x - min_x + 1
    height = max_y - min_y + 1
    im = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    px = im.load()
    for iy in range(height):
        wy = min_y + iy
        for ix in range(width):
            wx = min_x + ix
            gx = round((wx / 32.0 + wy / 16.0) * 0.5)
            gy = round((wy / 16.0 - wx / 32.0) * 0.5)
            if not (0 <= gx < MAP and 0 <= gy < MAP and inside(wx, wy, gx, gy)):
                continue
            if abs(gx - 12) <= 2 and abs(gy - 12) <= 2:
                px[ix, iy] = dirt[(wy % 256) * 256 + (wx % 256)]
            else:
                px[ix, iy] = lawn[(wy % 512) * 512 + (wx % 512)]
    OUT.mkdir(parents=True, exist_ok=True)
    im.save(OUT / "ground_map.png")
    meta = {"origin_x": min_x, "origin_y": min_y, "width": width, "height": height}
    (OUT / "ground_map.json").write_text(json.dumps(meta) + "\n", encoding="utf-8")
    print(meta)


if __name__ == "__main__":
    main()
