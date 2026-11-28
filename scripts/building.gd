class_name BuildingEntity
extends Area2D
## Constructible / trainable building.

var building_key: String = "house"
var team: int = 0
var data: Dictionary = {}

var hp: float = 100.0
var max_hp: float = 100.0
var armor_melee: float = 0.0
var build_time: float = 20.0
var build_progress: float = 0.0
var complete: bool = false
var footprint: Vector2i = Vector2i(2, 2)

var train_queue: Array = [] ## Array of {key, remaining}
var selected: bool = false
var grid_pos: Vector2i = Vector2i.ZERO

@onready var _body: Polygon2D = $Body
@onready var _ring: Polygon2D = $SelectRing
@onready var _label: Label = $Label
@onready var _progress: ProgressBar = $Progress


func setup(key: String, p_team: int, start_complete: bool = false) -> void:
	building_key = key
	team = p_team
	data = DataRepo.building(key)
	max_hp = float(data.get("hp", 100))
	armor_melee = float(data.get("armor_melee", 0))
	build_time = float(data.get("build_time", 20))
	var fp: Dictionary = data.get("footprint", {"w": 2, "h": 2})
	footprint = Vector2i(int(fp.get("w", 2)), int(fp.get("h", 2)))
	if start_complete:
		complete = true
		build_progress = build_time
		hp = max_hp
	else:
		complete = false
		build_progress = 0.0
		hp = max_hp * 0.1
	_style()
	_refresh_label()
	add_to_group("buildings")
	if team == GameState.player_team:
		add_to_group("player_buildings")


func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	_ring.visible = false
	if _progress:
		_progress.visible = not complete
	if data.is_empty() and building_key != "":
		setup(building_key, team, complete)


func is_complete() -> bool:
	return complete


func set_selected(v: bool) -> void:
	selected = v
	_ring.visible = v


func accepts_dropoff(res: String) -> bool:
	var drops: Array = data.get("drop_off", [])
	if building_key == "town_center":
		return true
	if building_key == "granary":
		# forage/farm food
		return res == "food"
	if building_key == "storage_pit":
		return res in ["wood", "gold", "stone", "food"]
	for d in drops:
		if str(d) == res or (res == "food" and str(d).begins_with("food")):
			return true
	return false


func apply_build_progress(delta: float) -> void:
	if complete:
		return
	build_progress += delta
	var t := clampf(build_progress / maxf(build_time, 0.1), 0.0, 1.0)
	hp = max_hp * maxf(0.1, t)
	if _progress:
		_progress.value = t * 100.0
		_progress.visible = true
	if build_progress >= build_time:
		_finish_construction()


func _finish_construction() -> void:
	complete = true
	hp = max_hp
	if _progress:
		_progress.visible = false
	var pop_add := int(data.get("pop_provided", 0))
	if pop_add > 0 and team == GameState.player_team:
		GameState.add_pop_cap(pop_add)
	_style()
	_refresh_label()
	GameState.toast("Xong: %s" % str(data.get("name_vi", building_key)))


func enqueue_train(unit_key: String) -> bool:
	if not complete:
		return false
	var trains: Array = data.get("trains", [])
	if unit_key not in trains:
		# Stone-age barracks only clubman in prototype unless listed
		if building_key == "barracks" and unit_key == "clubman":
			pass
		elif building_key == "town_center" and unit_key == "villager":
			pass
		else:
			GameState.toast("Không luyện được %s tại đây" % unit_key)
			return false
	if not GameState.try_add_pop(1):
		return false
	var cost := GameState.unit_cost(unit_key)
	if not GameState.spend(cost):
		GameState.free_pop(1)
		GameState.toast("Thiếu tài nguyên")
		return false
	var ut := DataRepo.unit(unit_key)
	var ttime := float(ut.get("train_time", 20))
	train_queue.append({"key": unit_key, "remaining": ttime, "cost": cost})
	_refresh_label()
	return true


func _process(delta: float) -> void:
	if not complete or train_queue.is_empty():
		return
	var job: Dictionary = train_queue[0]
	job["remaining"] = float(job["remaining"]) - delta
	train_queue[0] = job
	if _progress:
		var total := float(DataRepo.unit(job["key"]).get("train_time", 20))
		_progress.visible = true
		_progress.value = (1.0 - float(job["remaining"]) / maxf(total, 0.1)) * 100.0
	if float(job["remaining"]) <= 0.0:
		train_queue.pop_front()
		_spawn_unit(str(job["key"]))
		if train_queue.is_empty() and _progress:
			_progress.visible = false
		_refresh_label()


func _spawn_unit(unit_key: String) -> void:
	if GameState.world and GameState.world.has_method("spawn_unit"):
		var offset := Vector2(40, 30)
		GameState.world.spawn_unit(unit_key, team, global_position + offset)
		GameState.toast("Luyện xong: %s" % unit_key)


func take_damage(amount: float, _from: Node = null) -> void:
	hp -= amount
	if hp <= 0:
		_destroy()


func get_armor_melee() -> float:
	return armor_melee


func _destroy() -> void:
	if complete and team == GameState.player_team:
		var pop_add := int(data.get("pop_provided", 0))
		if pop_add > 0:
			GameState.add_pop_cap(-pop_add)
	# Refund queued trains
	for job in train_queue:
		GameState.refund(job.get("cost", {}))
		GameState.free_pop(1)
	if selected:
		var sel := GameState.selected.duplicate()
		sel.erase(self)
		GameState.set_selection(sel)
	queue_free()


func _style() -> void:
	var color := Color(0.45, 0.4, 0.35)
	match building_key:
		"town_center":
			color = Color(0.55, 0.35, 0.2)
		"house":
			color = Color(0.7, 0.55, 0.35)
		"barracks":
			color = Color(0.4, 0.3, 0.28)
		"granary":
			color = Color(0.65, 0.55, 0.25)
		"storage_pit":
			color = Color(0.5, 0.5, 0.55)
	if not complete:
		color = color.darkened(0.35)
	if team != GameState.player_team:
		color = Color(0.55, 0.15, 0.15)
	var hw := 18.0 + footprint.x * 8.0
	var hh := 12.0 + footprint.y * 5.0
	_body.polygon = PackedVector2Array([
		Vector2(0, -hh - 8),
		Vector2(hw, -4),
		Vector2(hw * 0.6, hh),
		Vector2(-hw * 0.6, hh),
		Vector2(-hw, -4),
	])
	_body.color = color
	_ring.polygon = Iso.diamond_points(hw + 4, hh + 4)
	_ring.color = Color(0.3, 0.9, 1.0, 0.4)


func _refresh_label() -> void:
	if _label == null:
		return
	var name_vi := str(data.get("name_vi", building_key))
	if not complete:
		_label.text = "%s (đang xây)" % name_vi
	elif not train_queue.is_empty():
		_label.text = "%s [%d]" % [name_vi, train_queue.size()]
	else:
		_label.text = name_vi
