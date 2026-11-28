#!/usr/bin/env python3
"""Original 1996-density isometric sprites for Đế Chế Việt.

Columns are frames, rows are facings, hotspot is the feet.
Pixels are drawn here. They are not Age of Empires sprites.
"""

from __future__ import annotations

import json
import math
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "sheets"

# Locked palette so the picture reads like a 256-color game.
INK = (24, 16, 12, 255)
SKIN = (214, 158, 104, 255)
SKIN_D = (156, 102, 64, 255)
HAT = (210, 164, 58, 255)
HAT_D = (140, 92, 28, 255)
GREEN = (36, 102, 58, 255)
GREEN_D = (20, 64, 38, 255)
RED = (156, 42, 38, 255)
RED_D = (96, 24, 22, 255)
WOOD = (118, 74, 40, 255)
WOOD_D = (72, 44, 24, 255)
WALL = (222, 196, 146, 255)
WALL_D = (168, 132, 90, 255)
WALL_L = (240, 220, 176, 255)
ROOF = (150, 46, 38, 255)
ROOF_D = (96, 28, 24, 255)
LEAF = (38, 118, 44, 255)
LEAF_L = (92, 164, 62, 255)
LEAF_D = (18, 72, 28, 255)
GRASS = (58, 124, 46, 255)
DIRT = (168, 126, 68, 255)


def blank(w: int, h: int) -> Image.Image:
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def put(im: Image.Image, x: int, y: int, c) -> None:
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), c)


def fill_rect(im: Image.Image, x0: int, y0: int, x1: int, y1: int, c) -> None:
    for y in range(y0, y1):
        for x in range(x0, x1):
            put(im, x, y, c)


def blob(im: Image.Image, cx: int, cy: int, rx: int, ry: int, c) -> None:
    for y in range(cy - ry, cy + ry + 1):
        for x in range(cx - rx, cx + rx + 1):
            if rx and ry and ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1:
                put(im, x, y, c)


def line(im: Image.Image, x0: int, y0: int, x1: int, y1: int, c) -> None:
    n = max(abs(x1 - x0), abs(y1 - y0), 1)
    for i in range(n + 1):
        put(im, int(x0 + (x1 - x0) * i / n), int(y0 + (y1 - y0) * i / n), c)


def outline(im: Image.Image) -> None:
    src = im.copy().load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            if src[x, y][3] > 30:
                continue
            if any(
                0 <= x + dx < w and 0 <= y + dy < h and src[x + dx, y + dy][3] > 200
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))
            ):
                put(im, x, y, INK)


def save_sheet(name: str, frames: list[list[Image.Image]], hotspot: tuple[int, int], fps: float) -> None:
    rows, cols = len(frames), len(frames[0])
    cw, ch = frames[0][0].size
    sheet = blank(cw * cols, ch * rows)
    for r, row in enumerate(frames):
        for c, cell in enumerate(row):
            sheet.alpha_composite(cell, (c * cw, r * ch))
    OUT.mkdir(parents=True, exist_ok=True)
    sheet.save(OUT / f"{name}.png")
    (OUT / f"{name}.json").write_text(
        json.dumps(
            {
                "cols": cols,
                "rows": rows,
                "cell_w": cw,
                "cell_h": ch,
                "hotspot_x": hotspot[0],
                "hotspot_y": hotspot[1],
                "fps": fps,
            },
            indent=2,
        )
        + "\n",
        encoding="utf-8",
    )


def save_one(name: str, img: Image.Image, hotspot: tuple[int, int]) -> None:
    save_sheet(name, [[img]], hotspot, 1)


def _diamond(x: int, y: int) -> bool:
    # Overlap the mathematical edge by one pixel so tiles meet without a seam.
    return abs(x - 32) * 16 + abs(y - 16) * 32 <= 32 * 16 + 20


def grass_tile(seed: int) -> Image.Image:
    im = blank(64, 32)
    for y in range(32):
        for x in range(64):
            if not _diamond(x, y):
                continue
            edge = abs(x - 32) * 16 + abs(y - 16) * 32 > 32 * 14
            if edge:
                put(im, x, y, GRASS)
            else:
                n = (x * 13 + y * 7 + seed * 17) % 29
                put(im, x, y, (46, 108, 38, 255) if n == 0 else (74, 146, 54, 255) if n == 1 else GRASS)
    return im


def dirt_tile() -> Image.Image:
    im = blank(64, 32)
    for y in range(32):
        for x in range(64):
            if _diamond(x, y):
                n = (x * 3 + y * 5) % 17
                put(im, x, y, (150, 112, 60, 255) if n == 0 else DIRT)
    return im


def person(frame: int, row: int, kind: str) -> Image.Image:
    im = blank(36, 48)
    cx, feet = 18, 42
    phase = (frame % 8) / 8
    step = math.sin(phase * math.tau)
    bob = -1 if 0.2 < (phase % 1) < 0.7 and kind != "idle" else 0
    if kind == "idle":
        step *= 0.2
        bob = -1 if frame % 8 >= 4 else 0
    y = feet + bob
    blob(im, cx, feet - 1, 6, 2, (0, 0, 0, 80))
    spread = (3, 4, 5, 4, 3)[row]
    front = row < 3
    tunic = RED if kind in ("club", "attack") else GREEN
    tunic_d = RED_D if kind in ("club", "attack") else GREEN_D
    # legs, far apart on the stride so the cycle reads
    for sign, off in ((-1, step), (1, -step)):
        lx = cx + sign * (2 if row != 2 else 1)
        fx = lx + int(off * (5 if kind != "idle" else 1))
        line(im, lx, y - 12, fx, y, WOOD_D)
        line(im, lx + 1, y - 12, fx + 1, y, WOOD)
        put(im, fx, y, INK)
        put(im, fx + 1, y, INK)
    # torso with a fold
    fill_rect(im, cx - spread, y - 24, cx + spread, y - 12, tunic)
    fill_rect(im, cx - 1, y - 22, cx + 2, y - 14, tunic_d)
    fill_rect(im, cx - spread, y - 18, cx + spread, y - 17, HAT)
    # arms
    swing = int(math.sin(phase * math.tau) * (8 if kind == "attack" else 3 if kind != "idle" else 1))
    line(im, cx - spread, y - 21, cx - spread - 2, y - 14 + swing // 2, SKIN)
    line(im, cx + spread, y - 21, cx + spread + 3 + swing, y - 16 - max(swing, 0) // 2, SKIN_D)
    if kind in ("club", "attack"):
        hx, hy = cx + spread + 4 + swing, y - 22 - max(swing, 0) // 2
        line(im, hx, hy, hx + 1, hy - 8, WOOD)
        blob(im, hx + 1, hy - 9, 2, 2, (168, 168, 156, 255))
    # head and nón
    blob(im, cx, y - 28, 3, 3, SKIN_D if row >= 3 else SKIN)
    if front and row != 2:
        put(im, cx - 1, y - 28, INK)
        put(im, cx + 1, y - 28, INK)
    elif row == 2:
        put(im, cx + 2, y - 28, INK)
    for i, yy in enumerate(range(y - 36, y - 30)):
        half = 3 + i
        for x in range(cx - half, cx + half + 1):
            put(im, x, yy, HAT_D if yy == y - 31 or x == cx - half else HAT)
    outline(im)
    return im


def unit_sheet(kind: str, count: int) -> list[list[Image.Image]]:
    return [[person(f, row, kind) for f in range(count)] for row in range(5)]


def iso(draw: ImageDraw.ImageDraw, cx: int, by: int, hw: int, hd: int, hh: int, top, left, right) -> None:
    tn, te, ts, tw = (cx, by - hh - hd), (cx + hw, by - hh), (cx, by - hh + hd), (cx - hw, by - hh)
    be, bs, bw = (cx + hw, by), (cx, by + hd), (cx - hw, by)
    draw.polygon([tw, ts, bs, bw], fill=left)
    draw.polygon([te, ts, bs, be], fill=right)
    draw.polygon([tn, te, ts, tw], fill=top)


def gable(draw: ImageDraw.ImageDraw, cx: int, ey: int, hw: int, hd: int, rise: int, light, dark) -> None:
    peak = (cx, ey - hd - rise)
    wl, wr, ws = (cx - hw, ey - hd), (cx + hw, ey), (cx, ey + hd)
    draw.polygon([peak, wl, ws], fill=dark)
    draw.polygon([peak, wr, ws], fill=light)
    for i in range(1, 5):
        t = i / 5
        draw.line(
            [(cx - int(hw * (1 - t)), ey - hd - int(rise * t)), (cx, ey + int(hd * (1 - t)) - int(rise * t))],
            fill=dark,
        )


def house(wide: bool) -> Image.Image:
    w = 96 if wide else 72
    im = blank(w, 72)
    d = ImageDraw.Draw(im)
    cx, by = w // 2, 58
    blob(im, cx, by + 4, 22 if wide else 16, 4, (0, 0, 0, 70))
    hw = 30 if wide else 20
    iso(d, cx, by, hw, 10, 22, WALL_L, WALL_D, WALL)
    for sx in (-hw + 6, hw - 6):
        d.line([(cx + sx, by + 1), (cx + sx, by + 7)], fill=WOOD_D, width=2)
    gable(d, cx, by - 20, hw + 4, 12, 14, ROOF, ROOF_D)
    fill_rect(im, cx - 3, by - 14, cx + 4, by - 2, WOOD_D)
    fill_rect(im, cx + 8, by - 16, cx + 13, by - 9, (150, 188, 196, 255))
    outline(im)
    return im


def town_center() -> Image.Image:
    im = blank(168, 128)
    d = ImageDraw.Draw(im)
    cx, by = 84, 108
    blob(im, cx, by + 6, 50, 7, (0, 0, 0, 60))
    # packed earth yard
    d.polygon([(cx, by - 16), (cx + 52, by + 2), (cx, by + 18), (cx - 52, by + 2)], fill=(154, 116, 62, 255))
    # main hall
    iso(d, cx, by - 6, 40, 16, 30, WALL_L, WALL_D, WALL)
    # colonnade
    for i in range(-3, 4):
        x = cx + i * 8
        fill_rect(im, x, by - 28, x + 2, by - 8, WOOD)
    gable(d, cx, by - 34, 46, 18, 22, ROOF, ROOF_D)
    # wings
    iso(d, cx - 36, by, 14, 8, 16, WALL, WALL_D, (190, 154, 104, 255))
    gable(d, cx - 36, by - 14, 16, 9, 10, (132, 52, 36, 255), ROOF_D)
    iso(d, cx + 34, by + 2, 12, 7, 14, WALL, WALL_D, (190, 154, 104, 255))
    gable(d, cx + 34, by - 10, 14, 8, 9, (132, 52, 36, 255), ROOF_D)
    # door and windows
    fill_rect(im, cx - 5, by - 20, cx + 6, by - 4, WOOD_D)
    fill_rect(im, cx - 20, by - 24, cx - 13, by - 16, (146, 190, 198, 255))
    fill_rect(im, cx + 14, by - 24, cx + 21, by - 16, (146, 190, 198, 255))
    # ridge ornament
    fill_rect(im, cx - 1, by - 64, cx + 2, by - 54, WOOD)
    outline(im)
    return im


def granary() -> Image.Image:
    im = blank(88, 80)
    d = ImageDraw.Draw(im)
    cx, by = 44, 66
    blob(im, cx, by + 4, 24, 4, (0, 0, 0, 60))
    iso(d, cx, by, 26, 12, 20, (196, 150, 70, 255), (140, 96, 44, 255), (176, 128, 56, 255))
    for sx in (-16, 16):
        d.line([(cx + sx, by), (cx + sx, by + 6)], fill=WOOD_D, width=2)
    gable(d, cx, by - 18, 30, 14, 16, (64, 112, 48, 255), (32, 72, 28, 255))
    outline(im)
    return im


def storage() -> Image.Image:
    im = blank(84, 70)
    d = ImageDraw.Draw(im)
    cx, by = 42, 56
    blob(im, cx, by + 4, 22, 4, (0, 0, 0, 60))
    iso(d, cx, by, 26, 11, 18, (140, 114, 82, 255), (96, 74, 48, 255), (120, 92, 60, 255))
    gable(d, cx, by - 16, 30, 13, 12, (70, 76, 80, 255), (42, 46, 50, 255))
    fill_rect(im, cx - 4, by - 12, cx + 5, by - 2, WOOD_D)
    outline(im)
    return im


def farm() -> Image.Image:
    im = blank(64, 36)
    for y in range(36):
        for x in range(64):
            if abs(x - 32) * 10 + abs(y - 18) * 28 <= 28 * 10:
                band = (y // 3) % 2 == 0
                put(im, x, y, (196, 170, 64, 255) if band else (52, 120, 48, 255))
    return im


def scaffold() -> Image.Image:
    im = blank(72, 64)
    d = ImageDraw.Draw(im)
    blob(im, 36, 56, 16, 3, (0, 0, 0, 60))
    for x in (18, 52):
        d.line([(x, 56), (x, 14)], fill=WOOD, width=2)
    d.line([(18, 14), (52, 14)], fill=WOOD, width=2)
    d.line([(18, 32), (52, 32)], fill=WOOD_D, width=2)
    d.line([(18, 56), (52, 14)], fill=WOOD_D, width=1)
    outline(im)
    return im


def tree(scale: float, berries: bool) -> Image.Image:
    w, h = int(64 * scale), int(84 * scale)
    im = blank(w, h)
    cx, feet = w // 2, h - 5
    blob(im, cx, feet, int(12 * scale), 3, (0, 0, 0, 70))
    top = feet - int(26 * scale)
    for y in range(top, feet):
        half = 1 + (y - top) // max(8, int(14 * scale))
        for x in range(cx - half, cx + half + 1):
            put(im, x, y, WOOD if x <= cx else WOOD_D)
    # roots
    line(im, cx, feet - 2, cx - int(6 * scale), feet + 1, WOOD_D)
    line(im, cx, feet - 2, cx + int(6 * scale), feet + 1, WOOD)
    clumps = (
        (0, int(48 * scale), int(16 * scale), int(12 * scale), LEAF_D),
        (-int(10 * scale), int(40 * scale), int(12 * scale), int(9 * scale), LEAF),
        (int(11 * scale), int(38 * scale), int(11 * scale), int(9 * scale), LEAF),
        (0, int(34 * scale), int(8 * scale), int(7 * scale), LEAF_L),
    )
    for ox, oy, rx, ry, col in clumps:
        blob(im, cx + ox, feet - oy, rx, ry, col)
    if berries:
        for ox, oy in ((-6, 40), (4, 36), (8, 44), (-2, 46)):
            blob(im, cx + int(ox * scale), feet - int(oy * scale), 2, 2, (176, 48, 42, 255))
    outline(im)
    return im


def bush() -> Image.Image:
    im = blank(40, 30)
    blob(im, 20, 24, 12, 4, (0, 0, 0, 60))
    blob(im, 14, 18, 8, 6, LEAF_D)
    blob(im, 24, 16, 9, 7, LEAF)
    for p in ((12, 14), (18, 12), (24, 14), (20, 18)):
        blob(im, p[0], p[1], 2, 2, (180, 36, 40, 255))
    outline(im)
    return im


def rocks(light, mid, dark) -> Image.Image:
    im = blank(48, 36)
    blob(im, 24, 30, 14, 3, (0, 0, 0, 60))
    blob(im, 16, 22, 9, 7, dark)
    blob(im, 28, 20, 11, 8, mid)
    blob(im, 22, 14, 7, 5, light)
    outline(im)
    return im


def icon(kind: str) -> Image.Image:
    im = blank(32, 32)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([0, 0, 31, 31], radius=2, fill=(54, 40, 26, 255), outline=(190, 150, 64, 255))
    mini = {
        "villager": person(0, 0, "idle").resize((20, 26), Image.NEAREST),
        "soldier": person(2, 0, "club").resize((20, 26), Image.NEAREST),
    }
    if kind in mini:
        im.alpha_composite(mini[kind], (6, 3))
        return im
    if kind == "house":
        d.polygon([(6, 16), (16, 6), (26, 16)], fill=ROOF)
        d.rectangle([9, 16, 23, 27], fill=WALL)
    elif kind == "farm":
        d.polygon([(16, 8), (26, 16), (16, 24), (6, 16)], fill=LEAF)
    elif kind == "food":
        d.ellipse([8, 10, 24, 24], fill=(180, 36, 40, 255))
    elif kind == "wood":
        d.rectangle([6, 13, 26, 22], fill=WOOD)
    elif kind == "gold":
        d.polygon([(16, 6), (26, 16), (16, 26), (6, 16)], fill=(220, 180, 48, 255))
    elif kind == "stone":
        d.polygon([(7, 22), (14, 8), (26, 20)], fill=(170, 168, 160, 255))
    elif kind == "pop":
        d.ellipse([11, 6, 21, 16], fill=SKIN)
        d.rectangle([10, 16, 22, 26], fill=GREEN)
    elif kind == "attack":
        d.line([(7, 25), (25, 7)], fill=(220, 214, 196, 255), width=3)
    elif kind == "stop":
        d.rectangle([8, 8, 24, 24], fill=(164, 36, 32, 255))
    elif kind == "archer":
        d.arc([5, 6, 27, 26], 210, 340, fill=WOOD, width=2)
        d.line([(6, 16), (26, 16)], fill=(230, 220, 190, 255))
    return im


def panel() -> Image.Image:
    im = Image.new("RGBA", (96, 390), (48, 36, 24, 255))
    d = ImageDraw.Draw(im)
    for y in range(0, 390, 3):
        shade = 48 + (y // 3) % 2 * 6
        d.line([(0, y), (95, y)], fill=(shade, shade - 10, 22, 255))
    d.rectangle([0, 0, 95, 389], outline=(186, 146, 62, 255), width=3)
    d.rectangle([4, 4, 91, 385], outline=(90, 62, 32, 255))
    return im


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    terrain = ROOT / "assets" / "terrain"
    terrain.mkdir(parents=True, exist_ok=True)
    grass_tile(0).save(terrain / "grass.png")
    grass_tile(1).save(terrain / "grass_b.png")
    grass_tile(2).save(terrain / "grass_c.png")
    dirt_tile().save(terrain / "dirt.png")

    feet = (18, 43)
    save_sheet("villager_idle", unit_sheet("idle", 8), feet, 4)
    save_sheet("villager_walk", unit_sheet("walk", 8), feet, 12)
    save_sheet("clubman_idle", unit_sheet("club", 8), feet, 4)
    save_sheet("clubman_walk", unit_sheet("club", 8), feet, 12)
    save_sheet("clubman_attack", unit_sheet("attack", 8), feet, 12)

    save_one("town_center", town_center(), (84, 114))
    save_one("house", house(False), (36, 62))
    save_one("barracks", house(True), (48, 62))
    save_one("granary", granary(), (44, 70))
    save_one("storage_pit", storage(), (42, 60))
    save_one("farm", farm(), (32, 20))
    save_one("scaffold", scaffold(), (36, 58))
    save_one("tree", tree(1.05, False), (34, 82))
    save_one("tree_small", tree(0.78, False), (25, 60))
    save_one("tree_clump", tree(1.2, True), (38, 94))
    save_one("berries", bush(), (20, 26))
    save_one("gold_mine", rocks((230, 196, 70, 255), (190, 146, 36, 255), (130, 96, 24, 255)), (24, 32))
    save_one("stone_mine", rocks((188, 186, 178, 255), (140, 138, 132, 255), (90, 88, 84, 255)), (24, 32))

    ui = ROOT / "assets" / "ui"
    names = {
        "villager": "btn_villager.png",
        "soldier": "btn_soldier.png",
        "house": "btn_house.png",
        "farm": "btn_farm.png",
        "food": "icon_food.png",
        "wood": "icon_wood.png",
        "gold": "icon_gold.png",
        "stone": "icon_stone.png",
        "pop": "icon_pop.png",
        "attack": "btn_attack.png",
        "stop": "btn_stop.png",
        "archer": "btn_archer.png",
    }
    for kind, fn in names.items():
        icon(kind).save(ui / fn)
    panel().save(ui / "panel_stone.png")
    bar = Image.new("RGBA", (520, 36), (28, 22, 16, 235))
    ImageDraw.Draw(bar).rectangle([0, 0, 519, 35], outline=(186, 146, 62, 255), width=2)
    bar.save(ui / "res_bar.png")
    mm = blank(168, 120)
    ImageDraw.Draw(mm).polygon(
        [(84, 6), (160, 60), (84, 114), (8, 60)],
        fill=(20, 36, 22, 235),
        outline=(186, 146, 62, 255),
    )
    mm.save(ui / "minimap_frame.png")
    frame = blank(40, 40)
    ImageDraw.Draw(frame).rounded_rectangle([1, 1, 38, 38], radius=2, outline=(186, 146, 62, 255), width=2)
    frame.save(ui / "btn_frame.png")
    print("wrote", OUT)


if __name__ == "__main__":
    main()
