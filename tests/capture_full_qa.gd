extends SceneTree
## Full 14-frame OpenGL ES 3.0 Visual QA Capture Driver for Sunline Rush.
## Run: xvfb-run -a /home/antigravity/.local/bin/godot4 --rendering-driver opengl3 --path /home/antigravity/SunlineRush --script res://tests/capture_full_qa.gd

const OUT_DIR := "/home/antigravity/SunlineRush/workspace/qa/full_frames"
const DT := 1.0 / 60.0


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	await process_frame
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("Cannot load res://scenes/main.tscn")
		quit(1)
		return

	var store := root.get_node("SaveStore")
	var gs := root.get_node("GameState")
	store.reset_progress()

	var main_node := packed.instantiate()
	root.add_child(main_node)

	# 1. TITLE glass initial frame
	await _wait_seconds(0.55, 16)
	await _shot("01_title_glass.png")

	# 2. TITLE motion & sheen delta (~1.4s later for hero idle + clouds/birds/trains + glass sheen)
	var hero := main_node.find_child("HeroRig", true, false)
	await _wait_seconds(1.25, 24)
	if hero != null and hero.has_method("update_anim"):
		for s in 14:
			hero.call("update_anim", 0.04, false)
	await _shot("02_title_motion_b.png")

	# 3. SHOWROOM runners
	gs.go_to(gs.Screen.SHOWROOM)
	await _wait_seconds(0.75, 20)
	await _shot("03_showroom_runners.png")

	# 4. SHOWROOM boards (click real BOARDS tab + preview flare board)
	gs.set_preview_board("flare")
	var hud := main_node.find_child("HudRoot", true, false)
	if hud != null:
		for btn: Node in hud.find_children("*", "Button", true, false):
			if (btn as Button).text.to_upper().contains("BOARDS"):
				(btn as Button).pressed.emit()
				break
	await _wait_seconds(0.55, 16)
	await _shot("04_showroom_boards.png")

	# 5. UPGRADES / MISSIONS / SETTINGS before or after run — do run frames 05-09 right after showroom!
	var session := main_node.call("get_game_session") as Node
	if session == null:
		push_error("GameSession missing")
		quit(1)
		return

	# Pause real-time _process stepping briefly only when positioning exact action frames
	gs.request_action("start")
	await _wait_seconds(0.20, 6)
	# 5. PLAYING start (shows fading swipe hint + ZERO Left/Right buttons!)
	await _shot("05_playing_start.png")

	# 6. PLAYING mid-stride run + starter coin line
	session.set_process(false)
	for i in 32:
		session.call("step_simulation", DT)
	await _wait_frames(3)
	await _shot("06_playing_run_coins.png")

	# 7. PLAYING mid-air jump + speed lines! (Run slightly faster + jump near apex!)
	# Ramp speed smoothly via ~900 fast simulation steps keeping bot alive, or grab clean sprint state
	var jumped_shot := false
	for i in 620:
		var obs: Dictionary = session.call("get_bot_observation")
		if bool(obs["game_over"]):
			session.call("inject_action", "restart")
			obs = session.call("get_bot_observation")
		_bot_step(session, obs)
		session.call("step_simulation", DT)
	# Jump cleanly in an open lane when on ground & high enough speed for visible speed lines
	for i in 120:
		var obs: Dictionary = session.call("get_bot_observation")
		if bool(obs["game_over"]):
			session.call("inject_action", "restart")
			obs = session.call("get_bot_observation")
		if bool(obs["on_ground"]) and float(obs["jetpack_time"]) <= 0.0:
			session.call("inject_action", "jump")
			for j in 17: # near jump apex!
				session.call("step_simulation", DT)
			jumped_shot = true
			break
		_bot_step(session, obs)
		session.call("step_simulation", DT)
	if not jumped_shot:
		session.call("inject_action", "jump")
		for j in 12:
			session.call("step_simulation", DT)
	await _wait_frames(3)
	await _shot("07_playing_jump.png")

	# 8. PLAYING roll / low slide under overhead barrier!
	var rolled_under_high := false
	for i in 1500:
		var obs: Dictionary = session.call("get_bot_observation")
		if bool(obs["game_over"]):
			session.call("inject_action", "restart")
			obs = session.call("get_bot_observation")
		if float(obs["jetpack_time"]) > 0.0:
			session.call("step_simulation", DT)
			continue
		var cur_lane := int(obs["lane"])
		for o: Dictionary in (obs["obstacles"] as Array):
			if str(o["type"]) == "barrier_high":
				var bl := int(o["lane"])
				var fz := float(o["front_z"])
				if fz < -2.2 and fz > -5.5:
					# Move safely into the high-barrier lane and roll!
					if absi(bl - cur_lane) <= 1 and float(obs["y"]) < 1.2:
						_steer_toward(session, cur_lane, bl)
						session.call("inject_action", "roll")
						for k in 6:
							session.call("step_simulation", DT)
						rolled_under_high = true
						break
		if rolled_under_high:
			break
		_bot_step(session, obs)
		session.call("step_simulation", DT)
	if not rolled_under_high:
		session.call("inject_action", "roll")
		for k in 6:
			session.call("step_simulation", DT)
	print("INFO 08_playing_roll rolled_under_high=%s" % str(rolled_under_high))
	await _wait_frames(3)
	await _shot("08_playing_roll.png")

	# 9. PLAYING power-up active (aim for Jetpack sky-lane or Magnet!)
	var got_powerup := ""
	for i in 2200:
		var obs: Dictionary = session.call("get_bot_observation")
		if bool(obs["game_over"]):
			session.call("inject_action", "restart")
			obs = session.call("get_bot_observation")
		if float(obs["jetpack_time"]) > 1.2:
			got_powerup = "jetpack"
			for k in 25: # let hero soar right up into sky-coin lane!
				_bot_step(session, session.call("get_bot_observation"))
				session.call("step_simulation", DT)
			break
		if float(obs["magnet_time"]) > 1.5 and got_powerup == "":
			got_powerup = "magnet"
			# Keep running 6 frames so MagnetHalo + toast + timer pill render cleanly!
			if i > 1000:
				for k in 6:
					_bot_step(session, session.call("get_bot_observation"))
					session.call("step_simulation", DT)
				break
		_bot_step(session, obs)
		session.call("step_simulation", DT)
	if got_powerup == "":
		# Check if sneakers/double_x is active right now
		var obs_p: Dictionary = session.call("get_bot_observation")
		if float(obs_p["sneakers_time"]) > 0.0: got_powerup = "sneakers"
		elif float(obs_p["double_x_time"]) > 0.0: got_powerup = "double_x"
	print("INFO 09_playing_powerup type=%s" % got_powerup)
	await _wait_frames(4)
	await _shot("09_playing_powerup.png")

	# 13. PAUSE frosted glass over live 3D run (capture now while run is live!)
	session.call("inject_action", "pause")
	await _wait_seconds(0.45, 14)
	await _shot("13_pause_glass.png")

	# Resume briefly and drive into a REAL obstacle for authentic 14. GAME_OVER!
	session.call("inject_action", "resume")
	for i in 600:
		var obs: Dictionary = session.call("get_bot_observation")
		if bool(obs["game_over"]):
			break
		if float(obs["invuln_time"]) > 0.0 or float(obs["jetpack_time"]) > 0.0:
			_bot_step(session, obs)
		else:
			# Steer into nearest obstacle ahead
			var cur := int(obs["lane"])
			var target := cur
			var best_z := -9999.0
			for o: Dictionary in (obs["obstacles"] as Array):
				if str(o["type"]) == "ramp":
					continue
				var fz := float(o["front_z"])
				if fz < -0.1 and fz > best_z:
					best_z = fz
					target = int(o["lane"])
			_steer_toward(session, cur, target)
		session.call("step_simulation", DT)
	await _wait_seconds(0.55, 16)
	await _shot("14_gameover_glass.png")

	# Return home and capture 10. UPGRADES, 11. MISSIONS, 12. SETTINGS glass modals!
	session.set_process(true)
	gs.request_action("home")
	await _wait_seconds(0.35, 10)

	gs.go_to(gs.Screen.UPGRADES)
	await _wait_seconds(0.50, 14)
	await _shot("10_upgrades_glass.png")

	gs.go_to(gs.Screen.MISSIONS)
	await _wait_seconds(0.50, 14)
	await _shot("11_missions_glass.png")

	gs.go_to(gs.Screen.SETTINGS)
	await _wait_seconds(0.50, 14)
	await _shot("12_settings_glass.png")

	print("Captured 14 full QA frames to %s" % OUT_DIR)
	store.reset_progress()
	main_node.queue_free()
	await process_frame
	quit(0)


func _bot_step(session: Node, obs: Dictionary) -> void:
	if float(obs["jetpack_time"]) > 0.0:
		var target := int(obs["lane"])
		var nz := -999.0
		for c: Dictionary in (obs["coins_ahead"] as Array):
			var cz := float(c["z"])
			if float(c["y"]) > 6.5 and cz < -1.0 and cz > nz:
				nz = cz
				target = int(c["lane"])
		_steer_toward(session, int(obs["lane"]), target)
		return

	var cur := int(obs["lane"])
	var py := float(obs["y"])
	var speed := float(obs["speed"])
	var horizon := clampf(speed * 1.15, 20.0, 42.0)
	var danger: Array[float] = [0.0, 0.0, 0.0]
	var action: Array[String] = ["", "", ""]
	var bonus: Array[float] = [0.0, 0.0, 0.0]

	for o: Dictionary in (obs["obstacles"] as Array):
		var lane := int(o["lane"])
		if lane < -1 or lane > 1:
			continue
		var li := lane + 1
		var t := str(o["type"])
		var fz := float(o["front_z"])
		var bz := float(o["back_z"])
		var tth := (-fz) / maxf(speed + float(o["extra_speed"]), 1.0)
		if t == "ramp":
			if fz > -horizon and bz < 1.0:
				bonus[li] += 2.0
			continue
		if bz > 0.45:
			continue
		if (t == "train_static" or t == "train_moving") and py >= 2.55:
			bonus[li] += 1.5
			continue
		if fz > -1.0 and bz < 0.8:
			danger[li] += 100.0
		elif fz > -horizon:
			var urg := 1.0 / maxf(absf(fz), 1.5)
			if t == "train_moving":
				danger[li] += 18.0 + urg * 40.0
			elif t == "train_static":
				danger[li] += 14.0 + urg * 30.0
			elif t == "barrier_low":
				danger[li] += 2.5 + urg * 4.0
				if tth <= 0.36 and tth >= -0.08:
					action[li] = "jump"
			elif t == "barrier_high":
				danger[li] += 2.5 + urg * 4.0
				if tth <= 0.44 and tth >= -0.08:
					action[li] = "roll"

	for p: Dictionary in (obs["powerups_ahead"] as Array):
		var pl := int(p["lane"])
		if pl >= -1 and pl <= 1 and float(p["z"]) > -horizon and float(p["z"]) < -0.5:
			var boost := 22.0 if (str(p["type"]) == "jetpack" or str(p["type"]) == "magnet") else 8.0
			bonus[pl + 1] += boost

	var best := cur
	var best_sc := -9999.0
	for l: int in [-1, 0, 1]:
		var sc: float = bonus[l + 1] - danger[l + 1] - absf(float(l - cur)) * 0.25
		if absf(float(l - cur)) == 2.0 and danger[1] > 40.0:
			sc -= 50.0
		if sc > best_sc:
			best_sc = sc
			best = l

	if best != cur:
		var dir := 1 if best > cur else -1
		if danger[cur + dir + 1] < 80.0:
			session.call("inject_action", "right" if dir > 0 else "left")
			cur += dir

	var act := action[cur + 1]
	if act == "jump" and bool(obs["on_ground"]):
		session.call("inject_action", "jump")
	elif act == "roll" and not bool(obs["rolling"]):
		session.call("inject_action", "roll")


func _steer_toward(session: Node, cur: int, target: int) -> void:
	if target > cur:
		session.call("inject_action", "right")
	elif target < cur:
		session.call("inject_action", "left")


func _wait_frames(n: int) -> void:
	for i in n:
		await process_frame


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
