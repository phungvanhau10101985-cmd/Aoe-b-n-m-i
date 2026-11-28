extends CanvasLayer
## Landscape AoE96-style HUD: stone left icon column, top resources, diamond minimap.

signal camera_jump(world_pos: Vector2)
signal select_all_villagers
signal train_pressed
signal cancel_pressed
signal attack_pressed
signal stop_pressed

@onready var root: Control = $Root
@onready var left_panel: TextureRect = $Root/LeftPanel
@onready var btn_grid: GridContainer = $Root/LeftPanel/Margin/VBox/BtnGrid
@onready var sel_label: Label = $Root/LeftPanel/Margin/VBox/Selection
@onready var play_area: Control = $Root/PlayArea
@onready var res_bar: TextureRect = $Root/PlayArea/ResBar
@onready var food_l: Label = $Root/PlayArea/ResBar/Icons/Food
@onready var wood_l: Label = $Root/PlayArea/ResBar/Icons/Wood
@onready var gold_l: Label = $Root/PlayArea/ResBar/Icons/Gold
@onready var stone_l: Label = $Root/PlayArea/ResBar/Icons/Stone
@onready var pop_l: Label = $Root/PlayArea/ResBar/Icons/Pop
@onready var food_icon: TextureRect = $Root/PlayArea/ResBar/Icons/FoodIcon
@onready var wood_icon: TextureRect = $Root/PlayArea/ResBar/Icons/WoodIcon
@onready var gold_icon: TextureRect = $Root/PlayArea/ResBar/Icons/GoldIcon
@onready var stone_icon: TextureRect = $Root/PlayArea/ResBar/Icons/StoneIcon
@onready var pop_icon: TextureRect = $Root/PlayArea/ResBar/Icons/PopIcon
@onready var msg_label: Label = $Root/PlayArea/Message
@onready var minimap: Control = $Root/PlayArea/Minimap
@onready var minimap_frame: TextureRect = $Root/PlayArea/Minimap/Frame

var _msg_timer: float = 0.0
var _map_world_min := Vector2(-420, -20)
var _map_world_max := Vector2(420, 920)
var _btns: Dictionary = {}


func _ready() -> void:
	visible = false
	layer = 20
	left_panel.texture = Art.tex(Art.PANEL)
	res_bar.texture = Art.tex(Art.RES_BAR)
	minimap_frame.texture = Art.tex(Art.MINIMAP_FRAME)
	food_icon.texture = Art.tex(Art.ICON_FOOD)
	wood_icon.texture = Art.tex(Art.ICON_WOOD)
	gold_icon.texture = Art.tex(Art.ICON_GOLD)
	stone_icon.texture = Art.tex(Art.ICON_STONE)
	pop_icon.texture = Art.tex(Art.ICON_POP)
	_build_icon_buttons()
	GameState.resources_changed.connect(_refresh)
	GameState.pop_changed.connect(_refresh)
	GameState.selection_changed.connect(_on_selection)
	GameState.message.connect(_on_message)
	minimap.gui_input.connect(_on_minimap_input)
	minimap.draw.connect(_draw_minimap)
	_refresh()
	_on_selection()
	get_viewport().size_changed.connect(_fit_layout)
	call_deferred("_fit_layout")


func activate(on: bool) -> void:
	visible = on
	if on:
		_fit_layout()
		_refresh()
		_on_selection()


func _fit_layout() -> void:
	var sz := get_viewport().get_visible_rect().size
	var left_w: float = clampf(sz.x * 0.24, 160.0, 210.0)
	GameState.left_panel_width = left_w
	left_panel.custom_minimum_size.x = left_w
	var mm := 120.0
	minimap.size = Vector2(mm, mm)
	minimap.position = Vector2(sz.x - left_w - mm - 10.0, sz.y - mm - 10.0)
	minimap_frame.size = Vector2(mm, mm)
	msg_label.position = Vector2(10, 34)


func _build_icon_buttons() -> void:
	for c in btn_grid.get_children():
		c.queue_free()
	_btns.clear()
	var specs := [
		["house", "H", func(): _build("house")],
		["farm", "F", func(): _build("granary")],
		["villager", "V", func(): _train_villager()],
		["soldier", "S", func(): _train_soldier()],
		["archer", "A", func(): GameState.toast("Cung thủ — Đời Công Cụ")],
		["attack", "X", func(): attack_pressed.emit()],
		["stop", "Z", func(): stop_pressed.emit()],
	]
	for spec in specs:
		var tex_path := "res://assets/ui/btn_%s.png" % spec[0]
		var btn := TextureButton.new()
		btn.texture_normal = load(tex_path)
		btn.ignore_texture_size = true
		btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		btn.custom_minimum_size = Vector2(56, 56)
		btn.pressed.connect(spec[2])
		btn.tooltip_text = str(spec[1])
		btn_grid.add_child(btn)
		_btns[spec[0]] = btn
	# Fill 3-col grid: 7 buttons → add spacer feel with empty Control for last 2 slots? mockup has Z alone on bottom — OK


func _build(key: String) -> void:
	if GameState.world and GameState.world.has_method("_try_set_build"):
		GameState.world._try_set_build(key)


func _train_villager() -> void:
	for n in GameState.selected:
		if n is BuildingEntity and n.building_key == "town_center" and n.complete:
			n.enqueue_train("villager")
			return
	# Prefer TC auto
	for n in get_tree().get_nodes_in_group("player_buildings"):
		if n is BuildingEntity and n.building_key == "town_center" and n.is_complete():
			GameState.set_selection([n])
			n.enqueue_train("villager")
			return
	GameState.toast("Cần Trung tâm thành")


func _train_soldier() -> void:
	for n in GameState.selected:
		if n is BuildingEntity and n.building_key == "barracks" and n.complete:
			n.enqueue_train("clubman")
			return
	for n in get_tree().get_nodes_in_group("player_buildings"):
		if n is BuildingEntity and n.building_key == "barracks" and n.is_complete():
			GameState.set_selection([n])
			n.enqueue_train("clubman")
			return
	GameState.toast("Cần Barracks")


func _process(delta: float) -> void:
	if not visible:
		return
	if _msg_timer > 0.0:
		_msg_timer -= delta
		if _msg_timer <= 0.0:
			msg_label.text = ""
	minimap.queue_redraw()


func _refresh() -> void:
	food_l.text = str(GameState.food)
	wood_l.text = str(GameState.wood)
	gold_l.text = str(GameState.gold)
	stone_l.text = str(GameState.stone)
	pop_l.text = "%d/%d" % [GameState.pop_used, GameState.pop_cap]


func _on_selection() -> void:
	if GameState.selected.is_empty():
		sel_label.text = ""
		return
	var node = GameState.selected[0]
	if node is GameUnit:
		sel_label.text = "%s  %.0f/%.0f" % [(node as GameUnit).unit_key, (node as GameUnit).hp, (node as GameUnit).max_hp]
	elif node is BuildingEntity:
		var b: BuildingEntity = node
		sel_label.text = "%s  %.0f/%.0f" % [b.data.get("name_vi", b.building_key), b.hp, b.max_hp]


func _on_message(text: String) -> void:
	msg_label.text = text
	_msg_timer = 2.5


func _draw_minimap() -> void:
	var r := minimap.size
	var cx := r.x * 0.5
	var cy := r.y * 0.5
	var hw := r.x * 0.42
	var hh := r.y * 0.42
	# fog-style green diamond fill under frame
	var diamond := PackedVector2Array([
		Vector2(cx, cy - hh), Vector2(cx + hw, cy), Vector2(cx, cy + hh), Vector2(cx - hw, cy)
	])
	minimap.draw_colored_polygon(diamond, Color(0.2, 0.42, 0.18, 0.95))
	for n in get_tree().get_nodes_in_group("resource_nodes"):
		if n is Node2D:
			minimap.draw_circle(_world_to_mini((n as Node2D).global_position), 1.6, Color(0.15, 0.35, 0.12))
	for n in get_tree().get_nodes_in_group("buildings"):
		if n is BuildingEntity:
			var col := Color(0.25, 0.55, 0.95) if n.team == GameState.player_team else Color(0.9, 0.2, 0.2)
			minimap.draw_circle(_world_to_mini(n.global_position), 3.0, col)
	for n in get_tree().get_nodes_in_group("units"):
		if n is GameUnit:
			var col := Color(0.3, 0.65, 1.0) if n.team == GameState.player_team else Color(0.95, 0.25, 0.25)
			minimap.draw_circle(_world_to_mini(n.global_position), 2.0, col)
	if GameState.world and GameState.world.get("camera"):
		var cam: Camera2D = GameState.world.camera
		minimap.draw_circle(_world_to_mini(cam.global_position), 3.5, Color(1, 1, 1, 0.9))


func _world_to_mini(world: Vector2) -> Vector2:
	var t := Vector2(
		inverse_lerp(_map_world_min.x, _map_world_max.x, world.x),
		inverse_lerp(_map_world_min.y, _map_world_max.y, world.y)
	).clamp(Vector2.ZERO, Vector2.ONE)
	var nx := (t.x - t.y)
	var ny := (t.x + t.y - 1.0)
	return Vector2(minimap.size.x * 0.5 + nx * minimap.size.x * 0.4, minimap.size.y * 0.5 + ny * minimap.size.y * 0.4)


func _mini_to_world(local: Vector2) -> Vector2:
	var cx := minimap.size.x * 0.5
	var cy := minimap.size.y * 0.5
	var nx := (local.x - cx) / (minimap.size.x * 0.4)
	var ny := (local.y - cy) / (minimap.size.y * 0.4)
	var tx := clampf((nx + ny + 1.0) * 0.5, 0.0, 1.0)
	var ty := clampf((ny - nx + 1.0) * 0.5, 0.0, 1.0)
	return Vector2(lerp(_map_world_min.x, _map_world_max.x, tx), lerp(_map_world_min.y, _map_world_max.y, ty))


func _on_minimap_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		camera_jump.emit(_mini_to_world(event.position))
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		camera_jump.emit(_mini_to_world(event.position))


func play_area_has_point(screen_pos: Vector2) -> bool:
	return screen_pos.x >= GameState.left_panel_width
