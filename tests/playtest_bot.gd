extends SceneTree
## Autonomous AI Playtest Bot & Gameplay QA Verifier for Sunline Rush.
## Drives the real GameSession strictly through get_bot_observation() + inject_action() / InputEvents.
## Run: godot4 --headless --path /home/antigravity/SunlineRush --script res://tests/playtest_bot.gd

const DT := 1.0 / 60.0
const TARGET_SOAK_METERS := 1000.0
const MAX_SOAK_STEPS := 4800
const SCENARIO_MAX_STEPS := 2400
const FPS_BUDGET_MS := 16.67

var passed := 0
var failed := 0
var notes: Array[String] = []


func _initialize() -> void:
	await process_frame
	var packed := load("res://scenes/main.tscn") as PackedScene
	_check(packed != null, "main_scene_loads")
	if packed == null:
		_finish()
		return

	var store := root.get_node("SaveStore")
	var gs := root.get_node("GameState")
	store.reset_progress()

	var main_node := packed.instantiate()
	root.add_child(main_node)
	await process_frame
	await process_frame

	var session := main_node.call("get_game_session") as Node
	_check(session != null, "game_session_exists")
	if session == null:
		main_node.queue_free()
		await process_frame
		_finish()
		return

	# Keep deterministic control during headless simulation stepping (re-enable for real _process checks).
	session.set_process(false)

	_test_showroom_revert(gs, store)
	await _test_instant_lane_and_swipe(gs, session)
	_test_fast_fall_slam_roll(session)
	await _test_autonomous_soak(gs, store, session)
	await _test_stumble_shield_gameover_revive_restart(gs, store, session)

	# Return cleanly to TITLE and check zero lingering active run.
	session.set_process(true)
	gs.request_action("home")
	await process_frame
	await process_frame
	_check(gs.current_screen == gs.Screen.TITLE, "return_home_to_title")
	_check(not bool(session.call("get_bot_observation")["active"]), "session_inactive_on_title")

	store.reset_progress()
	main_node.queue_free()
	await process_frame
	await process_frame
	_finish()


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		push_error("FAIL [%s]: %s" % [label, detail])


func _note(msg: String) -> void:
	notes.append(msg)
	print("[BOT] %s" % msg)


func _finish() -> void:
	print("========================================")
	print("Playtest Bot Summary: %d passed, %d failed" % [passed, failed])
	for n: String in notes:
		print("  - %s" % n)
	print("========================================")
	quit(1 if failed > 0 else 0)


# ---------------------------------------------------------------------------
# 1. Showroom skin/board preview must revert unowned items on exit
# ---------------------------------------------------------------------------

func _test_showroom_revert(gs: Node, store: Node) -> void:
	gs.go_to(gs.Screen.SHOWROOM)
	gs.set_preview_skin("crimson")
	gs.set_preview_board("prism")
	_check(str(gs.preview_skin_id) == "crimson", "showroom_preview_crimson")
	gs.go_to(gs.Screen.TITLE)
	_check(str(gs.preview_skin_id) == str(store.data["selected_skin"]), "showroom_revert_skin_on_exit",
		"expected %s got %s" % [store.data["selected_skin"], gs.preview_skin_id])
	_check(str(gs.preview_board_id) == str(store.data["selected_board"]), "showroom_revert_board_on_exit",
		"expected %s got %s" % [store.data["selected_board"], gs.preview_board_id])


# ---------------------------------------------------------------------------
# 2. Instant <1ms lane shifts via action API, touch swipe (no lift!), and key
# ---------------------------------------------------------------------------

func _test_instant_lane_and_swipe(gs: Node, session: Node) -> void:
	gs.request_action("start")
	await process_frame
	var obs0: Dictionary = session.call("get_bot_observation")
	_check(bool(obs0["active"]) and gs.current_screen == gs.Screen.PLAYING, "run_starts_into_playing")
	_check(int(obs0["lane"]) == 0, "starts_center_lane")

	# Action injection latency (<1ms = <1000us)
	var us_right := int(session.call("inject_action", "right"))
	var obs1: Dictionary = session.call("get_bot_observation")
	_check(int(obs1["lane"]) == 1 and int(obs1["target_lane"]) == 1, "action_right_instant_state")
	_check(us_right < 1000, "action_right_under_1ms", "took %d us" % us_right)

	var us_left := int(session.call("inject_action", "left"))
	var obs2: Dictionary = session.call("get_bot_observation")
	_check(int(obs2["lane"]) == 0 and us_left < 1000, "action_left_under_1ms", "took %d us" % us_left)

	# Real touch swipe drag (34px left, NO release event!) must update lane IMMEDIATELY inside _input!
	var touch_down := InputEventScreenTouch.new()
	touch_down.index = 0
	touch_down.pressed = true
	touch_down.position = Vector2(360.0, 720.0)
	session.call("_input", touch_down)

	var t0 := Time.get_ticks_usec()
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(320.0, 720.0) # 40px left swipe (>28px threshold), finger STILL down!
	drag.relative = Vector2(-40.0, 0.0)
	session.call("_input", drag)
	var swipe_us := Time.get_ticks_usec() - t0

	var obs3: Dictionary = session.call("get_bot_observation")
	_check(int(obs3["lane"]) == -1, "touch_swipe_updates_without_lift", "lane=%d" % int(obs3["lane"]))
	_check(swipe_us < 1000, "touch_swipe_under_1ms", "took %d us" % swipe_us)

	# Release touch cleanly and verify keyboard D returns to center.
	var touch_up := InputEventScreenTouch.new()
	touch_up.index = 0
	touch_up.pressed = false
	touch_up.position = Vector2(320.0, 720.0)
	session.call("_input", touch_up)

	var key_d := InputEventKey.new()
	key_d.pressed = true
	key_d.keycode = KEY_D
	key_d.physical_keycode = KEY_D
	session.call("_input", key_d)
	var obs4: Dictionary = session.call("get_bot_observation")
	_check(int(obs4["lane"]) == 0, "key_d_shifts_right", "lane=%d" % int(obs4["lane"]))

	_note("Instant lane latency: inject_right=%dus, inject_left=%dus, touch_swipe_no_lift=%dus (internal=%dus)" % [
		us_right, us_left, swipe_us, int(obs3["last_lane_shift_us"])
	])


# ---------------------------------------------------------------------------
# 3. Fast-fall slam-roll mid-air jump cancel
# ---------------------------------------------------------------------------

func _test_fast_fall_slam_roll(session: Node) -> void:
	session.call("inject_action", "restart")
	session.call("inject_action", "jump")
	for i in 5:
		session.call("step_simulation", DT)
	var mid_air: Dictionary = session.call("get_bot_observation")
	_check(not bool(mid_air["on_ground"]) and float(mid_air["vel_y"]) > 0.0, "jump_lifts_off")
	session.call("inject_action", "roll")
	var slam: Dictionary = session.call("get_bot_observation")
	_check(bool(slam["rolling"]) and float(slam["vel_y"]) <= -20.0, "fast_fall_slam_roll",
		"rolling=%s vel_y=%.2f" % [slam["rolling"], float(slam["vel_y"])])


# ---------------------------------------------------------------------------
# 4. Autonomous 1000m+ AI soak playtest + fairness solver audit + telemetry
# ---------------------------------------------------------------------------

func _test_autonomous_soak(gs: Node, store: Node, session: Node) -> void:
	session.call("inject_action", "restart")
	var frame_times_us: Array[int] = []
	var max_y := 0.0
	var seen_powerups := {"magnet": false, "jetpack": false, "sneakers": false, "double_x": false}
	var independent_3lane_walls := 0
	var moving_train_overlaps := 0
	var seen_overlap_keys: Dictionary = {}
	var death_count_in_soak := 0
	var max_distance := 0.0
	var total_coins := 0
	var best_score := 0
	var max_near_misses := 0
	var max_powerups := 0
	var paused_check_done := false
	var step_count := 0

	var target_dist := TARGET_SOAK_METERS
	while step_count < MAX_SOAK_STEPS:
		var obs: Dictionary = session.call("get_bot_observation")
		if bool(obs["game_over"]):
			death_count_in_soak += 1
			_note("Soak run death #%d at %.1fm (%s), restarting to finish 1000m+ audit" % [
				death_count_in_soak, float(obs["distance"]), str(obs["death_reason"])
			])
			session.call("inject_action", "restart")
			obs = session.call("get_bot_observation")

		# Pause/resume sanity test around 250m
		if not paused_check_done and float(obs["distance"]) >= 250.0:
			paused_check_done = true
			var d_before := float(obs["distance"])
			session.call("inject_action", "pause")
			_check(gs.current_screen == gs.Screen.PAUSE, "pause_screen_entered")
			for k in 5:
				session.call("_process", DT)
			var obs_p: Dictionary = session.call("get_bot_observation")
			_check(bool(obs_p["paused"]) and is_equal_approx(float(obs_p["distance"]), d_before), "pause_freezes_distance")
			session.call("inject_action", "resume")
			_check(gs.current_screen == gs.Screen.PLAYING and not bool(session.call("get_bot_observation")["paused"]), "resume_restores_playing")

		# Bot decision strictly from observation
		_decide_and_act(session, obs)

		var t0 := Time.get_ticks_usec()
		session.call("step_simulation", DT)
		var elapsed_us := Time.get_ticks_usec() - t0
		frame_times_us.append(elapsed_us)
		step_count += 1

		var post: Dictionary = session.call("get_bot_observation")
		max_y = maxf(max_y, float(post["y"]))
		max_distance = maxf(max_distance, float(post["distance"]))
		total_coins = maxi(total_coins, int(post["coins"]))
		best_score = maxi(best_score, int(post["score"]))
		max_near_misses = maxi(max_near_misses, int(post["near_misses"]))
		max_powerups = maxi(max_powerups, int(post["powerups_collected"]))

		if float(post["magnet_time"]) > 0.0: seen_powerups["magnet"] = true
		if float(post["jetpack_time"]) > 0.0: seen_powerups["jetpack"] = true
		if float(post["sneakers_time"]) > 0.0: seen_powerups["sneakers"] = true
		if float(post["double_x_time"]) > 0.0: seen_powerups["double_x"] = true

		# Independent fair spawn solver check across Z slices in front of player!
		var audit := _audit_obstacles(post["obstacles"] as Array, seen_overlap_keys)
		if bool(audit["three_lane_wall"]):
			independent_3lane_walls += 1
		moving_train_overlaps += int(audit["moving_overlaps"])

		if step_count % 240 == 0:
			await process_frame

		var all_pw := bool(seen_powerups["magnet"]) and bool(seen_powerups["jetpack"]) and bool(seen_powerups["sneakers"]) and bool(seen_powerups["double_x"])
		if max_distance >= target_dist and (all_pw or step_count >= 3600):
			break

	frame_times_us.sort()
	var sum_us := 0
	for u: int in frame_times_us:
		sum_us += u
	var avg_ms := (float(sum_us) / maxf(float(frame_times_us.size()), 1.0)) / 1000.0
	var p95_ms := float(frame_times_us[int(frame_times_us.size() * 0.95)]) / 1000.0
	var max_ms := float(frame_times_us[frame_times_us.size() - 1]) / 1000.0

	var final_obs: Dictionary = session.call("get_bot_observation")
	var pw_list: Array[String] = []
	for k: String in seen_powerups.keys():
		if bool(seen_powerups[k]):
			pw_list.append(k)

	_check(max_distance >= 800.0, "soak_distance_800m_plus", "got %.1fm" % max_distance)
	_check(int(final_obs["fairness_violations"]) == 0, "spawner_fairness_violations_zero",
		"got %d" % int(final_obs["fairness_violations"]))
	_check(independent_3lane_walls == 0, "independent_no_3lane_wall",
		"detected %d slices with all 3 lanes blocked" % independent_3lane_walls)
	_check(moving_train_overlaps == 0, "no_moving_train_static_overlap",
		"detected %d moving-train overlaps" % moving_train_overlaps)
	_check(total_coins > 0, "real_coin_pickups", "coins=%d" % total_coins)
	_check(max_near_misses > 0, "real_near_miss_triggers", "nm=%d" % max_near_misses)
	_check(max_powerups > 0, "real_powerup_pickups", "pw=%d" % max_powerups)
	_check(max_y >= 3.0, "real_ramp_rooftop_climb", "max_y=%.2fm" % max_y)
	_check(p95_ms < FPS_BUDGET_MS, "cpu_step_budget_60fps", "p95=%.3fms > %.2fms" % [p95_ms, FPS_BUDGET_MS])

	_note("Soak Telemetry (%d steps): dist=%.1fm, best_score=%d, coins=%d, near_misses=%d, powerups=%d %s, max_y=%.2fm, waves=%d, deaths=%d, moving_overlaps=%d, 3lane_walls=%d" % [
		step_count, max_distance, best_score, total_coins, max_near_misses, max_powerups, str(pw_list),
		max_y, int(final_obs["waves_spawned"]), death_count_in_soak, moving_train_overlaps, independent_3lane_walls
	])
	_note("Sim CPU frame time: avg=%.3fms, p95=%.3fms, max=%.3fms (budget %.2fms)" % [avg_ms, p95_ms, max_ms, FPS_BUDGET_MS])
	_note("SaveStore check mid-suite: coins=%d, high_score=%d" % [store.get_coins(), store.get_high_score()])


func _audit_obstacles(obs_list: Array, seen_overlap_keys: Dictionary) -> Dictionary:
	var three_lane_wall := false
	var moving_overlaps := 0
	# Check Z slices every 2m ahead of player (-55..0) for simultaneous solid-train 3-lane walls without ramp.
	var z_cursor := -55.0
	while z_cursor <= -1.0:
		var solid := [false, false, false]
		for o: Dictionary in obs_list:
			var t := str(o["type"])
			if t != "train_static" and t != "train_moving":
				continue
			var fz := float(o["front_z"])
			var bz := float(o["back_z"])
			if z_cursor <= fz and z_cursor >= bz:
				var li := int(o["lane"]) + 1
				if li >= 0 and li < 3:
					solid[li] = true
		if solid[0] and solid[1] and solid[2]:
			# Check if ANY lane has a ramp just in front of this slice (leading onto roof).
			var has_ramp := false
			for o: Dictionary in obs_list:
				if str(o["type"]) == "ramp":
					var rz := float(o["z"])
					if rz > z_cursor and rz < z_cursor + 18.0:
						has_ramp = true
						break
			if not has_ramp:
				three_lane_wall = true
				break
		z_cursor += 2.0

	# Check moving train overlapping another obstacle in the SAME lane!
	for i in obs_list.size():
		var a := obs_list[i] as Dictionary
		if str(a["type"]) != "train_moving":
			continue
		var a_lane := int(a["lane"])
		var af := float(a["front_z"])
		var ab := float(a["back_z"])
		for j in obs_list.size():
			if i == j:
				continue
			var b := obs_list[j] as Dictionary
			if int(b["lane"]) != a_lane:
				continue
			var bf := float(b["front_z"])
			var bb := float(b["back_z"])
			if ab < bf - 0.5 and af > bb + 0.5:
				var key := "%d_%s_%d" % [a_lane, str(b["type"]), int(round((af - bf) * 0.25))]
				if not seen_overlap_keys.has(key):
					seen_overlap_keys[key] = true
					moving_overlaps += 1
	return {"three_lane_wall": three_lane_wall, "moving_overlaps": moving_overlaps}


func _decide_and_act(session: Node, obs: Dictionary) -> void:
	if float(obs["jetpack_time"]) > 0.0:
		# Sky lane has zero obstacles — chase sky coins!
		var best_sky_lane := int(obs["lane"])
		var nearest_z := -999.0
		for c: Dictionary in (obs["coins_ahead"] as Array):
			var cz := float(c["z"])
			if float(c["y"]) > 6.5 and cz < -1.0 and cz > nearest_z:
				nearest_z = cz
				best_sky_lane = int(c["lane"])
		_steer_toward(session, int(obs["lane"]), best_sky_lane)
		return

	var cur_lane := int(obs["lane"])
	var py := float(obs["y"])
	var speed := float(obs["speed"])
	var obstacles := obs["obstacles"] as Array
	var on_ground := bool(obs["on_ground"])

	# Score each lane (-1, 0, +1) for safety, ramp access, power-ups, and coins!
	var lane_danger: Array[float] = [0.0, 0.0, 0.0]
	var lane_action: Array[String] = ["", "", ""]
	var lane_bonus: Array[float] = [0.0, 0.0, 0.0]

	var horizon := clampf(speed * 1.15, 20.0, 42.0)
	for o: Dictionary in obstacles:
		var lane := int(o["lane"])
		if lane < -1 or lane > 1:
			continue
		var li := lane + 1
		var t := str(o["type"])
		var fz := float(o["front_z"])
		var bz := float(o["back_z"])
		var closing := speed + float(o["extra_speed"])
		var time_to_hit := (-fz) / maxf(closing, 1.0)

		if t == "ramp":
			if fz > -horizon and bz < 1.0:
				lane_bonus[li] += 3.0
			continue

		# Skip obstacles already behind us!
		if bz > 0.45:
			continue

		# If we're high enough on a roof (or jetpack), trains below are safe ground!
		if (t == "train_static" or t == "train_moving") and py >= 2.55:
			lane_bonus[li] += 1.5
			continue

		# Immediate side-clearance check if already overlapping Z of a train!
		if fz > -1.0 and bz < 0.8:
			lane_danger[li] += 100.0
		elif fz > -horizon:
			var urgency := 1.0 / maxf(absf(fz), 1.5)
			if t == "train_moving":
				lane_danger[li] += 18.0 + urgency * 40.0
			elif t == "train_static":
				# Check if there is a ramp right in front of this train
				var has_ramp := _has_ramp_before(obstacles, lane, fz)
				if has_ramp:
					lane_bonus[li] += 2.5
				else:
					lane_danger[li] += 14.0 + urgency * 30.0
			elif t == "barrier_low":
				lane_danger[li] += 2.5 + urgency * 4.0
				if time_to_hit <= 0.36 and time_to_hit >= -0.08:
					lane_action[li] = "jump"
			elif t == "barrier_high":
				lane_danger[li] += 2.5 + urgency * 4.0
				if time_to_hit <= 0.44 and time_to_hit >= -0.08:
					lane_action[li] = "roll"

	# Reward power-ups and coins in safe lanes!
	for p: Dictionary in (obs["powerups_ahead"] as Array):
		var pl := int(p["lane"])
		if pl >= -1 and pl <= 1 and float(p["z"]) > -horizon and float(p["z"]) < -0.5:
			lane_bonus[pl + 1] += 12.0
	for c: Dictionary in (obs["coins_ahead"] as Array):
		var cl := int(c["lane"])
		if cl >= -1 and cl <= 1 and float(c["z"]) > -22.0 and float(c["z"]) < -0.5:
			lane_bonus[cl + 1] += 0.35

	var best_lane := cur_lane
	var best_score := -9999.0
	for l: int in [-1, 0, 1]:
		var sc: float = lane_bonus[l + 1] - lane_danger[l + 1] - absf(float(l - cur_lane)) * 0.25
		# Don't jump through an adjacent train wall!
		if absf(float(l - cur_lane)) == 2.0 and lane_danger[1] > 40.0:
			sc -= 50.0
		if sc > best_score:
			best_score = sc
			best_lane = l

	if best_lane != cur_lane:
		var step_dir := 1 if best_lane > cur_lane else -1
		# Avoid swiping into middle lane if middle lane has immediate train side overlap.
		var mid := cur_lane + step_dir
		if lane_danger[mid + 1] < 80.0:
			session.call("inject_action", "right" if step_dir > 0 else "left")
			cur_lane = mid

	var act := str(lane_action[cur_lane + 1])
	if act == "jump" and on_ground:
		session.call("inject_action", "jump")
	elif act == "roll" and not bool(obs["rolling"]):
		session.call("inject_action", "roll")


func _has_ramp_before(obstacles: Array, lane: int, train_front_z: float) -> bool:
	for o: Dictionary in obstacles:
		if str(o["type"]) == "ramp" and int(o["lane"]) == lane:
			var rz := float(o["z"])
			if rz >= train_front_z - 1.0 and rz <= train_front_z + 10.5:
				return true
	return false


func _steer_toward(session: Node, cur_lane: int, target_lane: int) -> void:
	if target_lane > cur_lane:
		session.call("inject_action", "right")
	elif target_lane < cur_lane:
		session.call("inject_action", "left")


# ---------------------------------------------------------------------------
# 5. Stumble -> Inspector Close -> 2nd Stumble -> Caught -> Revive ->
#    Hoverboard Shield Save -> Direct Crash -> Game Over -> Restart
# ---------------------------------------------------------------------------

func _test_stumble_shield_gameover_revive_restart(gs: Node, store: Node, session: Node) -> void:
	store.reset_progress()
	session.call("inject_action", "restart")
	var start_keys: int = store.get_keys()
	var start_boards: int = store.get_hoverboards()

	# A) Survive safely until initial stumble_heat (2.8s) decays to 0 so 1st side-glance stumbles!
	var step := 0
	var stumble_1_ok := false
	var stumble_2_caught_ok := false
	var chaser_dist_after_stumble := 99.0

	while step < SCENARIO_MAX_STEPS and not stumble_1_ok:
		var obs: Dictionary = session.call("get_bot_observation")
		if bool(obs["game_over"]):
			session.call("inject_action", "restart")
			obs = session.call("get_bot_observation")
		var acted := false
		if float(obs["stumble_heat"]) <= 0.1 and float(obs["invuln_time"]) <= 0.0 and bool(obs["on_ground"]):
			# Look for an adjacent train alongside the player for a real side-glance stumble!
			var cur := int(obs["lane"])
			for o: Dictionary in (obs["obstacles"] as Array):
				var t := str(o["type"])
				if (t == "train_static" or t == "train_moving") and absf(float(int(o["lane"]) - cur)) == 1:
					if float(o["front_z"]) > 2.2 and float(o["back_z"]) < -0.5:
						_steer_toward(session, cur, int(o["lane"]))
						acted = true
						break
		if not acted:
			_decide_and_act(session, obs)
		session.call("step_simulation", DT)
		step += 1
		var post: Dictionary = session.call("get_bot_observation")
		if float(post["stumble_heat"]) > 4.0 and not bool(post["game_over"]):
			stumble_1_ok = true
			chaser_dist_after_stumble = float(post["chaser_dist"])
			# Step ~0.6s while keeping safe so invuln expires and chaser surges visibly closer.
			for k in 36:
				var p_obs: Dictionary = session.call("get_bot_observation")
				_decide_and_act(session, p_obs)
				session.call("step_simulation", DT)
				chaser_dist_after_stumble = minf(chaser_dist_after_stumble, float(session.call("get_bot_observation")["chaser_dist"]))

	_check(stumble_1_ok, "stumble_1_survives_with_inspector_heat", "steps=%d" % step)
	_check(chaser_dist_after_stumble < 3.6, "inspector_closes_after_stumble", "chaser_dist=%.2fm" % chaser_dist_after_stumble)

	# B) Trigger 2nd stumble (side-glance while stumble_heat > 0.15) -> CAUGHT BY INSPECTOR!
	var step2 := 0
	var caught_reason := ""
	while step2 < SCENARIO_MAX_STEPS and not stumble_2_caught_ok:
		var obs: Dictionary = session.call("get_bot_observation")
		if bool(obs["game_over"]):
			caught_reason = str(obs["death_reason"])
			stumble_2_caught_ok = true
			break
		if float(obs["stumble_heat"]) <= 1.0:
			# Refresh safe run and retry stumble sequence cleanly if we took too long to find a train!
			session.call("inject_action", "restart")
			_note("Stumble 2 window expired, restarting attempt")
			break
		var cur := int(obs["lane"])
		var swiped := false
		for o: Dictionary in (obs["obstacles"] as Array):
			var t := str(o["type"])
			if (t == "train_static" or t == "train_moving") and absf(float(int(o["lane"]) - cur)) == 1:
				if float(o["front_z"]) > 2.2 and float(o["back_z"]) < -0.5:
					_steer_toward(session, cur, int(o["lane"]))
					swiped = true
					break
		if not swiped:
			_decide_and_act(session, obs)
		session.call("step_simulation", DT)
		step2 += 1

	_check(stumble_2_caught_ok, "stumble_2_triggers_game_over", "reason=%s" % caught_reason)
	_check(gs.current_screen == gs.Screen.GAME_OVER, "screen_is_game_over_after_catch")
	_note("Stumble sequence: heat_ok=%s, chaser_min=%.2fm, game_over_reason='%s'" % [
		str(stumble_1_ok), chaser_dist_after_stumble, caught_reason
	])

	# C) Revive with 1 key!
	session.call("inject_action", "revive")
	var rev_obs: Dictionary = session.call("get_bot_observation")
	_check(not bool(rev_obs["game_over"]) and gs.current_screen == gs.Screen.PLAYING, "revive_resumes_playing")
	_check(store.get_keys() == start_keys - 1, "revive_consumes_1_key", "keys=%d start=%d" % [store.get_keys(), start_keys])
	_check(float(rev_obs["invuln_time"]) > 1.5, "revive_grants_invuln", "invuln=%.2f" % float(rev_obs["invuln_time"]))

	# D) Hoverboard activation + deliberate crash -> SHIELD SAVE!
	session.call("inject_action", "hoverboard")
	var hb_obs: Dictionary = session.call("get_bot_observation")
	_check(bool(hb_obs["hoverboard_active"]), "hoverboard_activated")
	_check(store.get_hoverboards() == start_boards - 1, "hoverboard_consumes_1_board",
		"boards=%d start=%d" % [store.get_hoverboards(), start_boards])

	var shield_saved := false
	var step3 := 0
	while step3 < SCENARIO_MAX_STEPS:
		var obs: Dictionary = session.call("get_bot_observation")
		if float(obs["invuln_time"]) > 0.0:
			_decide_and_act(session, obs)
		else:
			_steer_into_obstacle(session, obs)
		session.call("step_simulation", DT)
		step3 += 1
		var post: Dictionary = session.call("get_bot_observation")
		if not bool(post["hoverboard_active"]) and not bool(post["game_over"]) and float(post["invuln_time"]) > 0.5:
			shield_saved = true
			break
		if bool(post["game_over"]):
			break
	_check(shield_saved, "hoverboard_shield_saves_crash", "steps=%d" % step3)

	# E) Wait for invuln to fade, crash directly -> GAME OVER + high score saved!
	var crashed := false
	var step4 := 0
	while step4 < SCENARIO_MAX_STEPS:
		var obs: Dictionary = session.call("get_bot_observation")
		if float(obs["invuln_time"]) > 0.0:
			_decide_and_act(session, obs)
		else:
			_steer_into_obstacle(session, obs)
		session.call("step_simulation", DT)
		step4 += 1
		var post: Dictionary = session.call("get_bot_observation")
		if bool(post["game_over"]):
			crashed = true
			break
	_check(crashed, "direct_crash_triggers_game_over", "steps=%d" % step4)
	_check(store.get_high_score() > 0, "high_score_persisted_on_game_over", "best=%d" % store.get_high_score())

	# F) Restart cleanly!
	session.call("inject_action", "restart")
	var r_obs: Dictionary = session.call("get_bot_observation")
	_check(not bool(r_obs["game_over"]) and gs.current_screen == gs.Screen.PLAYING, "restart_resumes_playing")
	_check(float(r_obs["distance"]) < 1.0 and int(r_obs["score"]) == 0 and int(r_obs["coins"]) == 0, "restart_resets_run_counters")

	_note("Lifecycle verified: revive_keys=%d->%d, shield_saved=%s, crashed=%s, best_saved=%d, restart_clean=true" % [
		start_keys, store.get_keys(), str(shield_saved), str(crashed), store.get_high_score()
	])


func _steer_into_obstacle(session: Node, obs: Dictionary) -> void:
	var cur := int(obs["lane"])
	var best_lane := cur
	var best_z := -9999.0
	for o: Dictionary in (obs["obstacles"] as Array):
		var t := str(o["type"])
		if t == "ramp":
			continue
		var fz := float(o["front_z"])
		if fz < -0.1 and fz > best_z:
			best_z = fz
			best_lane = int(o["lane"])
	_steer_toward(session, cur, best_lane)
