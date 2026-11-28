extends Node
## Player resources, population, selection, and build mode.

signal resources_changed
signal selection_changed
signal pop_changed
signal message(text: String)

var food: int = 0
var wood: int = 0
var gold: int = 0
var stone: int = 0

var pop_used: int = 0
var pop_cap: int = 4

var selected: Array = [] ## Units / Buildings
var build_mode: String = "" ## building key or ""

var player_team: int = 0
var enemy_team: int = 1

var world: Node2D ## set by Main
var mobile_layout: bool = false
var left_panel_width: float = 168.0 ## screen px reserved for mobile command column


func use_mobile_layout() -> bool:
	if "--mobile" in OS.get_cmdline_user_args() or "--force-mobile" in OS.get_cmdline_user_args():
		return true
	if OS.has_feature("mobile"):
		return true
	# HTML5: prefer landscape mobile chrome (phone playtest). Desktop browsers
	# with a tall window keep the mouse HUD; short landscape → mobile chrome.
	if OS.has_feature("web"):
		if DisplayServer.is_touchscreen_available():
			return true
		var wsz := DisplayServer.window_get_size()
		if wsz.y > 0 and float(wsz.x) / float(wsz.y) >= 1.25 and wsz.y <= 700:
			return true
		# JS user-agent fallback for phones that report as desktop width
		if OS.has_feature("web_android") or OS.has_feature("web_ios"):
			return true
	# Landscape phone / small tablet heuristic (native)
	var sz := DisplayServer.window_get_size()
	if sz.y > 0 and float(sz.x) / float(sz.y) >= 1.3 and sz.y <= 520:
		return true
	return false


func reset_from_economy() -> void:
	var start: Dictionary = DataRepo.economy.get("starting_resources", {})
	food = int(start.get("food", 200))
	wood = int(start.get("wood", 200))
	gold = int(start.get("gold", 0))
	stone = int(start.get("stone", 150))
	pop_used = 0
	pop_cap = 4
	selected.clear()
	build_mode = ""
	resources_changed.emit()
	pop_changed.emit()
	selection_changed.emit()


func can_afford(cost: Dictionary) -> bool:
	return food >= int(cost.get("food", 0)) \
		and wood >= int(cost.get("wood", 0)) \
		and gold >= int(cost.get("gold", 0)) \
		and stone >= int(cost.get("stone", 0))


func spend(cost: Dictionary) -> bool:
	if not can_afford(cost):
		return false
	food -= int(cost.get("food", 0))
	wood -= int(cost.get("wood", 0))
	gold -= int(cost.get("gold", 0))
	stone -= int(cost.get("stone", 0))
	resources_changed.emit()
	return true


func refund(cost: Dictionary) -> void:
	food += int(cost.get("food", 0))
	wood += int(cost.get("wood", 0))
	gold += int(cost.get("gold", 0))
	stone += int(cost.get("stone", 0))
	resources_changed.emit()


func add_resource(kind: String, amount: int) -> void:
	match kind:
		"food": food += amount
		"wood": wood += amount
		"gold": gold += amount
		"stone": stone += amount
	resources_changed.emit()


func try_add_pop(n: int = 1) -> bool:
	if pop_used + n > pop_cap:
		toast("Không đủ nhà (pop %d/%d)" % [pop_used, pop_cap])
		return false
	pop_used += n
	pop_changed.emit()
	return true


func free_pop(n: int = 1) -> void:
	pop_used = maxi(0, pop_used - n)
	pop_changed.emit()


func add_pop_cap(n: int) -> void:
	pop_cap += n
	pop_changed.emit()


func set_selection(nodes: Array) -> void:
	for n in selected:
		if is_instance_valid(n) and n.has_method("set_selected"):
			n.set_selected(false)
	selected.clear()
	for n in nodes:
		if is_instance_valid(n):
			selected.append(n)
			if n.has_method("set_selected"):
				n.set_selected(true)
	selection_changed.emit()


func clear_selection() -> void:
	set_selection([])


func toast(text: String) -> void:
	message.emit(text)
	print("[Game] ", text)


func villager_train_cost() -> Dictionary:
	return {"food": DataRepo.villager_food_cost(), "wood": 0, "gold": 0, "stone": 0}


func building_cost(key: String) -> Dictionary:
	return DataRepo.building(key).get("cost", {}).duplicate()


func unit_cost(key: String) -> Dictionary:
	if key == "villager":
		return villager_train_cost()
	return DataRepo.unit(key).get("cost", {}).duplicate()
