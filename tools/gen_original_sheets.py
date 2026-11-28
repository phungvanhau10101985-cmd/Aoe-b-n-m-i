#!/usr/bin/env python3
"""Original isometric sheets for Đế Chế Việt.

Same layout idea as the reference pack (rows = facing, columns = frames,
hotspot at the feet) but every pixel is drawn here. Not Age of Empires art.
"""

from __future__ import annotations

import json
import random
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "sheets"

# Rows: south, southeast, east, northeast, north. West sides are mirrored in game.
DIRS = 5


def blank(w: int, h: int) -> Image.Image:
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def in_diamond(x: int, y: int, cx: int, cy: int, hw: int, hh: int) -> bool:
    return abs(x - cx) * hh + abs(y - cy) * hw <= hw * hh


def diamond(draw: ImageDraw.ImageDraw, cx: int, cy: int, hw: int, hh: int, fill, outline=None) -> None:
    pts = [(cx, cy - hh), (cx + hw, cy), (cx, cy + hh), (cx - hw, cy)]
    draw.polygon(pts, fill=fill, outline=outline)


def save_sheet(name: str, frames: list[list[Image.Image]], hotspot: tuple[int, int], fps: float) -> None:
    rows = len(frames)
    cols = len(frames[0])
    cell_w, cell_h = frames[0][0].size
    sheet = blank(cell_w * cols, cell_h * rows)
    for r, row in enumerate(frames):
        for c, cell in enumerate(row):
            sheet.alpha_composite(cell, (c * cell_w, r * cell_h))
    OUT.mkdir(parents=True, exist_ok=True)
    sheet.save(OUT / f"{name}.png")
    meta = {
        "cols": cols,
        "rows": rows,
        "cell_w": cell_w,
        "cell_h": cell_h,
        "hotspot_x": hotspot[0],
        "hotspot_y": hotspot[1],
        "fps": fps,
        "note": "Original art. Direction rows: south, southeast, east, northeast, north.",
    }
    (OUT / f"{name}.json").write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")


def save_one(name: str, img: Image.Image, hotspot: tuple[int, int]) -> None:
    save_sheet(name, [[img]], hotspot, 1)


def grass_tile(seed: int) -> Image.Image:
    rng = random.Random(seed)
    im = blank(64, 32)
    d = ImageDraw.Draw(im)
    base = (58 + seed * 6, 122 + seed * 4, 46, 255)
    diamond(d, 32, 16, 31, 15, base, (36, 78, 28, 255))
    for _ in range(18):
        x, y = rng.randint(4, 59), rng.randint(2, 29)
        if in_diamond(x, y, 32, 16, 30, 14):
            d.point((x, y), fill=(rng.randint(70, 110), rng.randint(140, 180), 50, 255))
    return im


def dirt_tile() -> Image.Image:
    rng = random.Random(3)
    im = blank(64, 32)
    d = ImageDraw.Draw(im)
    diamond(d, 32, 16, 31, 15, (168, 132, 72, 255), (120, 88, 42, 255))
    for _ in range(10):
        x, y = rng.randint(8, 56), rng.randint(4, 28)
        if in_diamond(x, y, 32, 16, 30, 14):
            d.point((x, y), fill=(140, 108, 58, 255))
    return im


def _person(cell: Image.Image, frame: int, row: int, kind: str) -> None:
    d = ImageDraw.Draw(cell)
    w, h = cell.size
    cx = w // 2
    feet = h - 5
    walk = kind != "idle"
    phase = [0, 1, 2, 3, 2, 1][frame % 6] if walk else frame % 2
    bob = [0, -1, 0, -2][phase % 4]
    stride = [-5, -2, 0, 3, 5, 2][frame % 6] if walk else 0
    if row in (0, 4):
        stride = int(stride * 0.35)
    y = feet + bob
    d.ellipse([cx - 9, feet - 4, cx + 9, feet + 2], fill=(0, 0, 0, 70))
    skin = (224, 176, 128, 255)
    leg = (92, 64, 40, 255)
    if kind == "club":
        tunic = (148, 62, 44, 255)
    else:
        tunic = (52, 104, 74, 255)
    d.line([(cx - 3, y - 16), (cx - 3 + stride, y)], fill=leg, width=2)
    d.line([(cx + 3, y - 16), (cx + 3 - stride, y)], fill=leg, width=2)
    bw = 6 if row in (0, 4) else 8
    d.rounded_rectangle([cx - bw, y - 30, cx + bw, y - 14], radius=2, fill=tunic)
    # sash
    d.line([(cx - bw, y - 22), (cx + bw, y - 22)], fill=(212, 176, 72, 255), width=1)
    if kind == "attack":
        swing = [-10, -4, 8, 12][frame % 4]
        d.line([(cx + 2, y - 26), (cx + swing, y - 36)], fill=(96, 64, 32, 255), width=2)
        d.ellipse([cx + swing - 3, y - 40, cx + swing + 3, y - 34], fill=(180, 180, 170, 255))
    elif kind == "club" and walk:
        d.line([(cx + bw - 1, y - 26), (cx + bw + 4, y - 34)], fill=(96, 64, 32, 255), width=2)
    d.ellipse([cx - 4, y - 38, cx + 4, y - 30], fill=skin)
    hat = (198, 156, 64, 255)
    d.polygon([(cx, y - 46), (cx - 10, y - 34), (cx + 10, y - 34)], fill=hat)
    d.line([(cx - 10, y - 34), (cx + 10, y - 34)], fill=(120, 84, 28, 255))
    if row <= 1:
        d.point((cx - 2, y - 34), fill=(40, 28, 18, 255))
        d.point((cx + 1, y - 34), fill=(40, 28, 18, 255))
    elif row == 2:
        d.point((cx + 2, y - 34), fill=(40, 28, 18, 255))


def unit_sheet(kind: str, frames_n: int, attack: bool = False) -> list[list[Image.Image]]:
    rows = []
    for row in range(DIRS):
        line = []
        for frame in range(frames_n):
            cell = blank(40, 52)
            tag = "attack" if attack else ("idle" if kind == "idle" else kind)
            if kind == "idle":
                tag = "idle"
            elif attack:
                tag = "attack"
            elif kind == "club":
                tag = "club"
            else:
                tag = "walk"
            _person(cell, frame, row, "club" if kind == "club" and not attack else tag if tag != "walk" else "walk")
            if kind == "club" and not attack:
                _person_club_tint(cell)
            line.append(cell)
        rows.append(line)
    return rows


def _person_club_tint(_cell: Image.Image) -> None:
    return


def tree_image(scale: float, seed: int) -> Image.Image:
    rng = random.Random(seed)
    w, h = int(56 * scale), int(72 * scale)
    im = blank(w, h)
    d = ImageDraw.Draw(im)
    cx, feet = w // 2, h - 4
    d.ellipse([cx - 10, feet - 3, cx + 10, feet + 2], fill=(0, 0, 0, 60))
    trunk = (92, 58, 32, 255)
    d.rectangle([cx - 3, feet - int(22 * scale), cx + 3, feet], fill=trunk)
    canopy = (34, 110, 48, 255)
    top = feet - int(58 * scale)
    d.ellipse([cx - int(18 * scale), top, cx + int(18 * scale), top + int(28 * scale)], fill=canopy)
    d.ellipse([cx - int(14 * scale), top + int(10 * scale), cx + int(16 * scale), top + int(36 * scale)], fill=(46, 132, 58, 255))
    for _ in range(6):
        x = cx + rng.randint(-12, 12)
        y = top + rng.randint(4, 20)
        d.ellipse([x, y, x + 4, y + 3], fill=(180, 70, 70, 255) if seed == 2 else (70, 160, 70, 255))
    return im


def berries() -> Image.Image:
    im = blank(36, 28)
    d = ImageDraw.Draw(im)
    d.ellipse([4, 16, 32, 26], fill=(0, 0, 0, 50))
    for x, y, col in (
        (8, 10, (168, 40, 48, 255)),
        (16, 8, (190, 48, 56, 255)),
        (22, 12, (140, 30, 40, 255)),
        (12, 16, (40, 110, 48, 255)),
        (20, 16, (36, 96, 42, 255)),
    ):
        d.ellipse([x, y, x + 8, y + 8], fill=col)
    return im


def rock_pile(color) -> Image.Image:
    im = blank(40, 32)
    d = ImageDraw.Draw(im)
    d.ellipse([6, 22, 34, 30], fill=(0, 0, 0, 50))
    d.polygon([(8, 22), (16, 8), (26, 20)], fill=color)
    d.polygon([(18, 22), (28, 6), (36, 22)], fill=tuple(max(0, c - 30) if i < 3 else c for i, c in enumerate(color)))
    d.polygon([(12, 24), (22, 14), (30, 24)], fill=tuple(min(255, c + 24) if i < 3 else c for i, c in enumerate(color)))
    return im


def house(wide: bool = False) -> Image.Image:
    w = 88 if wide else 64
    im = blank(w, 64)
    d = ImageDraw.Draw(im)
    cx, feet = w // 2, 58
    d.ellipse([cx - 22, feet - 4, cx + 22, feet + 3], fill=(0, 0, 0, 55))
    wall = (214, 186, 130, 255)
    d.polygon([(cx - 22, feet), (cx, feet - 10), (cx + 22, feet), (cx, feet + 8)], fill=(120, 90, 48, 255))
    d.polygon([(cx - 16, feet - 2), (cx - 16, feet - 24), (cx + 16, feet - 24), (cx + 16, feet - 2)], fill=wall)
    d.polygon([(cx - 20, feet - 22), (cx, feet - 40), (cx + 20, feet - 22)], fill=(122, 42, 36, 255))
    d.rectangle([cx - 4, feet - 16, cx + 4, feet - 2], fill=(96, 58, 32, 255))
    # stilts
    d.line([(cx - 12, feet - 2), (cx - 12, feet + 4)], fill=(80, 52, 28, 255), width=2)
    d.line([(cx + 12, feet - 2), (cx + 12, feet + 4)], fill=(80, 52, 28, 255), width=2)
    return im


def town_center() -> Image.Image:
    im = blank(120, 96)
    d = ImageDraw.Draw(im)
    cx, feet = 60, 88
    d.ellipse([cx - 36, feet - 6, cx + 36, feet + 4], fill=(0, 0, 0, 55))
    d.polygon([(cx - 40, feet), (cx, feet - 16), (cx + 40, feet), (cx, feet + 10)], fill=(110, 82, 44, 255))
    d.polygon([(18, feet - 4), (18, feet - 36), (102, feet - 36), (102, feet - 4)], fill=(206, 176, 120, 255))
    d.polygon([(14, feet - 34), (60, feet - 70), (106, feet - 34)], fill=(110, 36, 32, 255))
    d.polygon([(40, feet - 48), (60, feet - 62), (80, feet - 48)], fill=(160, 50, 40, 255))
    d.rectangle([cx - 8, feet - 28, cx + 8, feet - 4], fill=(70, 42, 28, 255))
    d.rectangle([28, feet - 28, 40, feet - 16], fill=(150, 190, 200, 255))
    d.rectangle([80, feet - 28, 92, feet - 16], fill=(150, 190, 200, 255))
    return im


def granary() -> Image.Image:
    im = blank(80, 70)
    d = ImageDraw.Draw(im)
    cx, feet = 40, 64
    d.ellipse([cx - 24, feet - 4, cx + 24, feet + 3], fill=(0, 0, 0, 50))
    d.rounded_rectangle([16, feet - 36, 64, feet - 4], radius=8, fill=(196, 150, 70, 255))
    d.polygon([(12, feet - 30), (40, feet - 54), (68, feet - 30)], fill=(90, 110, 48, 255))
    d.arc([24, feet - 28, 56, feet - 8], 200, 340, fill=(120, 80, 30, 255), width=2)
    return im


def storage() -> Image.Image:
    im = blank(78, 62)
    d = ImageDraw.Draw(im)
    cx, feet = 39, 56
    d.ellipse([cx - 22, feet - 4, cx + 22, feet + 3], fill=(0, 0, 0, 50))
    d.polygon([(10, feet - 2), (10, feet - 22), (68, feet - 22), (68, feet - 2)], fill=(120, 92, 60, 255))
    d.polygon([(8, feet - 20), (39, feet - 42), (70, feet - 20)], fill=(70, 78, 84, 255))
    d.rectangle([cx - 6, feet - 16, cx + 6, feet - 2], fill=(60, 40, 24, 255))
    return im


def farm() -> Image.Image:
    im = blank(64, 40)
    d = ImageDraw.Draw(im)
    diamond(d, 32, 20, 30, 14, (86, 140, 52, 255), (60, 100, 36, 255))
    for i in range(4):
        y = 10 + i * 5
        d.line([(18, y), (46, y + 6)], fill=(196, 176, 64, 255), width=1)
    return im


def scaffold() -> Image.Image:
    im = blank(64, 56)
    d = ImageDraw.Draw(im)
    wood = (150, 110, 60, 255)
    d.line([(16, 50), (16, 16)], fill=wood, width=3)
    d.line([(48, 50), (48, 16)], fill=wood, width=3)
    d.line([(16, 16), (48, 16)], fill=wood, width=3)
    d.line([(16, 32), (48, 32)], fill=wood, width=2)
    d.line([(16, 50), (48, 16)], fill=(120, 86, 44, 255), width=2)
    return im


def icon(kind: str) -> Image.Image:
    im = blank(32, 32)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([1, 1, 30, 30], radius=3, fill=(48, 40, 28, 255), outline=(180, 150, 80, 255))
    if kind == "villager":
        d.polygon([(16, 6), (8, 14), (24, 14)], fill=(198, 156, 64, 255))
        d.rectangle([12, 14, 20, 24], fill=(52, 104, 74, 255))
    elif kind == "soldier":
        d.polygon([(16, 5), (22, 22), (10, 22)], fill=(148, 62, 44, 255))
        d.line([(16, 8), (16, 26)], fill=(90, 60, 30, 255), width=2)
    elif kind == "house":
        d.polygon([(6, 18), (16, 8), (26, 18)], fill=(122, 42, 36, 255))
        d.rectangle([10, 18, 22, 26], fill=(214, 186, 130, 255))
    elif kind == "farm":
        diamond(d, 16, 18, 10, 6, (86, 140, 52, 255))
    elif kind == "food":
        d.ellipse([8, 10, 24, 24], fill=(190, 48, 56, 255))
    elif kind == "wood":
        d.rectangle([8, 14, 24, 22], fill=(120, 78, 40, 255))
    elif kind == "gold":
        d.polygon([(16, 6), (26, 16), (16, 26), (6, 16)], fill=(220, 180, 50, 255))
    elif kind == "stone":
        d.polygon([(8, 22), (14, 8), (24, 20)], fill=(150, 150, 150, 255))
    elif kind == "pop":
        d.ellipse([11, 8, 21, 18], fill=(224, 176, 128, 255))
        d.rectangle([10, 18, 22, 26], fill=(52, 104, 74, 255))
    elif kind == "attack":
        d.line([(8, 24), (24, 8)], fill=(200, 200, 190, 255), width=3)
    elif kind == "stop":
        d.rectangle([9, 9, 23, 23], fill=(160, 40, 36, 255))
    elif kind == "archer":
        d.arc([6, 8, 26, 26], 200, 340, fill=(90, 60, 30, 255), width=2)
        d.line([(8, 16), (24, 16)], fill=(200, 190, 160, 255), width=1)
    return im


def panel() -> Image.Image:
    im = Image.new("RGBA", (96, 390), (42, 34, 24, 255))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 95, 389], outline=(168, 132, 64, 255), width=3)
    for y in range(8, 380, 14):
        d.line([(6, y), (90, y)], fill=(58, 46, 32, 255))
    return im


def res_bar() -> Image.Image:
    im = Image.new("RGBA", (520, 36), (36, 30, 22, 230))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 519, 35], outline=(168, 132, 64, 255), width=2)
    return im


def minimap_frame() -> Image.Image:
    im = blank(168, 120)
    d = ImageDraw.Draw(im)
    diamond(d, 84, 60, 78, 52, (24, 36, 22, 230), (180, 150, 70, 255))
    return im


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    # Terrain stays on the paths the map already loads, plus a third variant.
    terrain = ROOT / "assets" / "terrain"
    terrain.mkdir(parents=True, exist_ok=True)
    grass_tile(0).save(terrain / "grass.png")
    grass_tile(2).save(terrain / "grass_b.png")
    grass_tile(4).save(terrain / "grass_c.png")
    dirt_tile().save(terrain / "dirt.png")

    save_sheet("villager_idle", unit_sheet("idle", 4), (20, 47), 3)
    save_sheet("villager_walk", unit_sheet("walk", 6), (20, 47), 10)
    save_sheet("clubman_idle", unit_sheet("club", 4), (20, 47), 3)
    save_sheet("clubman_walk", unit_sheet("club", 6), (20, 47), 10)
    save_sheet("clubman_attack", unit_sheet("club", 4, attack=True), (20, 47), 8)

    save_one("town_center", town_center(), (60, 88))
    save_one("house", house(False), (32, 58))
    save_one("barracks", house(True), (44, 58))
    save_one("granary", granary(), (40, 64))
    save_one("storage_pit", storage(), (39, 56))
    save_one("farm", farm(), (32, 22))
    save_one("scaffold", scaffold(), (32, 50))
    save_one("tree", tree_image(1.0, 1), (28, 68))
    save_one("tree_small", tree_image(0.72, 3), (20, 48))
    save_one("tree_clump", tree_image(1.25, 2), (35, 84))
    save_one("berries", berries(), (18, 24))
    save_one("gold_mine", rock_pile((212, 170, 48, 255)), (20, 26))
    save_one("stone_mine", rock_pile((150, 148, 140, 255)), (20, 26))

    ui = ROOT / "assets" / "ui"
    ui.mkdir(parents=True, exist_ok=True)
    for name in ("villager", "soldier", "house", "farm", "food", "wood", "gold", "stone", "pop", "attack", "stop", "archer"):
        icon(name).save(ui / _icon_file(name))
    panel().save(ui / "panel_stone.png")
    res_bar().save(ui / "res_bar.png")
    minimap_frame().save(ui / "minimap_frame.png")
    # Button frame used by the HUD.
    frame = blank(40, 40)
    ImageDraw.Draw(frame).rounded_rectangle([1, 1, 38, 38], radius=4, outline=(190, 156, 78, 255), width=2)
    frame.save(ui / "btn_frame.png")
    print(f"wrote sheets to {OUT}")


def _icon_file(kind: str) -> str:
    return {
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
    }[kind]


if __name__ == "__main__":
    main()
