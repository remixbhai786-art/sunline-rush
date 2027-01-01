class_name GameSession
extends Node3D
## Complete endless runner simulation for Sunline Rush (Steps 3–6).
## Features zero-latency _input swipes, input buffer, coyote time, fast-fall slam-roll,
## moving R160 trains, climbable ramps, rooftops, 4 power-ups, hoverboard shield saves,
## near-miss combos, Inspector chaser, hitstop, trauma shake, FOV kick, SaveStore persistence,
## revive-with-key, and a clean read-only Bot API for automated QA playtesting.

const LANES: Array[float] = [-2.80, 0.0, 2.80]
const LANE_WIDTH := 2.80
const GROUND_Y := WorldBuilder.SLEEPER_TOP_Y
const TRAIN_ROOF_Y := ChunkStreamer.TRAIN_ROOF_Y
const SKY_COIN_Y := ChunkStreamer.SKY_COIN_Y

const START_SPEED := 16.0
const MAX_SPEED := 34.0
const SPEED_RAMP_SECONDS := 115.0
const GRAVITY := 34.0
const JUMP_VEL := 13.6
const SNEAKERS_JUMP_VEL := 17.6
const FAST_FALL_VEL := -28.0
const ROLL_DURATION := 0.72
const COYOTE_TIME := 0.10
const INPUT_BUFFER_TIME := 0.15
const STUMBLE_COOLDOWN := 6.5
const HITSTOP_DURATION := 0.045
const HOVERBOARD_DURATION := 30.0
const SWIPE_THRESHOLD_PX := 28.0
const DOUBLE_TAP_WINDOW := 0.30

var _hero: HeroRig
var _camera: Camera3D
var _chunks: ChunkStreamer
var _chaser: ChaserRig
var _fx: FxPool

var _running: bool = false
var _paused: bool = false
var _game_over: bool = false
var _run_time: float = 0.0
var _speed: float = START_SPEED
var _distance: float = 0.0
var _score: float = 0.0
var _run_coins: int = 0
var _near_misses: int = 0
var _powerups_collected: int = 0
var _coin_combo: int = 0
var _coin_combo_timer: float = 0.0
var _nm_combo: int = 0
var _nm_combo_timer: float = 0.0
var _base_multiplier: int = 1
var _high_score_start: int = 0
var _revives_used: int = 0
var _saved_this_death: bool = false

# Player kinematics
var _lane: int = 0
var _prev_lane: int = 0
var _player_y: float = GROUND_Y
var _vel_y: float = 0.0
var _current_ground_y: float = GROUND_Y
var _on_ground: bool = true
var _coyote_timer: float = 0.0
var _roll_timer: float = 0.0
var _jump_buffer: float = 0.0
var _roll_buffer: float = 0.0
var _stumble_heat: float = 0.0
var _invuln_timer: float = 0.0
var _hitstop_timer: float = 0.0
var _footstep_timer: float = 0.0
var _hud_emit_timer: float = 0.0
var _last_lane_shift_us: int = 0
var _pending_lane_shifts: int = 0
var _pending_near_misses: int = 0
var _pending_powerups: int = 0
var _death_reason: String = ""

# Active power-up timers & maxes
var _magnet_time: float = 0.0
var _magnet_max: float = 9.5
var _jetpack_time: float = 0.0
var _jetpack_max: float = 7.2
var _sneakers_time: float = 0.0
var _sneakers_max: float = 10.6
var _double_x_time: float = 0.0
var _double_x_max: float = 11.8
var _hoverboard_time: float = 0.0
var _was_jetpack: bool = false

# Camera juice
var _trauma: float = 0.0
var _cam_pos: Vector3 = Vector3(0.0, 4.1, 8.6)
var _cam_look: Vector3 = Vector3(0.0, 1.5, -16.0)
var _cam_fov: float = 66.0
var _shake_rng := RandomNumberGenerator.new()

# Touch / mouse instant swipe tracking
var _drag_active: bool = false
var _drag_start: Vector2 = Vector2.ZERO
var _swipe_consumed: bool = false
var _last_tap_ms: int = 0


func setup(hero: HeroRig, camera: Camera3D) -> void:
	_hero = hero
	_camera = camera
	_shake_rng.seed = 4477

	_chunks = ChunkStreamer.new()
	_chunks.visible = false
	add_child(_chunks)

	_chaser = ChaserRig.new()
	_chaser.visible = false
	add_child(_chaser)

	_fx = FxPool.new()
	_fx.visible = false
	add_child(_fx)

	GameState.play_action_requested.connect(_on_action_requested)


func is_active() -> bool:
	return _running


func is_game_over() -> bool:
	return _game_over


func start_new_run() -> void:
	_running = true
	_paused = false
	_game_over = false
	_saved_this_death = false
	_run_time = 0.0
	_speed = START_SPEED
	_distance = 0.0
	_score = 0.0
	_run_coins = 0
	_near_misses = 0
	_powerups_collected = 0
	_coin_combo = 0
	_coin_combo_timer = 0.0
	_nm_combo = 0
	_nm_combo_timer = 0.0
	_revives_used = 0
	_death_reason = ""
	_high_score_start = SaveStore.get_high_score()
	_base_multiplier = 1 + mini(SaveStore.get_upgrade_level("multiplier") - 1, 4)

	_lane = 0
	_prev_lane = 0
	_player_y = GROUND_Y
	_vel_y = 0.0
	_current_ground_y = GROUND_Y
	_on_ground = true
	_coyote_timer = COYOTE_TIME
	_roll_timer = 0.0
	_jump_buffer = 0.0
	_roll_buffer = 0.0
	_stumble_heat = 2.8  # Inspector starts close and drops back as you cruise!
	_invuln_timer = 0.0
	_hitstop_timer = 0.0
	_trauma = 0.0
	_hud_emit_timer = 0.0

	_magnet_time = 0.0
	_jetpack_time = 0.0
	_sneakers_time = 0.0
	_double_x_time = 0.0
	_hoverboard_time = 0.0
	_was_jetpack = false
	_drag_active = false
	_swipe_consumed = false

	_chunks.visible = true
	_chunks.reset_run()
	_fx.visible = true
	_fx.clear_all()
	_fx.prewarm()

	_hero.visible = true
	_hero.set_run_mode(true)
	_hero.set_lane_instant(0, 0.0)
	_hero.snap_x(0.0)
	_hero.position.y = GROUND_Y
	_hero.position.z = 0.0
	_hero.set_hoverboard_active(false)
	_hero.set_jetpack_active(false)
	_hero.set_sneakers_active(false)
	_hero.set_magnet_active(false)
	_hero.set_invuln_timer(0.0)
	_hero.set_motion_state("run", 0.0)

	_chaser.reset_chase(4.35, 0.0, GROUND_Y)

	_cam_pos = Vector3(0.0, 4.15, 8.65)
	_cam_look = Vector3(0.0, 1.48, -16.0)
	_cam_fov = 66.0

	SaveStore.increment_stat("runs_started", 1)
	GameState.is_run_active = true
	if AudioBus.has_method("set_ducked"):
		AudioBus.set_ducked(false)
	_sfx("launch")
	_sfx("whoosh", 0.02)
	_sfx("whistle")
	_emit_hud_snapshot()
	_emit_powerup_snapshot()


func stop_and_hide() -> void:
	_flush_pending_stats()
	_running = false
	_paused = false
	_game_over = false
	GameState.is_run_active = false
	_chunks.visible = false
	_chaser.visible = false
	_fx.visible = false
	_fx.clear_all()
	_hero.set_run_mode(false)
	_hero.position = Vector3(0.0, GROUND_Y, 0.0)
	if AudioBus.has_method("set_ducked"):
		AudioBus.set_ducked(false)


func set_paused(paused: bool) -> void:
	if not _running or _game_over:
		return
	if paused:
		_flush_pending_stats()
	_paused = paused
	if AudioBus.has_method("set_ducked"):
		AudioBus.set_ducked(paused)


func revive_with_key() -> bool:
	if not _game_over or SaveStore.get_keys() <= 0:
		return false
	SaveStore.data["keys"] = maxi(0, SaveStore.get_keys() - 1)
	SaveStore.save()
	SaveStore.changed.emit()

	_revives_used += 1
	_game_over = false
	_paused = false
	_saved_this_death = false
	_stumble_heat = 0.0
	_invuln_timer = 2.4
	_hitstop_timer = 0.0
	_trauma = 0.25
	_player_y = GROUND_Y
	_current_ground_y = GROUND_Y
	_vel_y = 0.0
	_on_ground = true
	_roll_timer = 0.0
	_chunks.clear_obstacles_near_player(-30.0, 8.0)
	_hero.position.y = GROUND_Y
	_hero.set_invuln_timer(2.4)
	_hero.set_motion_state("run", 0.0)
	_chaser.reset_chase(5.8, _hero.position.x, GROUND_Y)
	_fx.spawn_powerup_burst(Vector3(_hero.position.x, _player_y + 1.0, 0.0), Color("#38BDF8"))
	_sfx("board_on")
	if AudioBus.has_method("set_ducked"):
		AudioBus.set_ducked(false)
	GameState.go_to(GameState.Screen.PLAYING)
	_emit_hud_snapshot()
	return true


func activate_hoverboard() -> bool:
	if not _running or _paused or _game_over or _hoverboard_time > 0.0:
		return false
	if SaveStore.get_hoverboards() <= 0:
		_sfx("error")
		GameState.show_toast("NO HOVERBOARDS", Color("#FF5A5F"))
		return false
	SaveStore.data["hoverboards"] = maxi(0, SaveStore.get_hoverboards() - 1)
	SaveStore.save()
	SaveStore.changed.emit()

	_hoverboard_time = HOVERBOARD_DURATION
	_hero.set_hoverboard_active(true, false)
	_fx.spawn_powerup_burst(Vector3(_hero.position.x, _player_y + 0.9, 0.0), Color("#38BDF8"))
	_sfx("board_on")
	_trauma = maxf(_trauma, 0.16)
	_emit_powerup_snapshot()
	_emit_hud_snapshot()
	return true


# ---------------------------------------------------------------------------
# Zero-Latency Input Handling (_input executes immediately on threshold!)
# ---------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not _running:
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_ESCAPE or ke.keycode == KEY_P:
				if GameState.current_screen == GameState.Screen.PLAYING:
					GameState.go_to(GameState.Screen.PAUSE)
					get_viewport().set_input_as_handled()
				elif GameState.current_screen == GameState.Screen.PAUSE:
					GameState.go_to(GameState.Screen.PLAYING)
					get_viewport().set_input_as_handled()
				return
			if _game_over:
				if ke.keycode == KEY_1:
					revive_with_key()
				elif ke.keycode == KEY_R or ke.keycode == KEY_SPACE or ke.keycode == KEY_ENTER:
					start_new_run()
					GameState.go_to(GameState.Screen.PLAYING)
				return
			if _paused:
				return
			if event.is_action_pressed("move_left"):
				_try_lane_shift(-1)
				get_viewport().set_input_as_handled()
			elif event.is_action_pressed("move_right"):
				_try_lane_shift(1)
				get_viewport().set_input_as_handled()
			elif event.is_action_pressed("jump"):
				_queue_jump()
				get_viewport().set_input_as_handled()
			elif ke.keycode == KEY_S or ke.keycode == KEY_DOWN:
				_queue_roll()
				get_viewport().set_input_as_handled()
			elif ke.keycode == KEY_H or ke.keycode == KEY_E or ke.keycode == KEY_SHIFT:
				activate_hoverboard()
				get_viewport().set_input_as_handled()
		return

	if _paused or _game_over or GameState.current_screen != GameState.Screen.PLAYING:
		return

	# Touch screen zero-latency swipe!
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			var now_ms := Time.get_ticks_msec()
			if now_ms - _last_tap_ms < int(DOUBLE_TAP_WINDOW * 1000.0):
				activate_hoverboard()
				_last_tap_ms = 0
			else:
				_last_tap_ms = now_ms
			_drag_active = true
			_drag_start = st.position
			_swipe_consumed = false
		else:
			_drag_active = false
			_swipe_consumed = false
	elif event is InputEventScreenDrag and _drag_active and not _swipe_consumed:
		_process_drag((event as InputEventScreenDrag).position)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var now_ms := Time.get_ticks_msec()
				if now_ms - _last_tap_ms < int(DOUBLE_TAP_WINDOW * 1000.0):
					activate_hoverboard()
					_last_tap_ms = 0
				else:
					_last_tap_ms = now_ms
				_drag_active = true
				_drag_start = mb.position
				_swipe_consumed = false
			else:
				_drag_active = false
				_swipe_consumed = false
	elif event is InputEventMouseMotion and _drag_active and not _swipe_consumed:
		_process_drag((event as InputEventMouseMotion).position)


func _process_drag(pos: Vector2) -> void:
	var d := pos - _drag_start
	if d.length() < SWIPE_THRESHOLD_PX:
		return
	_swipe_consumed = true
	if absf(d.x) > absf(d.y):
		_try_lane_shift(1 if d.x > 0.0 else -1)
	else:
		if d.y < 0.0:
			_queue_jump()
		else:
			_queue_roll()


func _on_action_requested(action: String) -> void:
	match action:
		"start", "restart":
			start_new_run()
			GameState.go_to(GameState.Screen.PLAYING)
		"revive":
			revive_with_key()
		"hoverboard":
			activate_hoverboard()
		"pause":
			if _running and not _game_over:
				GameState.go_to(GameState.Screen.PAUSE)
		"resume":
			if _running and not _game_over:
				GameState.go_to(GameState.Screen.PLAYING)
		"home":
			stop_and_hide()
			GameState.go_to(GameState.Screen.TITLE)
		"showroom":
			stop_and_hide()
			GameState.go_to(GameState.Screen.SHOWROOM)
		"left", "right", "jump", "roll":
			inject_action(action)


func _flush_pending_stats() -> void:
	if _pending_lane_shifts <= 0 and _pending_near_misses <= 0 and _pending_powerups <= 0:
		return
	var stats: Dictionary = SaveStore.data["stats"]
	if _pending_lane_shifts > 0:
		stats["lane_shifts"] = int(stats.get("lane_shifts", 0)) + _pending_lane_shifts
		_pending_lane_shifts = 0
	if _pending_near_misses > 0:
		stats["near_misses"] = int(stats.get("near_misses", 0)) + _pending_near_misses
		_pending_near_misses = 0
	if _pending_powerups > 0:
		stats["powerups_collected"] = int(stats.get("powerups_collected", 0)) + _pending_powerups
		_pending_powerups = 0
	SaveStore.save()
	SaveStore.changed.emit()


func _try_lane_shift(delta_lane: int) -> void:
	var t0 := Time.get_ticks_usec()
	var next_lane := clampi(_lane + delta_lane, -1, 1)
	if next_lane != _lane:
		_prev_lane = _lane
		_lane = next_lane
		_hero.set_lane_instant(_lane, float(delta_lane))
		_sfx.call_deferred("whoosh", 0.07)
		_fx.spawn_dust(Vector3(_hero.position.x, _player_y + 0.1, 0.25), 0.72)
		_pending_lane_shifts += 1
	else:
		# Subtle bumper lean feel when swiping into corridor wall!
		_hero.set_lane_instant(_lane, float(delta_lane) * 0.45)
	_last_lane_shift_us = Time.get_ticks_usec() - t0


func _queue_jump() -> void:
	_jump_buffer = INPUT_BUFFER_TIME
	if _jetpack_time > 0.0:
		return
	if _on_ground or _coyote_timer > 0.0:
		_execute_jump()


func _execute_jump() -> void:
	_jump_buffer = 0.0
	_coyote_timer = 0.0
	_roll_timer = 0.0
	_on_ground = false
	_vel_y = SNEAKERS_JUMP_VEL if _sneakers_time > 0.0 else JUMP_VEL
	_hero.trigger_land_squash(0.45)
	_sfx("jump", 0.05)
	_fx.spawn_dust(Vector3(_hero.position.x, _player_y + 0.08, 0.15), 1.0)


func _queue_roll() -> void:
	if _jetpack_time > 0.0:
		return
	_roll_buffer = INPUT_BUFFER_TIME
	if not _on_ground:
		# Crisp fast-fall slam-roll canceling mid-air jump!
		_vel_y = minf(_vel_y, FAST_FALL_VEL)
		_roll_timer = ROLL_DURATION
		_roll_buffer = 0.0
		_sfx("roll", 0.05)
	else:
		_execute_roll()


func _execute_roll() -> void:
	_roll_buffer = 0.0
	_roll_timer = ROLL_DURATION
	_hero.trigger_land_squash(0.6)
	_sfx("roll", 0.05)
	_fx.spawn_dust(Vector3(_hero.position.x, _player_y + 0.08, 0.2), 1.1)


# ---------------------------------------------------------------------------
# Main Simulation Step
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not _running:
		return
	var dt := minf(delta, 0.05)

	if _paused:
		return

	if _game_over:
		_hero.update_run_anim(dt, 0.0, false)
		_chaser.update_chase(dt, _hero.position.x, _player_y, 0.0, 6.0, true, false)
		_trauma = maxf(0.0, _trauma - dt * 2.2)
		_update_camera(dt)
		_fx.update_fx(dt, 0.0, Vector3(_hero.position.x, _player_y, 0.0), false)
		return

	if _hitstop_timer > 0.0:
		_hitstop_timer = maxf(0.0, _hitstop_timer - dt)
		_trauma = maxf(0.0, _trauma - dt * 0.8)
		_update_camera(dt)
		return

	step_simulation(dt)


func step_simulation(dt: float) -> void:
	_run_time += dt
	var diff_01 := clampf(_run_time / SPEED_RAMP_SECONDS, 0.0, 1.0)
	var target_speed := lerpf(START_SPEED, MAX_SPEED, diff_01)
	if _jetpack_time > 0.0:
		target_speed = maxf(target_speed + 7.5, 29.0)
	_speed = lerpf(_speed, target_speed, 1.0 - exp(-2.2 * dt))

	var dist_step := _speed * dt
	_distance += dist_step
	var mult := _current_multiplier()
	_score += dist_step * float(mult)

	# Decay timers.
	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - dt)
	if _stumble_heat > 0.0:
		_stumble_heat = maxf(0.0, _stumble_heat - dt)
	if _coin_combo_timer > 0.0:
		_coin_combo_timer = maxf(0.0, _coin_combo_timer - dt)
		if _coin_combo_timer <= 0.0:
			_coin_combo = 0
	if _nm_combo_timer > 0.0:
		_nm_combo_timer = maxf(0.0, _nm_combo_timer - dt)
		if _nm_combo_timer <= 0.0:
			_nm_combo = 0
	if _jump_buffer > 0.0:
		_jump_buffer = maxf(0.0, _jump_buffer - dt)
	if _roll_buffer > 0.0:
		_roll_buffer = maxf(0.0, _roll_buffer - dt)
	if _roll_timer > 0.0:
		_roll_timer = maxf(0.0, _roll_timer - dt)

	# Update power-up durations.
	var pw_changed := false
	if _magnet_time > 0.0:
		_magnet_time = maxf(0.0, _magnet_time - dt)
		if _magnet_time <= 0.0:
			_hero.set_magnet_active(false)
			pw_changed = true
	if _sneakers_time > 0.0:
		_sneakers_time = maxf(0.0, _sneakers_time - dt)
		if _sneakers_time <= 0.0:
			_hero.set_sneakers_active(false)
			pw_changed = true
	if _double_x_time > 0.0:
		_double_x_time = maxf(0.0, _double_x_time - dt)
		if _double_x_time <= 0.0:
			pw_changed = true
	if _hoverboard_time > 0.0:
		_hoverboard_time = maxf(0.0, _hoverboard_time - dt)
		_hero.set_hoverboard_active(_hoverboard_time > 0.0, _hoverboard_time < 3.0)
		if _hoverboard_time <= 0.0:
			pw_changed = true
	if _jetpack_time > 0.0:
		_jetpack_time = maxf(0.0, _jetpack_time - dt)
		_was_jetpack = true
		if _jetpack_time <= 0.0:
			_hero.set_jetpack_active(false)
			_fx.set_jetpack_trail(false, Vector3.ZERO)
			_chunks.clear_obstacles_near_player(-30.0, 6.0)
			_invuln_timer = maxf(_invuln_timer, 1.5)
			_vel_y = -6.0
			_on_ground = false
			pw_changed = true

	# Move endless world & stream ahead!
	_chunks.update_stream(dt, _speed, _run_time, diff_01)

	# Vertical kinematics & surface tracking (ground, inclined ramp, train roof, jetpack sky lane).
	if _jetpack_time > 0.0:
		_player_y = lerpf(_player_y, SKY_COIN_Y, 1.0 - exp(-6.0 * dt))
		_vel_y = 0.0
		_on_ground = false
		_current_ground_y = GROUND_Y
		_hero.set_motion_state("jetpack", _player_y - GROUND_Y)
		_fx.set_jetpack_trail(true, Vector3(_hero.position.x, _player_y + 0.55, 0.35))
	else:
		_fx.set_jetpack_trail(false, Vector3.ZERO)
		var support_y := _sample_support_ground_y(_hero.position.x, _player_y)
		var was_on_ground := _on_ground
		_current_ground_y = support_y

		if not _on_ground or _player_y > support_y + 0.08:
			_vel_y -= GRAVITY * dt
			_player_y += _vel_y * dt
			if _player_y <= support_y:
				_player_y = support_y
				var impact := clampf(-_vel_y / 22.0, 0.3, 1.3)
				_vel_y = 0.0
				_on_ground = true
				_coyote_timer = COYOTE_TIME
				if not was_on_ground:
					_hero.trigger_land_squash(impact)
					_sfx("land", 0.06)
					_fx.spawn_dust(Vector3(_hero.position.x, _player_y + 0.08, 0.0), 1.0 + impact * 0.5)
					if _roll_buffer > 0.0:
						_execute_roll()
					elif _jump_buffer > 0.0:
						_execute_jump()
			else:
				_on_ground = false
				_coyote_timer = maxf(0.0, _coyote_timer - dt)
		else:
			_player_y = lerpf(_player_y, support_y, 1.0 - exp(-28.0 * dt))
			_vel_y = 0.0
			_on_ground = true
			_coyote_timer = COYOTE_TIME
			if _jump_buffer > 0.0:
				_execute_jump()
			elif _roll_buffer > 0.0:
				_execute_roll()

		if _roll_timer > 0.0:
			_hero.set_motion_state("roll", _player_y - support_y)
		elif not _on_ground:
			_hero.set_motion_state("jump" if _vel_y >= 0.0 else "fall", _player_y - support_y)
		else:
			_hero.set_motion_state("run", 0.0)
			# Periodic soft footstep dust puff when sprinting on foot!
			if _hoverboard_time <= 0.0:
				_footstep_timer += dt * (_speed / 16.0)
				if _footstep_timer >= 0.24:
					_footstep_timer = 0.0
					_fx.spawn_dust(Vector3(_hero.position.x, _player_y + 0.06, 0.22), 0.48)

	_hero.position.y = _player_y
	_hero.set_invuln_timer(_invuln_timer)
	_hero.update_run_anim(dt, _speed, false)

	_check_obstacles_and_near_misses()
	_check_coins_and_magnet(dt)
	_check_powerups()

	_chaser.update_chase(dt, _hero.position.x, _player_y, _speed, _stumble_heat, false, false)
	_trauma = maxf(0.0, _trauma - dt * 1.9)
	_update_camera(dt)
	var fx_boost := (_jetpack_time > 0.0) or (not _on_ground and _vel_y > 3.5)
	_fx.update_fx(dt, _speed, Vector3(_hero.position.x, _player_y, 0.0), fx_boost)

	_hud_emit_timer += dt
	if _hud_emit_timer >= 0.06 or pw_changed:
		_hud_emit_timer = 0.0
		_emit_hud_snapshot()
		if _magnet_time > 0.0 or _jetpack_time > 0.0 or _sneakers_time > 0.0 or _double_x_time > 0.0 or _hoverboard_time > 0.0 or pw_changed:
			_emit_powerup_snapshot()


func _sample_support_ground_y(hx: float, hy: float) -> float:
	var best_y := GROUND_Y
	for o: Dictionary in _chunks.obstacles:
		if bool(o["hit_consumed"]):
			continue
		var o_type := str(o["type"])
		if o_type != "ramp" and o_type != "train_static" and o_type != "train_moving":
			continue
		if absf(hx - float(o["x"])) > float(o["half_w"]) + 0.14:
			continue
		var oz := float(o["z"])
		var hlen := float(o["half_len"])
		if o_type == "ramp":
			if 0.0 <= oz + hlen + 0.4 and 0.0 >= oz - hlen - 0.5:
				var z_near := oz + hlen
				var t := clampf((z_near - 0.0) / maxf(hlen * 2.0, 0.01), 0.0, 1.0)
				var ry := lerpf(GROUND_Y, TRAIN_ROOF_Y, t)
				if hy + 1.15 >= ry:
					best_y = maxf(best_y, ry)
		else:
			if 0.0 <= oz + hlen + 0.25 and 0.0 >= oz - hlen - 0.25:
				if hy >= TRAIN_ROOF_Y - 0.72:
					best_y = maxf(best_y, TRAIN_ROOF_Y)
	return best_y


func _check_obstacles_and_near_misses() -> void:
	if _jetpack_time > 0.0:
		return
	var hx := _hero.position.x
	var hero_top := _player_y + (0.82 if _roll_timer > 0.0 else 1.68)
	var hero_bot := _player_y + 0.06

	for o: Dictionary in _chunks.obstacles:
		if bool(o["hit_consumed"]):
			continue
		var o_type := str(o["type"])
		if o_type == "ramp":
			continue
		var oz := float(o["z"])
		var hlen := float(o["half_len"])
		var ox := float(o["x"])
		var hw := float(o["half_w"])
		var dx := absf(hx - ox)
		var front_z := oz + hlen
		var back_z := oz - hlen

		# Near-miss reward when whipping cleanly past an obstacle side OR clearing a barrier!
		if not bool(o["near_miss_awarded"]) and back_z > 0.25:
			var side_close := dx > hw and dx < hw + 2.05 and absf(back_z) < 2.2
			var clear_low := o_type == "barrier_low" and dx <= hw and hero_bot > float(o["top_y"]) - 0.08
			var clear_high := o_type == "barrier_high" and dx <= hw and _roll_timer > 0.0
			if side_close or clear_low or clear_high:
				o["near_miss_awarded"] = true
				_award_near_miss()

		# Z overlap with player body slice (-0.38..+0.38).
		if front_z < -0.38 or back_z > 0.38:
			continue

		if dx >= hw + 0.24:
			continue

		# Vertical clearance check!
		if o_type == "barrier_high":
			# Open roll-under gap below under_y = 1.18 m!
			if hero_top <= float(o["under_y"]):
				continue
		elif o_type == "barrier_low":
			if hero_bot >= float(o["top_y"]) - 0.14:
				continue
		else:
			# Train: standing or landing on roof is safe!
			if hero_bot >= TRAIN_ROOF_Y - 0.72:
				continue

		# We hit an obstacle!
		if _invuln_timer > 0.0:
			continue

		# Distinguish side-glance stumble vs direct frontal impact!
		var side_glance := (front_z - 0.38 > 1.2) and (dx > hw - 0.36) and (o_type == "train_static" or o_type == "train_moving")
		_handle_collision(o, side_glance)
		if _game_over or _invuln_timer > 0.0:
			return


func _award_near_miss() -> void:
	_near_misses += 1
	_nm_combo = _nm_combo + 1 if _nm_combo_timer > 0.0 else 1
	_nm_combo_timer = 4.0
	var bonus := 25 * _nm_combo
	_score += float(bonus)
	_pending_near_misses += 1
	_sfx("near_miss", 0.05)
	_fx.spawn_ring(Vector3(_hero.position.x, _player_y + 1.0, 0.0), Color("#FFD644"), 2.1, 0.32, true)
	GameState.emit_near_miss(_nm_combo, bonus)


func _handle_collision(obs: Dictionary, side_glance: bool) -> void:
	obs["hit_consumed"] = true
	_hitstop_timer = HITSTOP_DURATION
	_trauma = maxf(_trauma, 0.65)

	# Hoverboard shield ALWAYS saves the player from any crash!
	if _hoverboard_time > 0.0:
		_hoverboard_time = 0.0
		_hero.trigger_shield_pop()
		_fx.spawn_shield_shatter(Vector3(_hero.position.x, _player_y + 1.05, 0.0))
		_chunks.clear_obstacles_near_player(-26.0, 8.0)
		_invuln_timer = 1.65
		_stumble_heat = 0.0
		_sfx("shield_break")
		_emit_powerup_snapshot()
		_emit_hud_snapshot()
		return

	# Side-glance stumble -> bounce back to prev lane; 2nd stumble within cooldown -> CAUGHT!
	if side_glance and _stumble_heat <= 0.15:
		_stumble_heat = STUMBLE_COOLDOWN
		_lane = _prev_lane
		_hero.set_lane_instant(_lane, 0.0)
		_hero.trigger_stumble()
		_speed = maxf(START_SPEED, _speed * 0.80)
		_invuln_timer = 0.55
		_sfx("stumble")
		_sfx("whistle")
		_fx.spawn_dust(Vector3(_hero.position.x, _player_y + 0.35, 0.0), 1.4)
		return

	# Direct hit or 2nd stumble -> Game Over!
	var reason := "CAUGHT BY INSPECTOR"
	if not side_glance:
		match str(obs["type"]):
			"train_static":
				reason = "HIT A PARKED TRAIN"
			"train_moving":
				reason = "HIT AN ONCOMING TRAIN"
			"barrier_low":
				reason = "CLIPPED A BARRIER"
			"barrier_high":
				reason = "HIT AN OVERHEAD SIGN"
			_:
				reason = "CRASHED ON THE TRACK"
	_trigger_game_over(reason)


func _trigger_game_over(reason: String) -> void:
	if _game_over:
		return
	_game_over = true
	_death_reason = reason
	_hero.set_motion_state("caught", _player_y - _current_ground_y)
	_sfx("stumble")
	_sfx("gameover")
	if AudioBus.has_method("set_ducked"):
		AudioBus.set_ducked(true)

	var final_score := int(_score)
	var is_new_best := final_score > _high_score_start
	if not _saved_this_death:
		_saved_this_death = true
		if is_new_best:
			SaveStore.data["high_score"] = final_score
			_high_score_start = final_score
		SaveStore.data["coins"] = SaveStore.get_coins() + _run_coins
		var stats: Dictionary = SaveStore.data["stats"]
		stats["runs_completed"] = int(stats.get("runs_completed", 0)) + 1
		stats["coins_collected"] = int(stats.get("coins_collected", 0)) + _run_coins
		stats["best_distance"] = maxi(int(stats.get("best_distance", 0)), int(_distance))
		stats["lane_shifts"] = int(stats.get("lane_shifts", 0)) + _pending_lane_shifts
		stats["near_misses"] = int(stats.get("near_misses", 0)) + _pending_near_misses
		stats["powerups_collected"] = int(stats.get("powerups_collected", 0)) + _pending_powerups
		_pending_lane_shifts = 0
		_pending_near_misses = 0
		_pending_powerups = 0
		SaveStore.save()
		SaveStore.changed.emit()

	var summary := {
		"score": final_score,
		"high_score": SaveStore.get_high_score(),
		"is_new_best": is_new_best,
		"coins": _run_coins,
		"distance": int(_distance),
		"near_misses": _near_misses,
		"powerups_collected": _powerups_collected,
		"can_revive": SaveStore.get_keys() > 0,
		"keys": SaveStore.get_keys(),
		"reason": _death_reason,
	}
	GameState.emit_game_over(summary)
	GameState.go_to(GameState.Screen.GAME_OVER)
	_emit_hud_snapshot()


func _check_coins_and_magnet(dt: float) -> void:
	var hx := _hero.position.x
	var hy := _player_y + 0.95
	var magnet_on := _magnet_time > 0.0
	for c: Dictionary in _chunks.coins:
		if bool(c["collected"]):
			continue
		var cx := float(c["x"])
		var cy := float(c["y"])
		var cz := float(c["z"])
		if magnet_on and cz > -14.0 and cz < 3.0 and absf(cy - hy) < 6.5:
			var w := 1.0 - exp(-15.0 * dt)
			cx = lerpf(cx, hx, w)
			cy = lerpf(cy, hy, w)
			cz = lerpf(cz, 0.0, w)
			c["x"] = cx
			c["y"] = cy
			c["z"] = cz
		var dist_sq := (cx - hx) * (cx - hx) + (cy - hy) * (cy - hy) + cz * cz
		if dist_sq < 1.55 * 1.55:
			c["collected"] = true
			var n := c["node"] as Node3D
			if is_instance_valid(n):
				n.visible = false
			_run_coins += 1
			_score += float(2 * _current_multiplier())
			_coin_combo = mini(_coin_combo + 1, 16)
			_coin_combo_timer = 1.4
			_fx.spawn_coin_burst(Vector3(cx, cy, cz))
			_sfx_coin(_coin_combo)


func _check_powerups() -> void:
	var hx := _hero.position.x
	var hy := _player_y + 1.0
	for p: Dictionary in _chunks.powerups:
		if bool(p["collected"]):
			continue
		var px := float(p["x"])
		var py := float(p["base_y"])
		var pz := float(p["z"])
		var dist_sq := (px - hx) * (px - hx) + (py - hy) * (py - hy) + pz * pz
		if dist_sq < 1.75 * 1.75:
			p["collected"] = true
			var n := p["node"] as Node3D
			if is_instance_valid(n):
				n.visible = false
			_activate_powerup(str(p["type"]), Vector3(px, py, pz))


func _activate_powerup(p_type: String, pos: Vector3) -> void:
	_powerups_collected += 1
	_pending_powerups += 1
	_sfx("powerup")
	match p_type:
		"magnet":
			_magnet_max = 8.0 + float(SaveStore.get_upgrade_level("magnet")) * 1.5
			_magnet_time = _magnet_max
			_hero.set_magnet_active(true)
			_fx.spawn_powerup_burst(pos, Color("#FF4D6D"))
			GameState.show_toast("COIN MAGNET!", Color("#FF6B8A"))
		"jetpack":
			_jetpack_max = 6.0 + float(SaveStore.get_upgrade_level("jetpack")) * 1.2
			_jetpack_time = _jetpack_max
			_hero.set_jetpack_active(true)
			_chunks.activate_jetpack_sky_coins(_jetpack_max, maxf(_speed + 7.5, 29.0))
			_fx.spawn_powerup_burst(pos, Color("#FF9A1F"))
			GameState.show_toast("SOLAR JETPACK!", Color("#FFB347"))
		"sneakers":
			_sneakers_max = 9.0 + float(SaveStore.get_upgrade_level("sneakers")) * 1.6
			_sneakers_time = _sneakers_max
			_hero.set_sneakers_active(true)
			_fx.spawn_powerup_burst(pos, Color("#34D399"))
			GameState.show_toast("AIR SNEAKERS!", Color("#34D399"))
		"double_x":
			_double_x_max = 10.0 + float(SaveStore.get_upgrade_level("multiplier")) * 1.8
			_double_x_time = _double_x_max
			_fx.spawn_powerup_burst(pos, Color("#38BDF8"))
			GameState.show_toast("SCORE 2X!", Color("#5CEEFF"))
	_emit_powerup_snapshot()
	_emit_hud_snapshot()


func _current_multiplier() -> int:
	return _base_multiplier * (2 if _double_x_time > 0.0 else 1)


func _update_camera(dt: float) -> void:
	var hx := _hero.position.x
	var is_jet := _jetpack_time > 0.0
	var cam_y_offset := 3.55 if not is_jet else 2.25
	var target_pos := Vector3(hx * 0.56, _player_y + cam_y_offset, 8.65 if not is_jet else 9.85)
	var target_look := Vector3(hx * 0.34, _player_y + (1.35 if not is_jet else 0.85), -16.0)
	var speed_t := clampf((_speed - START_SPEED) / (MAX_SPEED - START_SPEED), 0.0, 1.0)
	var target_fov := lerpf(66.0, 82.0, speed_t)
	if is_jet:
		target_fov = maxf(target_fov, 80.0)

	var w := 1.0 - exp(-8.5 * dt)
	_cam_pos = _cam_pos.lerp(target_pos, w)
	_cam_look = _cam_look.lerp(target_look, w)
	_cam_fov = lerpf(_cam_fov, target_fov, w)

	var shake_on := bool(SaveStore.get_setting("camera_shake", true))
	var shake_vec := Vector3.ZERO
	if shake_on and _trauma > 0.001:
		var amp := _trauma * _trauma * 0.55
		shake_vec = Vector3(
			_shake_rng.randf_range(-amp, amp),
			_shake_rng.randf_range(-amp, amp),
			0.0
		)
	_camera.fov = _cam_fov
	_camera.look_at_from_position(_cam_pos + shake_vec, _cam_look, Vector3.UP)


func _emit_hud_snapshot() -> void:
	GameState.emit_run_stats({
		"score": int(_score),
		"distance": int(_distance),
		"coins": _run_coins,
		"multiplier": _current_multiplier(),
		"base_multiplier": _base_multiplier,
		"speed": _speed,
		"combo": _nm_combo,
		"boards": SaveStore.get_hoverboards(),
		"hoverboard_active": _hoverboard_time > 0.0,
		"hoverboard_time": _hoverboard_time,
		"keys": SaveStore.get_keys(),
		"high_score": maxi(SaveStore.get_high_score(), int(_score)),
		"is_new_best": int(_score) > _high_score_start,
		"elapsed": _run_time,
		"chaser_dist": _chaser.get_distance_behind(),
	})


func _emit_powerup_snapshot() -> void:
	GameState.emit_powerups({
		"magnet": _magnet_time,
		"jetpack": _jetpack_time,
		"sneakers": _sneakers_time,
		"double_x": _double_x_time,
		"hoverboard": _hoverboard_time,
		"magnet_max": _magnet_max,
		"jetpack_max": _jetpack_max,
		"sneakers_max": _sneakers_max,
		"double_x_max": _double_x_max,
		"hoverboard_max": HOVERBOARD_DURATION,
	})


func _sfx(name_key: String, jitter: float = 0.04) -> void:
	if AudioBus != null and AudioBus.has_method("play"):
		AudioBus.call_deferred("play", name_key, jitter)


func _sfx_coin(step: int) -> void:
	if AudioBus != null and AudioBus.has_method("play_coin"):
		AudioBus.call_deferred("play_coin", step)
	else:
		_sfx("coin", 0.05)


# ---------------------------------------------------------------------------
# Public Bot API (for qa-playtester AI playtest bot — strictly read-only obs!)
# ---------------------------------------------------------------------------

func get_bot_observation() -> Dictionary:
	var obs_list: Array[Dictionary] = []
	for o: Dictionary in _chunks.obstacles:
		if bool(o["hit_consumed"]):
			continue
		var oz := float(o["z"])
		var hlen := float(o["half_len"])
		var back_cutoff := 10.0 if str(o["type"]) == "ramp" else 4.0
		if oz - hlen > back_cutoff or oz + hlen < -85.0:
			continue
		obs_list.append({
			"type": str(o["type"]),
			"lane": int(o["lane"]),
			"z": oz,
			"front_z": oz + hlen,
			"back_z": oz - hlen,
			"top_y": float(o["top_y"]),
			"under_y": float(o["under_y"]),
			"extra_speed": float(o["extra_speed"]),
		})
	obs_list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["front_z"]) > float(b["front_z"]))

	var coins_ahead: Array[Dictionary] = []
	for c: Dictionary in _chunks.coins:
		if bool(c["collected"]):
			continue
		var cz := float(c["z"])
		if cz < 2.0 and cz > -40.0:
			coins_ahead.append({"lane": int(c["lane"]), "y": float(c["y"]), "z": cz})

	var pw_ahead: Array[Dictionary] = []
	for p: Dictionary in _chunks.powerups:
		if bool(p["collected"]):
			continue
		var pz := float(p["z"])
		if pz < 2.0 and pz > -60.0:
			pw_ahead.append({"type": str(p["type"]), "lane": int(p["lane"]), "y": float(p["base_y"]), "z": pz})

	return {
		"active": _running,
		"game_over": _game_over,
		"paused": _paused,
		"lane": _lane,
		"target_lane": _hero.get_target_lane(),
		"x": _hero.position.x,
		"y": _player_y,
		"vel_y": _vel_y,
		"ground_y": _current_ground_y,
		"on_ground": _on_ground,
		"rolling": _roll_timer > 0.0,
		"speed": _speed,
		"distance": _distance,
		"score": int(_score),
		"coins": _run_coins,
		"multiplier": _current_multiplier(),
		"combo": _nm_combo,
		"near_misses": _near_misses,
		"powerups_collected": _powerups_collected,
		"stumble_heat": _stumble_heat,
		"chaser_dist": _chaser.get_distance_behind(),
		"invuln_time": _invuln_timer,
		"boards": SaveStore.get_hoverboards(),
		"hoverboard_active": _hoverboard_time > 0.0,
		"magnet_time": _magnet_time,
		"jetpack_time": _jetpack_time,
		"sneakers_time": _sneakers_time,
		"double_x_time": _double_x_time,
		"keys": SaveStore.get_keys(),
		"waves_spawned": _chunks.get_waves_spawned(),
		"fairness_violations": _chunks.get_fairness_violations(),
		"obstacles": obs_list,
		"coins_ahead": coins_ahead,
		"powerups_ahead": pw_ahead,
		"last_lane_shift_us": _last_lane_shift_us,
		"death_reason": _death_reason,
	}


func inject_action(action: String) -> int:
	var t0 := Time.get_ticks_usec()
	match action:
		"left":
			_try_lane_shift(-1)
		"right":
			_try_lane_shift(1)
		"jump":
			_queue_jump()
		"roll":
			_queue_roll()
		"hoverboard":
			activate_hoverboard()
		"revive":
			revive_with_key()
		"restart":
			start_new_run()
			GameState.go_to(GameState.Screen.PLAYING)
		"pause":
			set_paused(true)
			GameState.go_to(GameState.Screen.PAUSE)
		"resume":
			set_paused(false)
			GameState.go_to(GameState.Screen.PLAYING)
	return Time.get_ticks_usec() - t0
