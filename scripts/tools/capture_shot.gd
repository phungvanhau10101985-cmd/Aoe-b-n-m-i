extends SceneTree
## Capture a PNG of the running prototype after a short settle.
## godot --path . --script res://scripts/tools/capture_shot.gd

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var err := change_scene_to_file("res://scenes/main.tscn")
	if err != OK:
		push_error("scene load failed")
		quit(1)
		return
	# Let world spawn / draw
	for i in 30:
		await process_frame
	await create_timer(0.8).timeout
	var img: Image = get_root().get_viewport().get_texture().get_image()
	if img == null:
		push_error("no image")
		quit(1)
		return
	var out_path := "user://prototype_shot.png"
	var save_err := img.save_png(out_path)
	print("[capture] saved ", out_path, " err=", save_err, " size=", img.get_width(), "x", img.get_height())
	# Also copy to project-relative via absolute path hint
	var abs_user := OS.get_user_data_dir().path_join("prototype_shot.png")
	print("[capture] abs ", abs_user)
	quit(0 if save_err == OK else 1)
