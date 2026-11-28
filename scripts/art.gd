class_name Art
extends RefCounted
## Paths to original AoE96-style procedural sprites.

const GRASS := "res://assets/terrain/grass.png"
const GRASS_B := "res://assets/terrain/grass_b.png"
const DIRT := "res://assets/terrain/dirt.png"

const TREE := "res://assets/sprites/tree.png"
const TREE_SMALL := "res://assets/sprites/tree_small.png"
const TREE_CLUMP := "res://assets/sprites/tree_clump.png"
const BERRIES := "res://assets/sprites/berries.png"
const STONE_MINE := "res://assets/sprites/stone_mine.png"
const GOLD_MINE := "res://assets/sprites/gold_mine.png"

const VILLAGER := "res://assets/sprites/villager.png"
const CLUBMAN := "res://assets/sprites/clubman.png"
const ENEMY := "res://assets/sprites/enemy.png"

const TOWN_CENTER := "res://assets/sprites/town_center.png"
const HOUSE := "res://assets/sprites/house.png"
const BARRACKS := "res://assets/sprites/barracks.png"
const GRANARY := "res://assets/sprites/granary.png"
const STORAGE := "res://assets/sprites/storage_pit.png"
const FARM := "res://assets/sprites/farm.png"
const SCAFFOLD := "res://assets/sprites/scaffold.png"

const PANEL := "res://assets/ui/panel_stone.png"
const RES_BAR := "res://assets/ui/res_bar.png"
const MINIMAP_FRAME := "res://assets/ui/minimap_frame.png"
const ICON_FOOD := "res://assets/ui/icon_food.png"
const ICON_WOOD := "res://assets/ui/icon_wood.png"
const ICON_GOLD := "res://assets/ui/icon_gold.png"
const ICON_STONE := "res://assets/ui/icon_stone.png"
const ICON_POP := "res://assets/ui/icon_pop.png"

static func tex(path: String) -> Texture2D:
	return load(path) as Texture2D


static func building_tex(key: String, complete: bool) -> Texture2D:
	if not complete:
		return tex(SCAFFOLD)
	match key:
		"town_center":
			return tex(TOWN_CENTER)
		"house":
			return tex(HOUSE)
		"barracks":
			return tex(BARRACKS)
		"granary":
			return tex(GRANARY)
		"storage_pit":
			return tex(STORAGE)
		"farm":
			return tex(FARM)
		_:
			return tex(HOUSE)


static func unit_tex(key: String, team: int) -> Texture2D:
	if team != 0:
		return tex(ENEMY)
	match key:
		"villager":
			return tex(VILLAGER)
		"clubman":
			return tex(CLUBMAN)
		_:
			return tex(CLUBMAN)
