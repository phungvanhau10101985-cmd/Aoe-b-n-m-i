#!/usr/bin/env python3
"""Generate ORIGINAL 1996-RTS-style pixel/isometric sprites for Đế Chế Việt.
Not derived from Ensemble/Microsoft assets — procedural drawings only.
"""
from __future__ import annotations
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
SPR = ROOT / "assets" / "sprites"
UI = ROOT / "assets" / "ui"
TER = ROOT / "assets" / "terrain"
for d in (SPR, UI, TER):
    d.mkdir(parents=True, exist_ok=True)


def new(w, h, color=(0, 0, 0, 0)):
    return Image.new("RGBA", (w, h), color)


def diamond(draw, cx, cy, hw, hh, fill, outline=None):
    pts = [(cx, cy - hh), (cx + hw, cy), (cx, cy + hh), (cx - hw, cy)]
    draw.polygon(pts, fill=fill, outline=outline)


def soft_shadow(img, offset=(3, 2), blur=1, alpha=70):
    sh = Image.new("RGBA", img.size, (0, 0, 0, 0))
    alpha_ch = img.split()[3]
    shadow = Image.new("RGBA", img.size, (0, 0, 0, 0))
    shadow.paste((0, 0, 0, alpha), (0, 0), alpha_ch)
    shadow = shadow.filter(ImageFilter.GaussianBlur(blur))
    out = new(img.size[0] + abs(offset[0]) + 4, img.size[1] + abs(offset[1]) + 4)
    ox, oy = max(0, offset[0]), max(0, offset[1])
    out.paste(shadow, (ox + 2, oy + 2), shadow)
    out.paste(img, (2, 2), img)
    return out


def grass_tile():
    img = new(64, 32)
    d = ImageDraw.Draw(img)
    # warm grass diamond
    base = (62, 110, 48, 255)
    light = (78, 128, 58, 255)
    dark = (48, 88, 38, 255)
    diamond(d, 32, 16, 31, 15, base)
    # subtle checker noise
    for y in range(32):
        for x in range(64):
            # inside diamond approx
            nx = (x - 32) / 31.0
            ny = (y - 16) / 15.0
            if abs(nx) + abs(ny) > 1.0:
                continue
            n = (x * 17 + y * 31) % 7
            if n == 0:
                img.putpixel((x, y), light if (x + y) % 2 == 0 else dark)
            elif n == 1:
                img.putpixel((x, y), (55, 100, 42, 255))
    # edge darken
    diamond(d, 32, 16, 31, 15, None, outline=(40, 70, 30, 180))
    img.save(TER / "grass.png")
    # variant
    img2 = img.copy()
    d2 = ImageDraw.Draw(img2)
    for i in range(8):
        x = 16 + (i * 5) % 30
        y = 10 + (i * 3) % 12
        d2.point((x, y), fill=(90, 140, 55, 200))
    img2.save(TER / "grass_b.png")


def dirt_tile():
    img = new(64, 32)
    d = ImageDraw.Draw(img)
    diamond(d, 32, 16, 31, 15, (110, 90, 55, 255), outline=(80, 65, 40, 200))
    for i in range(20):
        x, y = 12 + (i * 7) % 40, 8 + (i * 5) % 16
        d.point((x, y), fill=(95, 75, 45, 255))
    img.save(TER / "dirt.png")


def tree_sprite(name="tree", tall=True):
    w, h = 48, 64 if tall else 52
    img = new(w, h)
    d = ImageDraw.Draw(img)
    # trunk
    tx, ty = w // 2, h - 10
    d.rectangle([tx - 2, ty - 14, tx + 2, ty], fill=(90, 55, 28, 255))
    # layered canopy blobs (bushy 90s look)
    greens = [(28, 78, 28), (34, 95, 34), (22, 65, 22), (45, 110, 40)]
    layers = [
        (0, -28, 16), (-8, -20, 14), (8, -20, 14),
        (-10, -10, 13), (10, -10, 13), (0, -14, 15),
        (-6, -4, 12), (6, -4, 12), (0, 0, 11),
    ]
    for i, (ox, oy, r) in enumerate(layers):
        c = greens[i % len(greens)]
        d.ellipse([tx + ox - r, ty - 18 + oy - r, tx + ox + r, ty - 18 + oy + r], fill=(*c, 255))
    # highlight
    d.ellipse([tx - 6, ty - 40, tx + 2, ty - 32], fill=(70, 140, 60, 160))
    # ground shadow ellipse
    sh = new(w, h)
    sd = ImageDraw.Draw(sh)
    sd.ellipse([tx - 14, ty - 2, tx + 14, ty + 6], fill=(0, 0, 0, 70))
    out = Image.alpha_composite(sh, img)
    out.save(SPR / f"{name}.png")


def tree_clump():
    """Dense tree cluster like mockup borders."""
    base = new(96, 80)
    parts = []
    for i, (dx, dy, tall) in enumerate([(-18, 8, True), (10, 4, True), (-4, -6, False), (22, 12, False), (-28, -2, False)]):
        tree_sprite(f"_tmp_tree_{i}", tall)
        t = Image.open(SPR / f"_tmp_tree_{i}.png")
        parts.append((dx, dy, t))
    for dx, dy, t in sorted(parts, key=lambda p: p[1]):
        base.alpha_composite(t, (30 + dx, 10 + dy))
    base.save(SPR / "tree_clump.png")
    for i in range(5):
        (SPR / f"_tmp_tree_{i}.png").unlink(missing_ok=True)


def unit_sprite(name, tunic, head, accent, weapon=None):
    img = new(32, 40)
    d = ImageDraw.Draw(img)
    # soft shadow
    d.ellipse([8, 32, 24, 38], fill=(0, 0, 0, 60))
    # legs
    d.rectangle([12, 26, 15, 33], fill=(70, 50, 35, 255))
    d.rectangle([17, 26, 20, 33], fill=(70, 50, 35, 255))
    # body
    d.rounded_rectangle([10, 14, 22, 27], radius=2, fill=tunic)
    # head
    d.ellipse([11, 6, 21, 16], fill=head)
    # headwrap / hair
    d.arc([11, 5, 21, 14], 180, 0, fill=accent, width=2)
    if weapon == "club":
        d.line([(22, 16), (28, 10)], fill=(120, 80, 40, 255), width=2)
        d.ellipse([26, 7, 30, 11], fill=(90, 60, 30, 255))
    elif weapon == "sword":
        d.line([(22, 18), (29, 10)], fill=(180, 185, 190, 255), width=2)
    elif weapon == "bow":
        d.arc([20, 10, 30, 26], 270, 90, fill=(100, 70, 40, 255), width=2)
    out = soft_shadow(img, (2, 1), 0, 50)
    out.save(SPR / f"{name}.png")


def building_iso(name, w_foot=3, style="stone", roof="thatch", under_construction=False):
    """Classic isometric building footprint."""
    tw, th = 64, 32
    width = tw * w_foot // 2 + 40
    height = 90 + w_foot * 8
    img = new(width, height)
    d = ImageDraw.Draw(img)
    cx, base_y = width // 2, height - 18
    hw = 18 + w_foot * 10
    hh = 10 + w_foot * 4
    wall_h = 28 + w_foot * 4

    # ground shadow
    diamond(d, cx + 2, base_y + 2, hw + 2, hh + 1, (0, 0, 0, 55))

    if under_construction:
        # wood frame scaffolding
        wood = (140, 100, 55, 255)
        # footprint
        diamond(d, cx, base_y, hw, hh, (120, 95, 60, 180), outline=(90, 70, 40, 255))
        # uprights
        for ox in (-hw + 8, 0, hw - 8):
            top = (cx + ox, base_y - wall_h)
            bot = (cx + ox, base_y - abs(ox) * hh // max(hw, 1))
            # simplified posts
            d.line([(cx + ox // 2, base_y - 4), (cx + ox // 2, base_y - wall_h)], fill=wood, width=2)
        # cross beams
        d.line([(cx - hw + 6, base_y - wall_h + 6), (cx + hw - 6, base_y - wall_h + 6)], fill=wood, width=2)
        d.line([(cx - hw + 10, base_y - wall_h // 2), (cx + hw - 10, base_y - wall_h // 2)], fill=(160, 120, 70, 255), width=2)
        # ladder-ish
        d.line([(cx + hw - 12, base_y), (cx + hw - 18, base_y - wall_h)], fill=wood, width=2)
        img.save(SPR / f"{name}.png")
        return

    # walls - isometric box: left, right, top
    if style == "stone":
        left_c, right_c, top_c = (110, 105, 95, 255), (85, 80, 72, 255), (130, 125, 115, 255)
        mortar = (70, 68, 62, 180)
    elif style == "wood":
        left_c, right_c, top_c = (150, 110, 70, 255), (120, 85, 55, 255), (170, 130, 85, 255)
        mortar = (90, 65, 40, 180)
    else:  # plaster / hut
        left_c, right_c, top_c = (180, 160, 120, 255), (150, 130, 95, 255), (200, 180, 140, 255)
        mortar = (120, 100, 70, 150)

    # left face
    left_face = [
        (cx - hw, base_y),
        (cx, base_y + hh),
        (cx, base_y + hh - wall_h),
        (cx - hw, base_y - wall_h),
    ]
    d.polygon(left_face, fill=left_c)
    # right face
    right_face = [
        (cx + hw, base_y),
        (cx, base_y + hh),
        (cx, base_y + hh - wall_h),
        (cx + hw, base_y - wall_h),
    ]
    d.polygon(right_face, fill=right_c)

    # door
    door = (70, 45, 25, 255)
    d.polygon([
        (cx - 4, base_y + hh - 2),
        (cx + 4, base_y + hh - 2),
        (cx + 4, base_y + hh - 16),
        (cx - 4, base_y + hh - 16),
    ], fill=door)

    # roof
    roof_h = 18 + w_foot * 3
    if roof == "thatch":
        rc, rd = (160, 120, 55, 255), (130, 95, 40, 255)
    elif roof == "blue":
        rc, rd = (70, 110, 160, 255), (50, 85, 130, 255)
    elif roof == "red":
        rc, rd = (160, 70, 55, 255), (130, 50, 40, 255)
    else:  # stone flat / moss
        rc, rd = (100, 110, 90, 255), (80, 90, 70, 255)

    roof_pts_l = [
        (cx - hw, base_y - wall_h),
        (cx, base_y + hh - wall_h),
        (cx, base_y + hh - wall_h - roof_h),
        (cx - hw // 2, base_y - wall_h - roof_h - 4),
    ]
    roof_pts_r = [
        (cx + hw, base_y - wall_h),
        (cx, base_y + hh - wall_h),
        (cx, base_y + hh - wall_h - roof_h),
        (cx + hw // 2, base_y - wall_h - roof_h - 4),
    ]
    if roof == "flat":
        diamond(d, cx, base_y - wall_h + 2, hw - 2, hh - 1, rc, outline=rd)
        # moss accents
        d.ellipse([cx - 10, base_y - wall_h - 4, cx - 2, base_y - wall_h + 2], fill=(60, 100, 50, 200))
        d.ellipse([cx + 4, base_y - wall_h - 2, cx + 12, base_y - wall_h + 4], fill=(55, 95, 45, 180))
    else:
        d.polygon(roof_pts_l, fill=rc)
        d.polygon(roof_pts_r, fill=rd)
        # ridge
        d.line([(cx - hw // 2, base_y - wall_h - roof_h - 4), (cx + hw // 2, base_y - wall_h - roof_h - 4)], fill=(200, 180, 120, 200), width=1)

    # awning for market
    if style == "market":
        aw = (55, 100, 170, 230)
        d.polygon([
            (cx - hw + 4, base_y - wall_h // 2),
            (cx + hw - 4, base_y - wall_h // 2),
            (cx + hw - 8, base_y - wall_h // 2 + 10),
            (cx - hw + 8, base_y - wall_h // 2 + 10),
        ], fill=aw)
        d.line([(cx - hw + 6, base_y - wall_h // 2), (cx - hw + 10, base_y)], fill=(100, 70, 40, 255), width=1)
        d.line([(cx + hw - 6, base_y - wall_h // 2), (cx + hw - 10, base_y)], fill=(100, 70, 40, 255), width=1)

    # windows
    if style == "stone" and w_foot >= 3:
        d.rectangle([cx - hw + 12, base_y - wall_h + 10, cx - hw + 18, base_y - wall_h + 16], fill=(40, 50, 60, 255))
        d.rectangle([cx + hw - 18, base_y - wall_h + 10, cx + hw - 12, base_y - wall_h + 16], fill=(40, 50, 60, 255))

    img.save(SPR / f"{name}.png")


def resource_pile(name, kind):
    img = new(40, 36)
    d = ImageDraw.Draw(img)
    d.ellipse([6, 26, 34, 34], fill=(0, 0, 0, 50))
    if kind == "wood":
        # already have trees; fallen logs
        for i, (x, y) in enumerate([(8, 18), (14, 20), (10, 22)]):
            d.rectangle([x, y, x + 18, y + 4], fill=(120, 80, 40, 255))
            d.ellipse([x + 16, y, x + 20, y + 4], fill=(100, 65, 30, 255))
    elif kind == "food":
        for ox, oy in [(12, 14), (20, 16), (16, 20), (24, 12)]:
            d.ellipse([ox, oy, ox + 8, oy + 8], fill=(170, 40, 55, 255))
            d.ellipse([ox + 2, oy + 1, ox + 5, oy + 4], fill=(200, 70, 80, 200))
    elif kind == "stone":
        d.polygon([(8, 22), (14, 10), (24, 12), (30, 20), (22, 28), (10, 26)], fill=(130, 130, 135, 255), outline=(90, 90, 95, 255))
        d.polygon([(16, 18), (22, 14), (26, 20)], fill=(150, 150, 155, 255))
    elif kind == "gold":
        for ox, oy in [(12, 16), (18, 12), (22, 18), (15, 22)]:
            d.ellipse([ox, oy, ox + 10, oy + 8], fill=(220, 180, 40, 255), outline=(180, 140, 20, 255))
    img.save(SPR / f"{name}.png")


def ui_panel():
    """Stone-framed left panel texture."""
    w, h = 200, 400
    img = new(w, h, (45, 42, 38, 255))
    d = ImageDraw.Draw(img)
    # weathered stone noise
    for y in range(h):
        for x in range(w):
            n = (x * 13 + y * 29) % 11
            if n < 2:
                c = 40 + n * 8
                img.putpixel((x, y), (c, c - 2, c - 5, 255))
            elif n == 5:
                img.putpixel((x, y), (55, 50, 45, 255))
    # outer gold-brown bezel
    for i, col in enumerate([(120, 90, 40, 255), (160, 125, 55, 255), (90, 70, 30, 255)]):
        d.rectangle([i, i, w - 1 - i, h - 1 - i], outline=col)
    # inner etched line
    d.rectangle([8, 8, w - 9, h - 9], outline=(70, 60, 40, 200))
    # corner ornaments
    for cx, cy in [(14, 14), (w - 15, 14), (14, h - 15), (w - 15, h - 15)]:
        d.ellipse([cx - 4, cy - 4, cx + 4, cy + 4], outline=(180, 140, 60, 255))
    img.save(UI / "panel_stone.png")


def ui_button_frame():
    img = new(56, 56, (35, 32, 28, 255))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 55, 55], outline=(150, 115, 50, 255))
    d.rectangle([1, 1, 54, 54], outline=(90, 70, 30, 255))
    d.rectangle([3, 3, 52, 52], outline=(60, 50, 35, 255))
    img.save(UI / "btn_frame.png")


def icon_button(name, draw_fn, letter, tint=None):
    img = new(56, 56, (40, 36, 32, 255))
    d = ImageDraw.Draw(img)
    # frame
    d.rectangle([0, 0, 55, 55], outline=(160, 125, 55, 255))
    d.rectangle([1, 1, 54, 54], outline=(100, 75, 35, 255))
    # content area
    content = new(48, 40)
    draw_fn(ImageDraw.Draw(content), content)
    img.alpha_composite(content, (4, 4))
    if tint:
        overlay = new(56, 56, tint)
        img = Image.alpha_composite(img, overlay)
    # letter
    try:
        font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf", 14)
    except Exception:
        font = ImageFont.load_default()
    d = ImageDraw.Draw(img)
    d.text((28, 42), letter, fill=(245, 245, 240, 255), font=font, anchor="mm")
    img.save(UI / f"btn_{name}.png")


def draw_house_icon(d, _img):
    d.polygon([(24, 8), (40, 18), (8, 18)], fill=(170, 60, 50, 255))
    d.rectangle([12, 18, 36, 34], fill=(150, 140, 125, 255))
    d.rectangle([20, 24, 28, 34], fill=(70, 45, 25, 255))


def draw_farm_icon(d, _img):
    d.rectangle([8, 20, 40, 34], fill=(100, 140, 60, 255))
    d.polygon([(24, 6), (42, 18), (6, 18)], fill=(160, 120, 55, 255))
    d.rectangle([18, 18, 30, 28], fill=(140, 100, 60, 255))
    # fence
    for x in range(10, 40, 6):
        d.line([(x, 30), (x, 36)], fill=(120, 90, 50, 255), width=1)


def draw_villager_icon(d, _img):
    d.ellipse([16, 6, 32, 22], fill=(210, 170, 130, 255))
    d.arc([16, 4, 32, 18], 180, 0, fill=(240, 240, 235, 255), width=3)
    d.rounded_rectangle([14, 20, 34, 36], radius=3, fill=(120, 75, 45, 255))


def draw_soldier_icon(d, _img):
    d.ellipse([16, 8, 32, 22], fill=(200, 160, 120, 255))
    d.rectangle([14, 6, 34, 12], fill=(50, 90, 50, 255))  # helmet
    d.rounded_rectangle([14, 20, 34, 36], radius=2, fill=(45, 85, 50, 255))


def draw_archer_icon(d, _img):
    d.ellipse([16, 8, 32, 22], fill=(200, 160, 120, 255))
    d.rounded_rectangle([14, 20, 34, 36], radius=2, fill=(90, 70, 50, 255))
    d.arc([30, 10, 44, 34], 270, 90, fill=(140, 100, 55, 255), width=2)


def draw_attack_icon(d, _img):
    d.line([(12, 32), (36, 10)], fill=(190, 195, 200, 255), width=4)
    d.polygon([(36, 10), (42, 8), (38, 16)], fill=(210, 210, 215, 255))
    d.rectangle([10, 30, 16, 34], fill=(120, 80, 40, 255))


def draw_stop_icon(d, _img):
    d.ellipse([10, 8, 38, 34], fill=(160, 50, 45, 255), outline=(100, 30, 25, 255))
    d.ellipse([16, 12, 32, 26], fill=(210, 170, 140, 255))
    d.ellipse([20, 15, 24, 19], fill=(40, 30, 25, 255))
    d.ellipse([26, 15, 30, 19], fill=(40, 30, 25, 255))


def resource_icons():
    # meat
    img = new(18, 14)
    d = ImageDraw.Draw(img)
    d.ellipse([2, 2, 16, 12], fill=(160, 50, 45, 255))
    d.ellipse([4, 3, 10, 9], fill=(190, 80, 70, 255))
    d.rectangle([14, 4, 17, 8], fill=(230, 220, 200, 255))
    img.save(UI / "icon_food.png")
    # wood logs
    img = new(18, 14)
    d = ImageDraw.Draw(img)
    d.rectangle([2, 4, 16, 8], fill=(120, 80, 40, 255))
    d.rectangle([3, 8, 15, 12], fill=(100, 65, 30, 255))
    d.ellipse([14, 4, 17, 8], fill=(140, 95, 50, 255))
    img.save(UI / "icon_wood.png")
    # gold coin
    img = new(16, 16)
    d = ImageDraw.Draw(img)
    d.ellipse([1, 1, 14, 14], fill=(220, 180, 40, 255), outline=(180, 140, 20, 255))
    d.polygon([(8, 3), (9, 7), (13, 7), (10, 9), (11, 13), (8, 11), (5, 13), (6, 9), (3, 7), (7, 7)], fill=(240, 210, 80, 255))
    img.save(UI / "icon_gold.png")
    # stone
    img = new(18, 14)
    d = ImageDraw.Draw(img)
    d.polygon([(2, 10), (6, 3), (12, 4), (16, 9), (10, 13), (4, 12)], fill=(130, 130, 135, 255), outline=(90, 90, 95))
    img.save(UI / "icon_stone.png")
    # pop bust
    img = new(14, 16)
    d = ImageDraw.Draw(img)
    d.ellipse([2, 1, 12, 11], fill=(140, 140, 145, 255))
    d.polygon([(3, 10), (11, 10), (13, 15), (1, 15)], fill=(120, 120, 125, 255))
    img.save(UI / "icon_pop.png")


def minimap_frame():
    """Gold diamond bezel only — center stays transparent for live map draw."""
    img = new(130, 130, (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx, cy = 65, 65
    for hw, hh, col, w in [
        (60, 58, (170, 130, 50, 255), 3),
        (56, 54, (100, 75, 30, 255), 2),
        (53, 51, (200, 160, 70, 180), 1),
    ]:
        pts = [(cx, cy - hh), (cx + hw, cy), (cx, cy + hh), (cx - hw, cy), (cx, cy - hh)]
        d.line(pts, fill=col, width=w)
    img.save(UI / "minimap_frame.png")


def res_bar_bg():
    img = new(640, 28, (8, 8, 8, 230))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 639, 27], outline=(70, 55, 30, 200))
    img.save(UI / "res_bar.png")


def main():
    grass_tile()
    dirt_tile()
    tree_sprite("tree")
    tree_sprite("tree_small", tall=False)
    tree_clump()
    unit_sprite("villager", (130, 85, 50, 255), (210, 170, 130, 255), (240, 240, 235, 255))
    unit_sprite("clubman", (50, 90, 55, 255), (200, 160, 120, 255), (40, 70, 40, 255), "club")
    unit_sprite("enemy", (140, 45, 40, 255), (200, 160, 120, 255), (80, 30, 25, 255), "sword")

    building_iso("town_center", 3, "stone", "flat")
    building_iso("house", 2, "hut", "thatch")
    building_iso("barracks", 3, "wood", "thatch")
    building_iso("granary", 3, "market", "blue")
    building_iso("storage_pit", 3, "wood", "thatch")
    building_iso("farm", 3, "hut", "thatch")
    building_iso("scaffold", 3, "wood", "thatch", under_construction=True)

    resource_pile("berries", "food")
    resource_pile("stone_mine", "stone")
    resource_pile("gold_mine", "gold")
    # wood uses tree sprite

    ui_panel()
    ui_button_frame()
    icon_button("house", draw_house_icon, "H")
    icon_button("farm", draw_farm_icon, "F")
    icon_button("villager", draw_villager_icon, "V")
    icon_button("soldier", draw_soldier_icon, "S")
    icon_button("archer", draw_archer_icon, "A")
    icon_button("attack", draw_attack_icon, "X")
    icon_button("stop", draw_stop_icon, "Z", tint=(80, 20, 15, 60))
    resource_icons()
    minimap_frame()
    res_bar_bg()
    print("Generated art into", SPR, UI, TER)


if __name__ == "__main__":
    main()
