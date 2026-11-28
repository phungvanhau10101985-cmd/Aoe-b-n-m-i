class_name GameUnit
extends CharacterBody2D
## Villager / military unit driven by data tables.

enum Order { IDLE, MOVE, GATHER, RETURN, BUILD, ATTACK }

var unit_key: String = "villager"
var team: int = 0
var data: Dictionary = {}

var hp: float = 25.0
var max_hp: float = 25.0
var attack_power: float = 3.0
var armor_melee: float = 0.0
var armor_pierce: float = 0.0
var attack_range: float = 1.0
var reload_time: float = 1.5
var move_speed: float = 1.1 ## AoE tiles/sec; scaled to pixels

var order: Order = Order.IDLE
var move_target: Vector2 = Vector2.ZERO
var gather_target: ResourceNode = null
var build_target: BuildingEntity = null
var attack_target: Node2D = null

var carry_type: String = ""
var carry_amount: float = 0.0
var attack_cd: float = 0.0
var selected: bool = false
var _anim: float = 0.0
var _face_row: int = 0
var _face_flip: bool = false

const PX_PER_TILE := 48.0

@onready var _body: Polygon2D = $Body
@onready var _sprite: Sprite2D = $Sprite
@onready var _ring: Polygon2D = $SelectRing
@onready var _hp_bar: ColorRect = $HpBar
@onready var _carry_label: Label = $CarryLabel


func setup(key: String, p_team: int) -> void:
	unit_key = key
	team = p_team
	data = DataRepo.unit(key)
	max_hp = float(data.get("hp", 25))
	hp = max_hp
	attack_power = float(data.get("attack", 0))
	armor_melee = float(data.get("armor_melee", 0))
	armor_pierce = float(data.get("armor_pierce", 0))
	attack_range = float(data.get("range", 0))
	if attack_range <= 0.0:
		attack_range = 0.6
	reload_time = float(data.get("reload_time", 1.5))
	move_speed = float(data.get("speed", 1.0))
	_style()
	add_to_group("units")
	if team == GameState.player_team:
		add_to_group("player_units")
	else:
		add_to_group("enemy_units")


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_ring.visible = false
	if data.is_empty() and unit_key != "":
		setup(unit_key, team)


func set_selected(v: bool) -> void:
	selected = v
	_ring.visible = v


func is_villager() -> bool:
	return unit_key == "villager"


func command_move(pos: Vector2) -> void:
	order = Order.MOVE
	move_target = pos
	gather_target = null
	build_target = null
	attack_target = null


func command_gather(node: ResourceNode) -> void:
	if not is_villager():
		return
	order = Order.GATHER
	gather_target = node
	build_target = null
	attack_target = null
	# Switching carry type drops classic-style
	if carry_type != "" and carry_type != node.resource_name() and carry_amount > 0:
		carry_amount = 0
		carry_type = ""


func command_build(b: BuildingEntity) -> void:
	if not is_villager():
		return
	order = Order.BUILD
	build_target = b
	gather_target = null
	attack_target = null


func command_attack(target: Node2D) -> void:
	order = Order.ATTACK
	attack_target = target
	gather_target = null
	build_target = null


func _physics_process(delta: float) -> void:
	attack_cd = maxf(0.0, attack_cd - delta)
	match order:
		Order.MOVE:
			_do_move(delta, move_target, 6.0)
			if global_position.distance_to(move_target) < 8.0:
				order = Order.IDLE
				velocity = Vector2.ZERO
		Order.GATHER:
			_tick_gather(delta)
		Order.RETURN:
			_tick_return(delta)
		Order.BUILD:
			_tick_build(delta)
		Order.ATTACK:
			_tick_attack(delta)
		Order.IDLE:
			velocity = Vector2.ZERO
	move_and_slide()
	_update_visuals(delta)
	z_index = int(global_position.y)


func _speed_px() -> float:
	return move_speed * PX_PER_TILE


func _do_move(delta: float, target: Vector2, arrive: float) -> bool:
	var dist := global_position.distance_to(target)
	if dist <= arrive:
		velocity = Vector2.ZERO
		return true
	var dir := (target - global_position).normalized()
	velocity = dir * _speed_px()
	return false


func _tick_gather(delta: float) -> void:
	if gather_target == null or not is_instance_valid(gather_target):
		order = Order.IDLE
		return
	var cap := float(DataRepo.carry_cap(gather_target.resource_name()))
	if carry_amount >= cap - 0.01:
		_start_return()
		return
	if _do_move(delta, gather_target.global_position, 18.0):
		var rate := DataRepo.gather_rate(gather_target.gather_task())
		var got: float = gather_target.take(rate * delta)
		if got > 0:
			carry_type = gather_target.resource_name()
			carry_amount += got
		if gather_target == null or not is_instance_valid(gather_target) or gather_target.amount <= 0:
			if carry_amount > 0:
				_start_return()
			else:
				order = Order.IDLE


func _start_return() -> void:
	order = Order.RETURN
	velocity = Vector2.ZERO


func _tick_return(delta: float) -> void:
	var drop: BuildingEntity = _find_dropoff(carry_type)
	if drop == null:
		order = Order.IDLE
		return
	if _do_move(delta, drop.global_position, 28.0):
		GameState.add_resource(carry_type, int(floor(carry_amount)))
		carry_amount = 0
		carry_type = ""
		if gather_target != null and is_instance_valid(gather_target):
			order = Order.GATHER
		elif build_target != null and is_instance_valid(build_target):
			order = Order.BUILD
		else:
			order = Order.IDLE


func _find_dropoff(res: String) -> BuildingEntity:
	var best: BuildingEntity = null
	var best_d := INF
	for n in get_tree().get_nodes_in_group("buildings"):
		if n is BuildingEntity and n.team == team and n.is_complete():
			if n.accepts_dropoff(res):
				var bld := n as BuildingEntity
				var d: float = global_position.distance_squared_to(bld.global_position)
				if d < best_d:
					best_d = d
					best = bld
	return best


func _tick_build(delta: float) -> void:
	if build_target == null or not is_instance_valid(build_target):
		order = Order.IDLE
		return
	if build_target.is_complete():
		order = Order.IDLE
		return
	if _do_move(delta, build_target.global_position, 30.0):
		build_target.apply_build_progress(delta)


func _tick_attack(delta: float) -> void:
	if attack_target == null or not is_instance_valid(attack_target):
		order = Order.IDLE
		return
	var reach := attack_range * PX_PER_TILE
	if attack_target is BuildingEntity:
		reach += 24.0
	if _do_move(delta, attack_target.global_position, reach):
		if attack_cd <= 0.0 and attack_power > 0:
			_strike(attack_target)
			attack_cd = reload_time


func _strike(target: Node2D) -> void:
	var armor := 0.0
	var is_building := target is BuildingEntity
	if target.has_method("get_armor_melee"):
		armor = target.get_armor_melee()
	elif "armor_melee" in target:
		armor = float(target.armor_melee)
	var dmg := maxf(1.0, attack_power - armor)
	if is_building:
		dmg *= 0.2 ## AoE1 building damage multiplier
	if target.has_method("take_damage"):
		target.take_damage(dmg, self)


func take_damage(amount: float, _from: Node = null) -> void:
	hp -= amount
	if hp <= 0:
		_die()


func get_armor_melee() -> float:
	return armor_melee


func _die() -> void:
	if team == GameState.player_team:
		GameState.free_pop(1)
	if selected:
		var sel := GameState.selected.duplicate()
		sel.erase(self)
		GameState.set_selection(sel)
	queue_free()


func _style() -> void:
	if _body:
		_body.visible = false
	var shadow := get_node_or_null("Shadow")
	if shadow:
		shadow.visible = false
	if team != GameState.player_team:
		_sprite.modulate = Color(0.72, 0.8, 1.05)
	else:
		_sprite.modulate = Color.WHITE
	_ring.polygon = Iso.diamond_points(16, 9)
	_ring.color = Color(1, 0.95, 0.35, 0.4)
	_paint_sheet(0.0)


func _face_from(dir: Vector2) -> void:
	if dir.length() < 0.01:
		return
	# 0 east, then clockwise on screen: SE, S, SW, W, NW, N, NE.
	var sector := posmod(int(round(dir.angle() / (PI / 4.0))), 8)
	match sector:
		0:
			_face_row = 2
			_face_flip = false
		1:
			_face_row = 1
			_face_flip = false
		2:
			_face_row = 0
			_face_flip = false
		3:
			_face_row = 1
			_face_flip = true
		4:
			_face_row = 2
			_face_flip = true
		5:
			_face_row = 3
			_face_flip = true
		6:
			_face_row = 4
			_face_flip = false
		_:
			_face_row = 3
			_face_flip = false


func _paint_sheet(delta: float) -> void:
	if _sprite == null:
		return
	_anim += delta
	var moving := velocity.length() > 8.0
	if moving:
		_face_from(velocity)
	var action := "idle"
	if order == Order.ATTACK and not moving:
		action = "attack"
	elif moving:
		action = "walk"
	var sh := Art.unit_sheet(unit_key, action)
	var frame := int(_anim * sh.fps)
	sh.apply(_sprite, frame, _face_row, _face_flip)


func _update_visuals(delta: float) -> void:
	_paint_sheet(delta)
	if _hp_bar:
		_hp_bar.size.x = 24.0 * clampf(hp / max_hp, 0.0, 1.0)
		_hp_bar.color = Color(0.2, 0.8, 0.2) if hp > max_hp * 0.4 else Color(0.85, 0.2, 0.15)
	if _carry_label:
		if carry_amount > 0.5:
			_carry_label.text = "%s %d" % [carry_type.substr(0, 1).to_upper(), int(carry_amount)]
			_carry_label.visible = true
		else:
			_carry_label.visible = false
