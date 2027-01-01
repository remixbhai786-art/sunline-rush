extends SceneTree
## Headless CI test runner for Sunline Rush (Full Liquid Glass + Endless Runner build).
## Verifies autoloads, persistence, economy, scene loading, 3D lighting, UI bounds,
## zero legacy Left/Right buttons or "TRACK PREVIEW" copy, and all modal/PLAYING/GAME_OVER flows.

var passed := 0
var failed := 0


func _initialize() -> void:
	await process_frame
	var tests: Array[String] = [
		"test_save_store_economy",
		"test_game_state_transitions",
		"test_main_scene_3d_integrity",
		"test_ui_buttons_and_no_legacy_controls",
		"test_all_modals_and_gameplay_screens",
	]
	for t: String in tests:
		var ok: Variant = await call(t)
		if ok != true:
			failed += 1
			push_error("FAIL %s: did not finish cleanly" % t)
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		push_error("FAIL [%s]: %s" % [label, detail])


func test_save_store_economy() -> bool:
	var store := root.get_node("SaveStore")
	store.reset_progress()
	var start_coins: int = store.get_coins()
	_check(start_coins >= 500, "starter_coins", "got %d" % start_coins)
	_check(store.buy_or_equip_skin("cobalt"), "buy_cobalt_skin")
	_check(store.is_skin_owned("cobalt"), "cobalt_owned")
	_check(store.get_coins() == start_coins - 250, "coins_deducted_skin")
	_check(store.buy_upgrade("magnet"), "buy_magnet_upgrade")
	_check(store.get_upgrade_level("magnet") == 2, "magnet_level_2")
	var reward: int = store.claim_mission("welcome_kit")
	_check(reward == 200, "claim_welcome_mission", "got %d" % reward)
	_check(store.claim_mission("welcome_kit") == 0, "no_double_claim")
	store.reset_progress()
	_check(store.get_coins() == 650, "reset_restores_coins")
	return true


func test_game_state_transitions() -> bool:
	var gs := root.get_node("GameState")
	gs.go_to(gs.Screen.TITLE)
	gs.go_to(gs.Screen.SHOWROOM)
	_check(gs.current_screen == gs.Screen.SHOWROOM, "screen_showroom")
	gs.shift_preview_lane(1)
	_check(gs.preview_lane == 1, "lane_right")
	gs.shift_preview_lane(1)
	_check(gs.preview_lane == 1, "lane_clamped_right")
	gs.shift_preview_lane(-2)
	_check(gs.preview_lane == -1, "lane_left")
	gs.shift_preview_lane(1)
	gs.go_to(gs.Screen.PLAYING)
	_check(gs.current_screen == gs.Screen.PLAYING, "screen_playing")
	gs.go_to(gs.Screen.GAME_OVER)
	_check(gs.current_screen == gs.Screen.GAME_OVER, "screen_game_over")
	gs.go_to(gs.Screen.TITLE)
	return true


func test_main_scene_3d_integrity() -> bool:
	var packed := load("res://scenes/main.tscn") as PackedScene
	_check(packed != null, "main_tscn_loads")
	if packed == null:
		return false
	var inst := packed.instantiate()
	root.add_child(inst)
	await process_frame
	await process_frame

	var cams := inst.find_children("*", "Camera3D", true, false)
	var current_cam: Camera3D = null
	for c: Node in cams:
		if (c as Camera3D).current:
			current_cam = c as Camera3D
	_check(current_cam != null, "has_current_camera3d", "found %d cams" % cams.size())

	var lights := inst.find_children("*", "DirectionalLight3D", true, false)
	_check(lights.size() >= 1, "has_directional_light")

	var envs := inst.find_children("*", "WorldEnvironment", true, false)
	_check(envs.size() == 1, "has_single_world_environment", "found %d" % envs.size())
	if envs.size() >= 1:
		var env := (envs[0] as WorldEnvironment).environment
		_check(env != null and env.sky != null, "env_has_sky")

	var meshes := inst.find_children("*", "MeshInstance3D", true, false)
	_check(meshes.size() >= 60, "rich_3d_geometry_count", "only %d meshes" % meshes.size())

	inst.queue_free()
	await process_frame
	return true


func test_ui_buttons_and_no_legacy_controls() -> bool:
	var packed := load("res://scenes/main.tscn") as PackedScene
	var inst := packed.instantiate()
	root.add_child(inst)
	await process_frame
	await process_frame
	await process_frame

	var buttons := inst.find_children("*", "BaseButton", true, false)
	_check(buttons.size() >= 15, "enough_ui_buttons", "found %d" % buttons.size())

	var unconnected := 0
	var legacy_dir_btns := 0
	for b: Node in buttons:
		var btn := b as BaseButton
		if btn.pressed.get_connections().is_empty() and btn.toggled.get_connections().is_empty():
			unconnected += 1
			push_error("Unconnected button: %s" % inst.get_path_to(btn))
		if btn is Button:
			var upper := (btn as Button).text.strip_edges().to_upper()
			if upper == "LEFT" or upper == "RIGHT" or upper.contains("< LEFT") or upper.contains("RIGHT >"):
				legacy_dir_btns += 1
				push_error("Legacy directional tap button found: '%s'" % (btn as Button).text)
	_check(unconnected == 0, "all_buttons_connected", "%d unconnected" % unconnected)
	_check(legacy_dir_btns == 0, "zero_left_right_tap_buttons", "%d found" % legacy_dir_btns)

	var legacy_labels := 0
	for l: Node in inst.find_children("*", "Label", true, false):
		var up := (l as Label).text.to_upper()
		if up.contains("TRACK PREVIEW"):
			legacy_labels += 1
			push_error("Legacy TRACK PREVIEW label found: '%s'" % (l as Label).text)
	_check(legacy_labels == 0, "zero_track_preview_labels", "%d found" % legacy_labels)

	# Verify mission slash formatting consistency ("X / Y" spacing)
	var gs := root.get_node("GameState")
	gs.go_to(gs.Screen.MISSIONS)
	await process_frame
	await process_frame
	var bad_slash := 0
	for l: Node in inst.find_children("*", "Label", true, false):
		var txt := (l as Label).text
		var re := RegEx.new()
		re.compile("\\d+/\\d+")
		if re.search(txt) != null:
			bad_slash += 1
			push_error("Inconsistent unspaced mission slash: '%s'" % txt)
	_check(bad_slash == 0, "mission_slash_spacing_consistent", "%d unspaced" % bad_slash)

	inst.queue_free()
	await process_frame
	return true


func test_all_modals_and_gameplay_screens() -> bool:
	var packed := load("res://scenes/main.tscn") as PackedScene
	var inst := packed.instantiate()
	root.add_child(inst)
	var gs := root.get_node("GameState")
	var store := root.get_node("SaveStore")
	store.reset_progress()
	await process_frame
	await process_frame

	for s: int in [
		gs.Screen.TITLE,
		gs.Screen.PLAYING,
		gs.Screen.PAUSE,
		gs.Screen.GAME_OVER,
		gs.Screen.SHOWROOM,
		gs.Screen.UPGRADES,
		gs.Screen.MISSIONS,
		gs.Screen.SETTINGS,
		gs.Screen.TITLE,
	]:
		gs.go_to(s)
		await process_frame
		await process_frame
		_check(gs.current_screen == s, "transition_to_%d" % s)

	gs.apply_quality("LOW")
	_check(str(store.get_setting("quality")) == "LOW", "quality_low_persists")
	gs.apply_quality("HIGH")
	_check(str(store.get_setting("quality")) == "HIGH", "quality_high_persists")

	# Verify AudioBus new APIs exist and ducking works without error
	var audio := root.get_node("AudioBus")
	_check(audio.has_method("play_coin"), "audio_has_play_coin")
	_check(audio.has_method("set_ducked"), "audio_has_set_ducked")
	if audio.has_method("play_coin"):
		audio.call("play_coin", 3)
	if audio.has_method("set_ducked"):
		audio.call("set_ducked", true)
		audio.call("set_ducked", false)

	inst.queue_free()
	await process_frame
	return true
