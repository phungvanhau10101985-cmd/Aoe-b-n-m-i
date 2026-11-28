extends Node2D
## Prototype match: one map, Văn Lang, gather/build/train/combat.

const UnitScene := preload("res://scenes/units/unit.tscn")
const BuildingScene := preload("res://scenes/buildings/building.tscn")
const ResourceScene := preload("res://scenes/resource_node.tscn")

@onready var world: Node2D = $World
@onready var ground: Node2D = $World/Ground
@onready var entities: Node2D = $World/Entities
@onready var camera: Camera2D = $Camera2D
@onready var ghost: Polygon2D = $World/BuildGhost
@onready var box: ColorRect = $UI/SelectBox
@onready var desktop_hud: CanvasLayer = $HUD
@onready var mobile_hud: CanvasLayer = $MobileHUD

var _drag_start: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _occupied: Dictionary = {} ## "x,y" -> true

# Touch / mobile
var _touches: Dictionary = {} ## index -> {start, last, moved}
var _pan_touch: int = -1
var _primary_touch: int = -1


func _ready() -> void:
	GameState.world = self
	GameState.reset_from_economy()
	_draw_ground()
	_spawn_starting()
	_spawn_resources()
	_spawn_enemies()
	ghost.visible = false
	box.visible = false
	_setup_layout_mode()
	var civ = DataRepo.economy.get("civ", {})
	GameState.toast("Phe: %s — bắt đầu Đồ Đá" % str(civ.get("faction_vi", "Văn Lang")))
	var args := OS.get_cmdline_user_args()
	if "--demo" in args:
		call_deferred("_run_demo_sequence")
	if "--capture" in args:
		call_deferred("_auto_capture")


func _setup_layout_mode() -> void:
	GameState.mobile_layout = GameState.use_mobile_layout()
	if desktop_hud and desktop_hud.has_method("_sync_visibility"):
		desktop_hud._sync_visibility()
	elif desktop_hud:
		desktop_hud.visible = not GameState.mobile_layout
	if mobile_hud:
		if mobile_hud.has_method("activate"):
			mobile_hud.activate(GameState.mobile_layout)
		else:
			mobile_hud.visible = GameState.mobile_layout
		if mobile_hud.has_signal("camera_jump"):
			mobile_hud.camera_jump.connect(func(p: Vector2): camera.position = p)
		if mobile_hud.has_signal("select_all_villagers"):
			mobile_hud.select_all_villagers.connect(_select_all_villagers)
		if mobile_hud.has_signal("train_pressed"):
			mobile_hud.train_pressed.connect(_train_selected)
		if mobile_hud.has_signal("cancel_pressed"):
			mobile_hud.cancel_pressed.connect(func():
				GameState.build_mode = ""
				ghost.visible = false
			)
		if mobile_hud.has_signal("attack_pressed"):
			mobile_hud.attack_pressed.connect(_mobile_attack_nearest)
		if mobile_hud.has_signal("stop_pressed"):
			mobile_hud.stop_pressed.connect(_mobile_stop_selected)
	if GameState.mobile_layout:
		camera.zoom = Vector2(0.95, 0.95)
		camera.offset = Vector2(GameState.left_panel_width * 0.35, 0)
		GameState.toast("Chế độ cảm ứng landscape")


func _mobile_stop_selected() -> void:
	for n in GameState.selected:
		if n is GameUnit:
			(n as GameUnit).order = GameUnit.Order.IDLE
			(n as GameUnit).velocity = Vector2.ZERO
	GameState.toast("Dừng")


func _mobile_attack_nearest() -> void:
	var enemy: GameUnit = null
	var best := INF
	var origin := camera.global_position
	for n in get_tree().get_nodes_in_group("enemy_units"):
		if n is GameUnit:
			var d: float = origin.distance_squared_to(n.global_position)
			if d < best:
				best = d
				enemy = n
	if enemy == null:
		GameState.toast("Không có địch")
		return
	for n in GameState.selected:
		if n is GameUnit and not (n as GameUnit).is_villager():
			(n as GameUnit).command_attack(enemy)
	GameState.toast("Tấn công!")


func _auto_capture() -> void:
	await get_tree().create_timer(1.2).timeout
	var img: Image = get_viewport().get_texture().get_image()
	if img:
		var path := "res://media/prototype_capture.png"
		# res:// may be read-only in export; write beside project via absolute
		var abs_path := ProjectSettings.globalize_path("res://").path_join("media/prototype_capture.png")
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://").path_join("media"))
		img.save_png(abs_path)
		print("[capture] wrote ", abs_path)
	if "--quit" in OS.get_cmdline_user_args():
		get_tree().quit()


func _run_demo_sequence() -> void:
	## Speeds up a visible gather + build + train loop for recordings.
	await get_tree().create_timer(0.6).timeout
	var villagers: Array = get_tree().get_nodes_in_group("player_units")
	var trees: Array = []
	for n in get_tree().get_nodes_in_group("resource_nodes"):
		if n is ResourceNode and n.kind == ResourceNode.Kind.WOOD:
			trees.append(n)
	if villagers.size() >= 1 and trees.size() >= 1:
		(villagers[0] as GameUnit).command_gather(trees[0] as ResourceNode)
	if villagers.size() >= 2 and trees.size() >= 2:
		(villagers[1] as GameUnit).command_gather(trees[1] as ResourceNode)
	# Place a house near TC with remaining villager
	if villagers.size() >= 3:
		var grid := Vector2i(15, 12)
		if _can_place(grid, Vector2i(2, 2)) and GameState.spend(GameState.building_cost("house")):
			var b := spawn_building("house", GameState.player_team, grid, false)
			(villagers[2] as GameUnit).command_build(b)
	await get_tree().create_timer(1.0).timeout
	# Barracks further out
	var v0: GameUnit = null
	for n in villagers:
		if n is GameUnit and is_instance_valid(n):
			v0 = n
			break
	var bgrid := Vector2i(14, 15)
	if v0 and _can_place(bgrid, Vector2i(3, 3)) and GameState.spend(GameState.building_cost("barracks")):
		var br := spawn_building("barracks", GameState.player_team, bgrid, false)
		v0.command_build(br)
	# After a bit, finish buildings instantly for demo clarity if still incomplete
	await get_tree().create_timer(8.0).timeout
	for n in get_tree().get_nodes_in_group("player_buildings"):
		if n is BuildingEntity and not n.is_complete():
			n.build_progress = n.build_time
			n.apply_build_progress(0.0)
	# Train a clubman
	for n in get_tree().get_nodes_in_group("player_buildings"):
		if n is BuildingEntity and n.building_key == "barracks" and n.is_complete():
			n.enqueue_train("clubman")
			break
	# Send military at enemies
	await get_tree().create_timer(2.0).timeout
	var enemy: GameUnit = null
	for n in get_tree().get_nodes_in_group("enemy_units"):
		if n is GameUnit:
			enemy = n
			break
	if enemy:
		for n in get_tree().get_nodes_in_group("player_units"):
			if n is GameUnit and not n.is_villager():
				n.command_attack(enemy)
	if "--quit" in OS.get_cmdline_user_args():
		await get_tree().create_timer(4.0).timeout
		get_tree().quit()


func spawn_unit(key: String, team: int, pos: Vector2) -> GameUnit:
	var u: GameUnit = UnitScene.instantiate()
	entities.add_child(u)
	u.global_position = pos
	u.setup(key, team)
	return u


func spawn_building(key: String, team: int, grid: Vector2i, complete: bool) -> BuildingEntity:
	var b: BuildingEntity = BuildingScene.instantiate()
	entities.add_child(b)
	b.grid_pos = grid
	b.global_position = Iso.footprint_center(grid.x, grid.y, int(DataRepo.building(key).get("footprint", {}).get("w", 2)), int(DataRepo.building(key).get("footprint", {}).get("h", 2)))
	b.setup(key, team, complete)
	_mark_footprint(grid, b.footprint, true)
	if complete and team == GameState.player_team:
		var pop_add := int(DataRepo.building(key).get("pop_provided", 0))
		# Starting TC already counted in reset pop_cap=4; avoid double on setup path
		if key != "town_center" or not complete:
			pass
	return b


func _spawn_starting() -> void:
	# Town Center at center-ish
	var tc_grid := Vector2i(12, 12)
	var tc := spawn_building("town_center", GameState.player_team, tc_grid, true)
	# pop_cap already 4 from TC
	var base := tc.global_position
	var n_villagers := int(DataRepo.economy.get("starting_villagers", 3))
	for i in n_villagers:
		if GameState.try_add_pop(1):
			spawn_unit("villager", GameState.player_team, base + Vector2(50 + i * 28, 40 + (i % 2) * 16))


func _spawn_resources() -> void:
	# Dense forest borders via clumps + scattered gatherable trees (mockup vibe)
	for p in [
		Vector2i(1, 2), Vector2i(3, 1), Vector2i(5, 2), Vector2i(8, 1), Vector2i(11, 0),
		Vector2i(15, 1), Vector2i(18, 2), Vector2i(21, 1), Vector2i(24, 2), Vector2i(26, 3),
		Vector2i(1, 6), Vector2i(0, 10), Vector2i(1, 14), Vector2i(0, 18), Vector2i(2, 22),
		Vector2i(26, 7), Vector2i(27, 11), Vector2i(26, 15), Vector2i(27, 19), Vector2i(25, 23),
		Vector2i(4, 26), Vector2i(8, 27), Vector2i(12, 26), Vector2i(16, 27), Vector2i(20, 26), Vector2i(24, 25),
	]:
		_add_deco_clump(p)
	# Gatherable wood nodes (irregular interior/edge)
	var wood_spots: Array[Vector2i] = [
		Vector2i(6, 8), Vector2i(7, 9), Vector2i(8, 7), Vector2i(5, 10), Vector2i(4, 12),
		Vector2i(18, 6), Vector2i(19, 8), Vector2i(20, 7), Vector2i(17, 9), Vector2i(3, 15),
		Vector2i(4, 16), Vector2i(22, 17), Vector2i(23, 16), Vector2i(2, 8), Vector2i(25, 10),
		Vector2i(9, 3), Vector2i(14, 2), Vector2i(21, 4), Vector2i(6, 24), Vector2i(11, 25),
	]
	for p in wood_spots:
		if absi(p.x - 12) <= 3 and absi(p.y - 12) <= 3:
			continue
		_add_resource(ResourceNode.Kind.WOOD, p, 100)
	# Berries (food)
	for p in [Vector2i(10, 6), Vector2i(11, 5), Vector2i(9, 5), Vector2i(15, 16), Vector2i(16, 15)]:
		_add_resource(ResourceNode.Kind.FOOD, p, 80)
	# Stone
	for p in [Vector2i(20, 14), Vector2i(21, 15), Vector2i(19, 16)]:
		_add_resource(ResourceNode.Kind.STONE, p, 120)
	# Gold
	for p in [Vector2i(7, 18), Vector2i(8, 19), Vector2i(6, 19)]:
		_add_resource(ResourceNode.Kind.GOLD, p, 100)


func _add_deco_clump(grid: Vector2i) -> void:
	var s := Sprite2D.new()
	s.texture = Art.tex(Art.TREE_CLUMP)
	s.centered = true
	s.position = Iso.grid_to_world(grid.x, grid.y)
	s.offset = Vector2(0, -24)
	s.z_index = int(s.position.y)
	entities.add_child(s)


func _add_resource(kind: ResourceNode.Kind, grid: Vector2i, amount: float) -> void:
	var r: ResourceNode = ResourceScene.instantiate()
	r.kind = kind
	r.amount = amount
	entities.add_child(r)
	r.global_position = Iso.grid_to_world(grid.x, grid.y)


func _spawn_enemies() -> void:
	# Hostile clubmen for combat demo
	var spots := [Vector2i(22, 10), Vector2i(23, 11), Vector2i(22, 12)]
	for g in spots:
		spawn_unit("clubman", GameState.enemy_team, Iso.grid_to_world(g.x, g.y))


func _draw_ground() -> void:
	var grass_a: Texture2D = Art.tex(Art.GRASS)
	var grass_b: Texture2D = Art.tex(Art.GRASS_B)
	var dirt: Texture2D = Art.tex(Art.DIRT)
	for y in range(0, 28):
		for x in range(0, 28):
			var s := Sprite2D.new()
			# Dirt plaza around TC
			if absi(x - 12) <= 2 and absi(y - 12) <= 2:
				s.texture = dirt
			else:
				s.texture = grass_a if ((x + y) % 2 == 0) else grass_b
			s.centered = true
			s.position = Iso.grid_to_world(x, y)
			s.z_index = -1000
			ground.add_child(s)


func _process(delta: float) -> void:
	_camera_move(delta)
	_update_ghost()


func _camera_move(delta: float) -> void:
	var dir := Vector2.ZERO
	if Input.is_action_pressed("camera_left") or Input.is_key_pressed(KEY_LEFT):
		dir.x -= 1
	if Input.is_action_pressed("camera_right") or Input.is_key_pressed(KEY_RIGHT):
		dir.x += 1
	# W/E mapped as up/down in project; also arrow keys
	if Input.is_action_pressed("camera_up") or Input.is_key_pressed(KEY_UP):
		dir.y -= 1
	if Input.is_action_pressed("camera_down") or Input.is_key_pressed(KEY_DOWN):
		dir.y += 1
	if dir != Vector2.ZERO:
		camera.position += dir.normalized() * 420.0 * delta


func _select_all_villagers() -> void:
	var vill := []
	for u in get_tree().get_nodes_in_group("player_units"):
		if u is GameUnit and u.is_villager():
			vill.append(u)
	GameState.set_selection(vill)


func _screen_to_world(screen_pos: Vector2) -> Vector2:
	return get_canvas_transform().affine_inverse() * screen_pos


func _in_play_view(screen_pos: Vector2) -> bool:
	if not GameState.mobile_layout:
		return true
	if mobile_hud and mobile_hud.has_method("play_area_has_point"):
		return mobile_hud.play_area_has_point(screen_pos)
	return screen_pos.x >= GameState.left_panel_width


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("cancel_action"):
		GameState.build_mode = ""
		ghost.visible = false
		return
	if event.is_action_pressed("select_all_villagers"):
		_select_all_villagers()
		return
	if event.is_action_pressed("build_house"):
		_try_set_build("house")
		return
	if event.is_action_pressed("build_barracks"):
		_try_set_build("barracks")
		return
	if event.is_action_pressed("build_granary"):
		_try_set_build("granary")
		return
	if event.is_action_pressed("build_storage"):
		_try_set_build("storage_pit")
		return
	if event.is_action_pressed("train_primary"):
		_train_selected()
		return

	# --- Touch (mobile / web) ---
	if event is InputEventScreenTouch:
		_handle_screen_touch(event as InputEventScreenTouch)
		return
	if event is InputEventScreenDrag:
		_handle_screen_drag(event as InputEventScreenDrag)
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		# On mobile layout, emulate touch from mouse for desktop testing
		if GameState.mobile_layout and mb.button_index == MOUSE_BUTTON_LEFT:
			var st := InputEventScreenTouch.new()
			st.index = 0
			st.pressed = mb.pressed
			st.position = mb.position
			_handle_screen_touch(st)
			return
		var world_pos := get_global_mouse_position()
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			camera.zoom = (camera.zoom * 1.1).clamp(Vector2(0.4, 0.4), Vector2(2.5, 2.5))
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			camera.zoom = (camera.zoom / 1.1).clamp(Vector2(0.4, 0.4), Vector2(2.5, 2.5))
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if GameState.build_mode != "":
					_place_building(world_pos)
				else:
					_drag_start = world_pos
					_dragging = true
					box.visible = true
					_update_box(world_pos)
			else:
				if _dragging:
					_dragging = false
					box.visible = false
					_finish_box_select(world_pos)
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			GameState.build_mode = ""
			ghost.visible = false
			_issue_command(world_pos)

	if event is InputEventMouseMotion and _dragging and not GameState.mobile_layout:
		_update_box(get_global_mouse_position())


func _handle_screen_touch(ev: InputEventScreenTouch) -> void:
	var screen := ev.position
	if not _in_play_view(screen):
		return
	var world_pos := _screen_to_world(screen)
	if ev.pressed:
		_touches[ev.index] = {"start": screen, "last": screen, "moved": false, "world": world_pos}
		# Second finger = command at that point while something is selected / build place
		if _touches.size() >= 2:
			if GameState.build_mode != "":
				_place_building(world_pos)
			elif not GameState.selected.is_empty():
				_issue_command(world_pos)
			return
		_primary_touch = ev.index
		_pan_touch = ev.index
	else:
		if not _touches.has(ev.index):
			return
		var info: Dictionary = _touches[ev.index]
		var moved: bool = bool(info.get("moved", false))
		_touches.erase(ev.index)
		if ev.index == _pan_touch:
			_pan_touch = -1
		if moved:
			return
		# Tap
		if GameState.build_mode != "":
			_place_building(world_pos)
			return
		_mobile_tap(world_pos)


func _handle_screen_drag(ev: InputEventScreenDrag) -> void:
	if not _touches.has(ev.index):
		return
	if not _in_play_view(ev.position):
		return
	var info: Dictionary = _touches[ev.index]
	info["last"] = ev.position
	if ev.position.distance_to(info["start"]) > 12.0:
		info["moved"] = true
	_touches[ev.index] = info
	# One-finger pan
	if _touches.size() == 1 and ev.index == _pan_touch and GameState.build_mode == "":
		camera.position -= ev.relative / camera.zoom.x


func _mobile_tap(world_pos: Vector2) -> void:
	## Tap select; tap-again on map/target issues command.
	var own_u := _pick_unit_at(world_pos, false)
	var own_b := _pick_building_at(world_pos)
	if own_u and own_u.team == GameState.player_team:
		GameState.set_selection([own_u])
		return
	if own_b and own_b.team == GameState.player_team:
		# Own incomplete building while villagers selected -> continue build
		if not GameState.selected.is_empty() and not own_b.is_complete():
			var only_villagers := true
			for n in GameState.selected:
				if not (n is GameUnit and n.is_villager()):
					only_villagers = false
					break
			if only_villagers:
				_issue_command(world_pos)
				return
		GameState.set_selection([own_b])
		return
	if not GameState.selected.is_empty():
		_issue_command(world_pos)
	else:
		GameState.clear_selection()


func _try_set_build(key: String) -> void:
	var has_v := false
	for n in GameState.selected:
		if n is GameUnit and n.is_villager():
			has_v = true
			break
	if not has_v:
		GameState.toast("Chọn dân để xây")
		return
	GameState.build_mode = key
	if GameState.mobile_layout:
		GameState.toast("Đặt %s — chạm bản đồ" % key)
	else:
		GameState.toast("Đặt %s (LMB)" % key)


func _train_selected() -> void:
	for n in GameState.selected:
		if n is BuildingEntity and n.complete:
			if n.building_key == "town_center":
				n.enqueue_train("villager")
				return
			if n.building_key == "barracks":
				n.enqueue_train("clubman")
				return
	GameState.toast("Chọn TC hoặc Barracks để luyện (Q)")


func _update_ghost() -> void:
	if GameState.build_mode == "":
		ghost.visible = false
		return
	ghost.visible = true
	var pointer := get_viewport().get_mouse_position()
	if GameState.mobile_layout and not _in_play_view(pointer):
		ghost.visible = false
		return
	var grid := Iso.world_to_grid(_screen_to_world(pointer) if GameState.mobile_layout else get_global_mouse_position())
	var bdata := DataRepo.building(GameState.build_mode)
	var fp := Vector2i(int(bdata.get("footprint", {}).get("w", 2)), int(bdata.get("footprint", {}).get("h", 2)))
	ghost.position = Iso.footprint_center(grid.x, grid.y, fp.x, fp.y)
	var ok := _can_place(grid, fp) and GameState.can_afford(GameState.building_cost(GameState.build_mode))
	ghost.color = Color(0.2, 0.9, 0.3, 0.35) if ok else Color(0.9, 0.2, 0.2, 0.35)
	var hw := 18.0 + fp.x * 8.0
	var hh := 12.0 + fp.y * 5.0
	ghost.polygon = PackedVector2Array([
		Vector2(0, -hh - 8), Vector2(hw, -4), Vector2(hw * 0.6, hh), Vector2(-hw * 0.6, hh), Vector2(-hw, -4)
	])


func _place_building(world_pos: Vector2) -> void:
	var key := GameState.build_mode
	var cost := GameState.building_cost(key)
	var bdata := DataRepo.building(key)
	var fp := Vector2i(int(bdata.get("footprint", {}).get("w", 2)), int(bdata.get("footprint", {}).get("h", 2)))
	var grid := Iso.world_to_grid(world_pos)
	if not _can_place(grid, fp):
		GameState.toast("Không đặt được ở đây")
		return
	if not GameState.spend(cost):
		GameState.toast("Thiếu tài nguyên")
		return
	var b := spawn_building(key, GameState.player_team, grid, false)
	# Assign selected villagers to build
	for n in GameState.selected:
		if n is GameUnit and n.is_villager():
			n.command_build(b)
	GameState.build_mode = ""
	ghost.visible = false


func _can_place(grid: Vector2i, fp: Vector2i) -> bool:
	for y in range(fp.y):
		for x in range(fp.x):
			var k := "%d,%d" % [grid.x + x, grid.y + y]
			if _occupied.has(k):
				return false
			if grid.x + x < 0 or grid.y + y < 0 or grid.x + x > 27 or grid.y + y > 27:
				return false
	return true


func _mark_footprint(grid: Vector2i, fp: Vector2i, occupied: bool) -> void:
	for y in range(fp.y):
		for x in range(fp.x):
			var k := "%d,%d" % [grid.x + x, grid.y + y]
			if occupied:
				_occupied[k] = true
			else:
				_occupied.erase(k)


func _issue_command(world_pos: Vector2) -> void:
	if GameState.selected.is_empty():
		return
	var target_unit := _pick_unit_at(world_pos, true)
	var target_res := _pick_resource_at(world_pos)
	var target_b := _pick_building_at(world_pos)

	for n in GameState.selected:
		if n is GameUnit:
			var u: GameUnit = n
			if target_unit and target_unit.team != u.team:
				u.command_attack(target_unit)
			elif target_b and target_b.team != u.team:
				u.command_attack(target_b)
			elif u.is_villager() and target_b and target_b.team == u.team and not target_b.is_complete():
				u.command_build(target_b)
			elif u.is_villager() and target_res:
				u.command_gather(target_res)
			else:
				u.command_move(world_pos)


func _pick_unit_at(pos: Vector2, any_team: bool = false) -> GameUnit:
	var best: GameUnit = null
	var best_d := 28.0
	for n in get_tree().get_nodes_in_group("units"):
		if n is GameUnit:
			var unit := n as GameUnit
			if not any_team and unit.team != GameState.player_team:
				continue
			var d: float = unit.global_position.distance_to(pos)
			if d < best_d:
				best_d = d
				best = unit
	return best


func _pick_building_at(pos: Vector2) -> BuildingEntity:
	var best: BuildingEntity = null
	var best_d := 40.0
	for n in get_tree().get_nodes_in_group("buildings"):
		if n is BuildingEntity:
			var bld := n as BuildingEntity
			var d: float = bld.global_position.distance_to(pos)
			if d < best_d:
				best_d = d
				best = bld
	return best


func _pick_resource_at(pos: Vector2) -> ResourceNode:
	var best: ResourceNode = null
	var best_d := 28.0
	for n in get_tree().get_nodes_in_group("resource_nodes"):
		if n is ResourceNode:
			var res := n as ResourceNode
			var d: float = res.global_position.distance_to(pos)
			if d < best_d:
				best_d = d
				best = res
	return best


func _update_box(end: Vector2) -> void:
	var t := get_viewport().get_canvas_transform()
	var s1: Vector2 = t * _drag_start
	var s2: Vector2 = t * end
	box.position = Vector2(mini(s1.x, s2.x), mini(s1.y, s2.y))
	box.size = Vector2(absf(s1.x - s2.x), absf(s1.y - s2.y))


func _finish_box_select(end: Vector2) -> void:
	var size := _drag_start.distance_to(end)
	if size < 8.0:
		# Click select
		var u: GameUnit = _pick_unit_at(end)
		if u and u.team == GameState.player_team:
			GameState.set_selection([u])
			return
		var b: BuildingEntity = _pick_building_at(end)
		if b and b.team == GameState.player_team:
			GameState.set_selection([b])
			return
		GameState.clear_selection()
		return
	var rect := Rect2(
		Vector2(mini(_drag_start.x, end.x), mini(_drag_start.y, end.y)),
		Vector2(absf(_drag_start.x - end.x), absf(_drag_start.y - end.y))
	)
	var picked: Array = []
	for n in get_tree().get_nodes_in_group("player_units"):
		if n is GameUnit and rect.has_point(n.global_position):
			picked.append(n)
	if picked.is_empty():
		for n in get_tree().get_nodes_in_group("player_buildings"):
			if n is BuildingEntity and rect.has_point(n.global_position):
				picked.append(n)
				break
	GameState.set_selection(picked)
