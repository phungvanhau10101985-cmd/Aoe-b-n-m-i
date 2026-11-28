extends CanvasLayer
## Desktop HUD: resources, selection panel, build/train buttons.

@onready var res_label: Label = $TopBar/Resources
@onready var pop_label: Label = $TopBar/Pop
@onready var civ_label: Label = $TopBar/Civ
@onready var sel_label: Label = $Bottom/Selection
@onready var msg_label: Label = $Message
@onready var btn_row: HBoxContainer = $Bottom/Buttons
@onready var help_label: Label = $Bottom/Help

var _msg_timer: float = 0.0


func _ready() -> void:
	GameState.resources_changed.connect(_refresh)
	GameState.pop_changed.connect(_refresh)
	GameState.selection_changed.connect(_on_selection)
	GameState.message.connect(_on_message)
	civ_label.text = "Văn Lang (Shang)"
	help_label.text = "LMB chọn · RMB lệnh · H Nhà · B Barracks · G Granary · S Kho · Q luyện · . chọn dân · WASD/QE camera"
	_refresh()
	_on_selection()
	call_deferred("_sync_visibility")


func _sync_visibility() -> void:
	visible = not GameState.mobile_layout


func _process(delta: float) -> void:
	if _msg_timer > 0.0:
		_msg_timer -= delta
		if _msg_timer <= 0.0:
			msg_label.text = ""


func _refresh() -> void:
	res_label.text = "🍞 %d   🌲 %d   🪨 %d   🪙 %d" % [GameState.food, GameState.wood, GameState.stone, GameState.gold]
	pop_label.text = "Pop %d / %d" % [GameState.pop_used, GameState.pop_cap]


func _on_selection() -> void:
	for c in btn_row.get_children():
		c.queue_free()
	if GameState.selected.is_empty():
		sel_label.text = "Chưa chọn"
		return
	var node = GameState.selected[0]
	if node is GameUnit:
		var u: GameUnit = node
		sel_label.text = "%s  HP %.0f/%.0f  ATK %.0f  ARM %.0f  SPD %.1f" % [
			u.unit_key, u.hp, u.max_hp, u.attack_power, u.armor_melee, u.move_speed
		]
		if u.is_villager():
			_add_btn("Nhà (H)", func(): GameState.build_mode = "house")
			_add_btn("Barracks (B)", func(): GameState.build_mode = "barracks")
			_add_btn("Granary (G)", func(): GameState.build_mode = "granary")
			_add_btn("Kho chứa (S)", func(): GameState.build_mode = "storage_pit")
	elif node is BuildingEntity:
		var b: BuildingEntity = node
		sel_label.text = "%s  HP %.0f/%.0f%s" % [
			b.data.get("name_vi", b.building_key), b.hp, b.max_hp,
			"" if b.complete else " (đang xây)"
		]
		if b.complete:
			if b.building_key == "town_center":
				var vc := GameState.villager_train_cost()
				_add_btn("Luyện Dân (Q) %df" % int(vc.get("food", 50)), func(): b.enqueue_train("villager"))
			elif b.building_key == "barracks":
				var cc := GameState.unit_cost("clubman")
				_add_btn("Lính gậy (Q) %df" % int(cc.get("food", 50)), func(): b.enqueue_train("clubman"))


func _add_btn(text: String, cb: Callable) -> void:
	var btn := Button.new()
	btn.text = text
	btn.pressed.connect(cb)
	btn_row.add_child(btn)


func _on_message(text: String) -> void:
	msg_label.text = text
	_msg_timer = 3.0
