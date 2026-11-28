class_name Art
extends RefCounted
## Original isometric art. Sheets use the same idea as the reference pack
## (frame columns, facing rows, foot hotspot) without copying those pixels.

const GRASS := "res://assets/terrain/grass.png"
const GRASS_B := "res://assets/terrain/grass_b.png"
const GRASS_C := "res://assets/terrain/grass_c.png"
const DIRT := "res://assets/terrain/dirt.png"

const TREE := "res://assets/sheets/tree.png"
const TREE_SMALL := "res://assets/sheets/tree_small.png"
const TREE_CLUMP := "res://assets/sheets/tree_clump.png"
const BERRIES := "res://assets/sheets/berries.png"
const STONE_MINE := "res://assets/sheets/stone_mine.png"
const GOLD_MINE := "res://assets/sheets/gold_mine.png"

const PANEL := "res://assets/ui/panel_stone.png"
const RES_BAR := "res://assets/ui/res_bar.png"
const MINIMAP_FRAME := "res://assets/ui/minimap_frame.png"
const ICON_FOOD := "res://assets/ui/icon_food.png"
const ICON_WOOD := "res://assets/ui/icon_wood.png"
const ICON_GOLD := "res://assets/ui/icon_gold.png"
const ICON_STONE := "res://assets/ui/icon_stone.png"
const ICON_POP := "res://assets/ui/icon_pop.png"

static var _tex_cache := {}
static var _sheet_cache := {}


static func tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path]
	var res := load(path) as Texture2D
	if res == null:
		var img := Image.new()
		if img.load(path) == OK:
			res = ImageTexture.create_from_image(img)
	_tex_cache[path] = res
	return res


static func sheet(name: String) -> SpriteSheet:
	if _sheet_cache.has(name):
		return _sheet_cache[name]
	var loaded := SpriteSheet.load_from(name)
	_sheet_cache[name] = loaded
	return loaded


static func unit_sheet(key: String, action: String) -> SpriteSheet:
	var who := "villager" if key == "villager" else "clubman"
	var act := action
	if who == "villager" and act == "attack":
		act = "idle"
	if act != "walk" and act != "attack":
		act = "idle"
	return sheet("%s_%s" % [who, act])


static func building_sheet(key: String, complete: bool) -> SpriteSheet:
	if not complete:
		return sheet("scaffold")
	return sheet(key)
