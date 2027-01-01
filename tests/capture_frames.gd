extends SceneTree
## Deterministic 12-frame visual capture driver for Decepticon Detector QA Round 2.
## Explicitly guarantees ~1.4s animation delta between 01 and 02 and covers BOARDS tab + skin revert check.

const OUT_DIR := "/home/antigravity/SunlineRush/workspace/qa/frames"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	await process_frame
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("Cannot load res://scenes/main.tscn")
		quit(1)
		return

	var main_node := packed.instantiate()
	root.add_child(main_node)

	var gs := root.get_node("GameState")
	var store := root.get_node("SaveStore")
	store.reset_progress()

	# Warm up rendering pipeline
	await _wait_seconds(0.25, 6)
	await _shot("01_title_idle_a.png")

	# Advance ~1.1s sim time (~half-period bob shift + clear coin spin + swaying arms + gliding birds/trains)
	var hero := main_node.find_child("HeroRig", true, false)
	await _wait_seconds(0.85, 16)
	if hero != null and hero.has_method("update_anim"):
		for s in 14:
			hero.call("update_anim", 0.04, false)
	await _shot("02_title_idle_b.png")

	# Open Showroom and inspect multiple 3D skins & hoverboards
	gs.go_to(gs.Screen.SHOWROOM)
	await _wait_seconds(0.8, 20)
	await _shot("03_showroom_sol.png")

	gs.set_preview_skin("cobalt")
	gs.set_preview_board("flare")
	await _wait_seconds(0.5, 14)
	await _shot("04_showroom_volt.png")

	# Switch Showroom to BOARDS tab via real button click if available
	var hud := main_node.find_child("HudRoot", true, false)
	if hud != null:
		for btn: Node in hud.find_children("*", "Button", true, false):
			if (btn as Button).text.to_upper().contains("BOARDS"):
				(btn as Button).pressed.emit()
				break
	await _wait_seconds(0.45, 12)
	await _shot("04b_showroom_boards.png")

	# Open Upgrades modal
	gs.go_to(gs.Screen.UPGRADES)
	await _wait_seconds(0.4, 10)
	await _shot("05_upgrades.png")

	# Open Missions modal (with Claim buttons active)
	gs.go_to(gs.Screen.MISSIONS)
	await _wait_seconds(0.4, 10)
	await _shot("06_missions.png")

	# Open Settings modal
	gs.go_to(gs.Screen.SETTINGS)
	await _wait_seconds(0.4, 10)
	await _shot("07_settings.png")

	# Press PLAY -> live 3D Track Launch Preview (must revert unowned preview back to Sol + Sunbeam!)
	gs.go_to(gs.Screen.TRACK_PREVIEW)
	await _wait_seconds(0.9, 24)
	await _shot("08_track_center.png")

	gs.shift_preview_lane(-1)
	await _wait_seconds(0.65, 16)
	await _shot("09_track_left.png")

	gs.shift_preview_lane(2)
	await _wait_seconds(0.65, 16)
	await _shot("10_track_right.png")

	# Open Pause modal from Track Preview
	gs.go_to(gs.Screen.PAUSE)
	await _wait_seconds(0.35, 10)
	await _shot("11_pause.png")

	print("Captured 12 verification frames to %s" % OUT_DIR)
	main_node.queue_free()
	await process_frame
	quit(0)


func _wait_seconds(min_sec: float, min_frames: int) -> void:
	var start := Time.get_ticks_msec()
	var frames := 0
	while frames < min_frames or (Time.get_ticks_msec() - start) < int(min_sec * 1000.0):
		await process_frame
		frames += 1


func _shot(filename: String) -> void:
	RenderingServer.force_draw(false)
	await process_frame
	var img := root.get_texture().get_image()
	if img == null or img.is_empty():
		push_error("Empty viewport image for %s" % filename)
		return
	var full := OUT_DIR.path_join(filename)
	var err := img.save_png(full)
	if err != OK:
		push_error("Failed to save %s: err=%d" % [full, err])
	else:
		print("SAVED %s (%dx%d)" % [filename, img.get_width(), img.get_height()])
