extends CanvasLayer
## Landscape mobile UI: left commands, top resource bar, diamond minimap BR.

signal camera_jump(world_pos: Vector2)
signal select_all_villagers
signal train_pressed
signal cancel_pressed

@onready var root: Control = $Root
@onready var left_panel: PanelContainer = $Root/LeftPanel
@onready var cmd_box: VBoxContainer = $Root/LeftPanel/Margin/CmdBox
@onready var sel_label: Label = $Root/LeftPanel/Margin/CmdBox/Selection
@onready var dynamic_btns: VBoxContainer = $Root/LeftPanel/Margin/CmdBox/Dynamic
@onready var res_bar: ColorRect = $Root/PlayArea/ResBar
@onready var res_label: Label = $Root/PlayArea/ResBar/Resources
@onready var pop_label: Label = $Root/PlayArea/ResBar/Pop
@onready var civ_label: Label = $Root/PlayArea/ResBar/Civ
@onready var msg_label: Label = $Root/PlayArea/Message
@onready var minimap: Control = $Root/PlayArea/Minimap
@onready var hint_label: Label = $Root/LeftPanel/Margin/CmdBox/Hint

var _msg_timer: float = 0.0
var _map_world_min := Vector2(-400, 0)
var _map_world_max := Vector2(400, 900)


func _ready() -> void:
	visible = false
	layer = 20
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.09, 0.07, 0.94)
	left_panel.add_theme_stylebox_override("panel", style)
	GameState.resources_changed.connect(_refresh)
	GameState.pop_changed.connect(_refresh)
	GameState.selection_changed.connect(_on_selection)
	GameState.message.connect(_on_message)
	civ_label.text = "Văn Lang"
	hint_label.text = "Chạm chọn · chạm lại / ngón 2 = lệnh"
	minimap.gui_input.connect(_on_minimap_input)
	minimap.draw.connect(_draw_minimap)
	_wire_fixed_buttons()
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
	var left_w: float = clampf(sz.x * 0.22, 140.0, 200.0)
	GameState.left_panel_width = left_w
	left_panel.custom_minimum_size.x = left_w
	# Minimap diamond bottom-right of play area
	var mm := 110.0
	minimap.size = Vector2(mm, mm)
	minimap.position = Vector2(sz.x - left_w - mm - 12.0, sz.y - mm - 12.0)
	res_bar.offset_left = 0
	msg_label.position = Vector2(12, 48)


func _wire_fixed_buttons() -> void:
	$Root/LeftPanel/Margin/CmdBox/Fixed/BtnAllVillagers.pressed.connect(func(): select_all_villagers.emit())
	$Root/LeftPanel/Margin/CmdBox/Fixed/BtnTrain.pressed.connect(func(): train_pressed.emit())
	$Root/LeftPanel/Margin/CmdBox/Fixed/BtnCancel.pressed.connect(func():
		GameState.build_mode = ""
		cancel_pressed.emit()
	)
	$Root/LeftPanel/Margin/CmdBox/Fixed/BtnHouse.pressed.connect(func(): _build("house"))
	$Root/LeftPanel/Margin/CmdBox/Fixed/BtnBarracks.pressed.connect(func(): _build("barracks"))
	$Root/LeftPanel/Margin/CmdBox/Fixed/BtnGranary.pressed.connect(func(): _build("granary"))
	$Root/LeftPanel/Margin/CmdBox/Fixed/BtnStorage.pressed.connect(func(): _build("storage_pit"))


func _build(key: String) -> void:
	if GameState.world and GameState.world.has_method("_try_set_build"):
		GameState.world._try_set_build(key)


func _process(delta: float) -> void:
	if not visible:
		return
	if _msg_timer > 0.0:
		_msg_timer -= delta
		if _msg_timer <= 0.0:
			msg_label.text = ""
	minimap.queue_redraw()


func _refresh() -> void:
	res_label.text = "🍞%d  🌲%d  🪨%d  🪙%d" % [GameState.food, GameState.wood, GameState.stone, GameState.gold]
	pop_label.text = "%d/%d" % [GameState.pop_used, GameState.pop_cap]


func _on_selection() -> void:
	for c in dynamic_btns.get_children():
		c.queue_free()
	if GameState.selected.is_empty():
		sel_label.text = "Chưa chọn"
		return
	var node = GameState.selected[0]
	if node is GameUnit:
		var u: GameUnit = node
		sel_label.text = "%s\nHP %.0f/%.0f" % [u.unit_key, u.hp, u.max_hp]
	elif node is BuildingEntity:
		var b: BuildingEntity = node
		sel_label.text = "%s\nHP %.0f/%.0f" % [b.data.get("name_vi", b.building_key), b.hp, b.max_hp]
		if b.complete and b.building_key in ["town_center", "barracks"]:
			var label := "Luyện Dân" if b.building_key == "town_center" else "Lính gậy"
			var btn := Button.new()
			btn.text = label
			btn.custom_minimum_size = Vector2(0, 40)
			btn.pressed.connect(func(): train_pressed.emit())
			dynamic_btns.add_child(btn)


func _on_message(text: String) -> void:
	msg_label.text = text
	_msg_timer = 2.5


func _draw_minimap() -> void:
	var r := minimap.size
	var cx := r.x * 0.5
	var cy := r.y * 0.5
	var hw := r.x * 0.48
	var hh := r.y * 0.48
	var diamond := PackedVector2Array([
		Vector2(cx, cy - hh), Vector2(cx + hw, cy), Vector2(cx, cy + hh), Vector2(cx - hw, cy)
	])
	minimap.draw_colored_polygon(diamond, Color(0.12, 0.18, 0.12, 0.85))
	minimap.draw_polyline(diamond + PackedVector2Array([diamond[0]]), Color(0.75, 0.65, 0.3, 0.9), 2.0)
	# Entities as dots in diamond space via iso-ish mapping
	for n in get_tree().get_nodes_in_group("resource_nodes"):
		if n is Node2D:
			minimap.draw_circle(_world_to_mini((n as Node2D).global_position), 2.0, Color(0.3, 0.7, 0.25))
	for n in get_tree().get_nodes_in_group("buildings"):
		if n is Node2D:
			var col := Color(0.55, 0.4, 0.25) if (n as BuildingEntity).team == GameState.player_team else Color(0.8, 0.2, 0.2)
			minimap.draw_circle(_world_to_mini((n as Node2D).global_position), 3.5, col)
	for n in get_tree().get_nodes_in_group("units"):
		if n is Node2D:
			var col := Color(0.95, 0.85, 0.4) if (n as GameUnit).team == GameState.player_team else Color(0.9, 0.25, 0.25)
			minimap.draw_circle(_world_to_mini((n as Node2D).global_position), 2.2, col)
	# Camera center
	if GameState.world and GameState.world.get("camera"):
		var cam: Camera2D = GameState.world.camera
		minimap.draw_circle(_world_to_mini(cam.global_position), 4.0, Color(1, 1, 1, 0.85))


func _world_to_mini(world: Vector2) -> Vector2:
	var t := Vector2(
		inverse_lerp(_map_world_min.x, _map_world_max.x, world.x),
		inverse_lerp(_map_world_min.y, _map_world_max.y, world.y)
	)
	t = t.clamp(Vector2.ZERO, Vector2.ONE)
	# Map square UV into diamond via iso-like squash
	var nx := (t.x - t.y)
	var ny := (t.x + t.y - 1.0)
	var cx := minimap.size.x * 0.5
	var cy := minimap.size.y * 0.5
	return Vector2(cx + nx * minimap.size.x * 0.45, cy + ny * minimap.size.y * 0.45)


func _mini_to_world(local: Vector2) -> Vector2:
	var cx := minimap.size.x * 0.5
	var cy := minimap.size.y * 0.5
	var nx := (local.x - cx) / (minimap.size.x * 0.45)
	var ny := (local.y - cy) / (minimap.size.y * 0.45)
	# Inverse of nx=x-y, ny=x+y-1
	var tx := (nx + ny + 1.0) * 0.5
	var ty := (ny - nx + 1.0) * 0.5
	tx = clampf(tx, 0.0, 1.0)
	ty = clampf(ty, 0.0, 1.0)
	return Vector2(
		lerp(_map_world_min.x, _map_world_max.x, tx),
		lerp(_map_world_min.y, _map_world_max.y, ty)
	)


func _on_minimap_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		camera_jump.emit(_mini_to_world(event.position))
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		camera_jump.emit(_mini_to_world(event.position))


func play_area_has_point(screen_pos: Vector2) -> bool:
	## True if point is in the right-side play view (not left command column).
	return screen_pos.x >= GameState.left_panel_width
