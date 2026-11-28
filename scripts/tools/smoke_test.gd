extends SceneTree
## Headless smoke: load main scene, step a few frames, exit 0/1.
## Usage: godot --headless --path . --script res://scripts/tools/smoke_test.gd

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var err := change_scene_to_file("res://scenes/main.tscn")
	if err != OK:
		push_error("Failed to load main scene: %s" % err)
		quit(1)
		return
	await process_frame
	await process_frame
	await process_frame
	# Basic assertions
	if DataRepo.units.is_empty() or DataRepo.buildings.is_empty():
		push_error("DataRepo empty")
		quit(1)
		return
	if GameState.food != 200 or GameState.wood != 200:
		push_error("Bad starting resources")
		quit(1)
		return
	var units := get_nodes_in_group("player_units")
	var buildings := get_nodes_in_group("player_buildings")
	print("[smoke] villagers=%d buildings=%d food=%d wood=%d" % [units.size(), buildings.size(), GameState.food, GameState.wood])
	if units.size() < 3 or buildings.size() < 1:
		push_error("Missing starting units/buildings")
		quit(1)
		return
	print("[smoke] OK")
	quit(0)
