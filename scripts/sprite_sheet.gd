class_name SpriteSheet
extends RefCounted
## One original sprite sheet: columns are frames, rows are facings.

var texture: Texture2D
var cols: int = 1
var rows: int = 1
var cell_w: int = 32
var cell_h: int = 32
var hotspot := Vector2(16, 28)
var fps: float = 8.0


static func load_from(name: String) -> SpriteSheet:
	var sheet := SpriteSheet.new()
	var base := "res://assets/sheets/%s" % name
	var meta = JSON.parse_string(FileAccess.get_file_as_string(base + ".json"))
	if meta == null:
		push_error("Missing sheet json: %s" % name)
		return sheet
	sheet.cols = int(meta.get("cols", 1))
	sheet.rows = int(meta.get("rows", 1))
	sheet.cell_w = int(meta.get("cell_w", 32))
	sheet.cell_h = int(meta.get("cell_h", 32))
	sheet.hotspot = Vector2(float(meta.get("hotspot_x", 16)), float(meta.get("hotspot_y", 28)))
	sheet.fps = float(meta.get("fps", 8))
	sheet.texture = Art.tex(base + ".png")
	return sheet


func apply(sprite: Sprite2D, frame: int, row: int, flip: bool) -> void:
	if sprite == null or texture == null:
		return
	var col := posmod(frame, maxi(cols, 1))
	var r := clampi(row, 0, maxi(rows - 1, 0))
	sprite.texture = texture
	sprite.region_enabled = true
	sprite.region_rect = Rect2(col * cell_w, r * cell_h, cell_w, cell_h)
	sprite.centered = true
	sprite.flip_h = flip
	var off := Vector2(cell_w * 0.5 - hotspot.x, cell_h * 0.5 - hotspot.y)
	if flip:
		off.x = -off.x
	sprite.offset = off
	sprite.scale = Vector2.ONE
