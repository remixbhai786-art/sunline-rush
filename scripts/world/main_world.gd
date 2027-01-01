extends Node3D
## Root controller for Sunline Rush 3D Golden-Hour Diorama & interactive camera presets.

const HUD_SCENE_PATH := "res://scenes/ui/hud_root.tscn"
const SWIPE_THRESHOLD_PX := 42.0

@onready var _world_env: WorldEnvironment = $WorldEnvironment
@onready var _sun_light: DirectionalLight3D = $SunLight
@onready var _fill_light: DirectionalLight3D = $FillLight
@onready var _camera: Camera3D = $MainCamera
@onready var _ui_layer: CanvasLayer = $UI

var _hero: HeroRig
var _diorama_root: Node3D
var _session: GameSession
var _coins: Array[Node3D] = []
var _coins_root: Node3D
var _showroom_podium: Node3D
var _podium_spinner: Node3D
var _moving_trains: Array[Dictionary] = []
var _beacons: Array[MeshInstance3D] = []
var _birds: Array[Dictionary] = []
var _dust: CPUParticles3D
var _env: Environment

var _anim_time: float = 0.0
var _cur_cam_pos: Vector3 = Vector3(1.45, 2.02, 6.10)
var _cur_cam_look: Vector3 = Vector3(0.0, 0.98, -2.50)
var _cur_cam_fov: float = 56.0
var _target_cam_pos: Vector3 = Vector3(1.45, 2.02, 6.10)
var _target_cam_look: Vector3 = Vector3(0.0, 0.98, -2.50)
var _target_cam_fov: float = 56.0

var _drag_active: bool = false
var _drag_start_x: float = 0.0
var _drag_last_x: float = 0.0
var _swipe_consumed: bool = false


func _ready() -> void:
	add_to_group("world_controller")
	_configure_environment_and_lights()
	_build_world_and_hero()
	_mount_hud_safely()
	_connect_signals()
	_apply_screen_state(GameState.current_screen, true)
	_apply_quality(str(SaveStore.get_setting("quality", "HIGH")))


func get_game_session() -> GameSession:
	return _session


func _configure_environment_and_lights() -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY

	var sky := Sky.new()
	var sky_shader := load("res://shaders/golden_sky.gdshader") as Shader
	if sky_shader != null:
		var sm := ShaderMaterial.new()
		sm.shader = sky_shader
		sky.sky_material = sm
	else:
		var psm := ProceduralSkyMaterial.new()
		psm.sky_top_color = Color("#2A4F8C")
		psm.sky_horizon_color = Color("#FFB06B")
		psm.ground_bottom_color = Color("#3A2E2E")
		psm.ground_horizon_color = Color("#B57B5D")
		sky.sky_material = psm
	_env.sky = sky

	# Exact Art Bible gl_compatibility settings (zero Forward+-only props!).
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_env.ambient_light_sky_contribution = 0.78
	_env.ambient_light_color = Color("#546896")
	_env.ambient_light_energy = 0.72

	_env.tonemap_mode = Environment.TONE_MAPPER_AGX
	_env.tonemap_exposure = 1.02
	_env.tonemap_agx_contrast = 1.24
	_env.tonemap_agx_white = 16.29

	_env.adjustment_enabled = true
	_env.adjustment_contrast = 1.09
	_env.adjustment_saturation = 1.20

	_env.fog_enabled = true
	_env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	_env.fog_light_color = Color("#FFAE68")
	_env.fog_light_energy = 0.85
	_env.fog_density = 0.0062
	_env.fog_sun_scatter = 0.35
	_env.fog_sky_affect = 0.06

	# LDR-safe simplified Compatibility glow (NO glow_levels or blend_mode!).
	_env.glow_enabled = true
	_env.glow_hdr_threshold = 1.15
	_env.glow_intensity = 0.38
	_env.glow_bloom = 0.06

	_world_env.environment = _env

	# Golden-hour 3/4 cross-light sun (~3500K).
	_sun_light.rotation_degrees = Vector3(-24.0, -38.0, 0.0)
	_sun_light.light_color = Color("#FFC18D")
	_sun_light.light_energy = 1.85
	_sun_light.shadow_enabled = true
	_sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun_light.directional_shadow_max_distance = 75.0
	_sun_light.directional_shadow_fade_start = 0.8
	_sun_light.shadow_bias = 0.04
	_sun_light.shadow_normal_bias = 1.2

	# Unshadowed cool cerulean fill/rim opposite the key sun for cinematic warm/cool separation.
	_fill_light.rotation_degrees = Vector3(-20.0, 148.0, 0.0)
	_fill_light.light_color = Color("#A8C6FF")
	_fill_light.light_energy = 0.32
	_fill_light.shadow_enabled = false

	# Depth precision guard for 24-bit non-reverse-Z Compatibility depth buffer.
	_camera.near = 0.20
	_camera.far = 260.0
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	_camera.current = true


func _build_world_and_hero() -> void:
	var built: Dictionary = WorldBuilder.build_world()
	_diorama_root = built["root"] as Node3D
	add_child(_diorama_root)
	_coins = built["coins"] as Array[Node3D]
	_coins_root = built["coins_root"] as Node3D
	_showroom_podium = built["showroom_podium"] as Node3D
	_podium_spinner = built["podium_spinner"] as Node3D
	_moving_trains = built["moving_trains"] as Array[Dictionary]
	_beacons = built["beacons"] as Array[MeshInstance3D]
	_birds = built["birds"] as Array[Dictionary]
	_dust = built["dust_particles"] as CPUParticles3D

	_hero = HeroRig.new()
	_hero.position = Vector3(0.0, WorldBuilder.SLEEPER_TOP_Y, 0.0)
	_hero.rotation.y = HeroRig.HERO_FACING_CAMERA_YAW
	add_child(_hero)
	_sync_hero_equipment(GameState.current_screen)
	_hero.set_target_lane(GameState.preview_lane)

	_session = GameSession.new()
	_session.name = "GameSession"
	_session.add_to_group("game_session")
	add_child(_session)
	_session.setup(_hero, _camera)


func _mount_hud_safely() -> void:
	_ui_layer.layer = 10
	if ResourceLoader.exists(HUD_SCENE_PATH):
		var packed := load(HUD_SCENE_PATH) as PackedScene
		if packed != null:
			var hud := packed.instantiate()
			_ui_layer.add_child(hud)


func _connect_signals() -> void:
	GameState.screen_changed.connect(_on_screen_changed)
	GameState.preview_lane_changed.connect(_on_preview_lane_changed)
	GameState.preview_skin_changed.connect(_on_preview_skin_changed)
	GameState.preview_board_changed.connect(_on_preview_board_changed)
	GameState.quality_changed.connect(_apply_quality)
	SaveStore.changed.connect(_on_save_changed)


func rotate_showroom(delta_deg: float) -> void:
	if _hero != null:
		_hero.add_yaw(deg_to_rad(delta_deg))


func _sync_hero_equipment(screen: GameState.Screen) -> void:
	if _hero == null:
		return
	if screen == GameState.Screen.SHOWROOM:
		_hero.apply_skin(SaveStore.get_skin_by_id(GameState.preview_skin_id))
		_hero.apply_board(SaveStore.get_board_by_id(GameState.preview_board_id))
	else:
		# Strictly display ONLY saved equipped skin & board outside Showroom (zero locked-skin leaks!).
		_hero.apply_skin(SaveStore.get_selected_skin())
		_hero.apply_board(SaveStore.get_selected_board())


func _on_screen_changed(new_screen: GameState.Screen, _prev_screen: GameState.Screen) -> void:
	_apply_screen_state(new_screen, false)


func _on_save_changed() -> void:
	if GameState.current_screen != GameState.Screen.SHOWROOM:
		_sync_hero_equipment(GameState.current_screen)


func _on_preview_lane_changed(lane: int) -> void:
	if _hero != null:
		_hero.set_target_lane(lane)


func _on_preview_skin_changed(skin_id: String) -> void:
	if _hero != null and GameState.current_screen == GameState.Screen.SHOWROOM:
		_hero.apply_skin(SaveStore.get_skin_by_id(skin_id))


func _on_preview_board_changed(board_id: String) -> void:
	if _hero != null and GameState.current_screen == GameState.Screen.SHOWROOM:
		_hero.apply_board(SaveStore.get_board_by_id(board_id))


func _apply_quality(quality: String) -> void:
	var vp := get_viewport()
	if quality == "LOW":
		_sun_light.shadow_enabled = false
		_env.glow_enabled = false
		_env.adjustment_enabled = false
		if vp != null:
			vp.msaa_3d = Viewport.MSAA_DISABLED
		if _dust != null:
			_dust.emitting = false
	elif quality == "MEDIUM":
		_sun_light.shadow_enabled = true
		_sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		_env.glow_enabled = true
		_env.adjustment_enabled = true
		if vp != null:
			vp.msaa_3d = Viewport.MSAA_2X
		if _dust != null:
			_dust.emitting = true
	else:
		_sun_light.shadow_enabled = true
		_sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		_env.glow_enabled = true
		_env.adjustment_enabled = true
		if vp != null:
			vp.msaa_3d = Viewport.MSAA_4X
		if _dust != null:
			_dust.emitting = true


func _apply_screen_state(screen: GameState.Screen, snap: bool) -> void:
	# Route active endless runner session vs Title/Showroom diorama cleanly.
	if screen == GameState.Screen.PLAYING:
		if _diorama_root != null:
			_diorama_root.visible = false
		if _session != null:
			if not _session.is_active() or _session.is_game_over():
				_sync_hero_equipment(screen)
				_session.start_new_run()
			else:
				_session.set_paused(false)
		return
	elif screen == GameState.Screen.GAME_OVER:
		if _diorama_root != null:
			_diorama_root.visible = false
		return
	elif screen == GameState.Screen.PAUSE:
		if _session != null and _session.is_active():
			if _diorama_root != null:
				_diorama_root.visible = false
			_session.set_paused(true)
			return
	elif screen == GameState.Screen.SETTINGS and _session != null and _session.is_active():
		if _diorama_root != null:
			_diorama_root.visible = false
		_session.set_paused(true)
		return

	# Returning to Title / Showroom / Upgrades / Missions / Track Preview.
	if _session != null and _session.is_active():
		_session.stop_and_hide()
	if _diorama_root != null:
		_diorama_root.visible = true

	var in_showroom := (screen == GameState.Screen.SHOWROOM)
	if _coins_root != null:
		_coins_root.visible = not in_showroom
	if _showroom_podium != null:
		_showroom_podium.visible = in_showroom

	if _hero != null:
		_hero.set_showroom_mode(in_showroom)
		_sync_hero_equipment(screen)
		match screen:
			GameState.Screen.TITLE:
				_hero.set_facing_mode(true, false)
			GameState.Screen.SHOWROOM:
				_hero.set_facing_mode(true, true)
			GameState.Screen.TRACK_PREVIEW:
				_hero.set_facing_mode(false, false)
				_hero.set_target_lane(GameState.preview_lane)
			GameState.Screen.PAUSE:
				pass
			_:
				_hero.set_facing_mode(true, false)

	_update_camera_targets(screen)
	if snap:
		_cur_cam_pos = _target_cam_pos
		_cur_cam_look = _target_cam_look
		_cur_cam_fov = _target_cam_fov
		_apply_camera_transform()


func _update_camera_targets(screen: GameState.Screen) -> void:
	match screen:
		GameState.Screen.TITLE:
			_target_cam_pos = Vector3(1.42, 2.06, 6.20)
			_target_cam_look = Vector3(0.0, 0.94, -2.60)
			_target_cam_fov = 56.0
		GameState.Screen.SHOWROOM:
			_target_cam_pos = Vector3(0.76, 1.56, 5.20)
			_target_cam_look = Vector3(0.0, 0.56, 0.0)
			_target_cam_fov = 44.0
		GameState.Screen.TRACK_PREVIEW:
			var px := _hero.get_lane_x() if _hero != null else 0.0
			_target_cam_pos = Vector3(px * 0.48, 3.92, 10.65)
			_target_cam_look = Vector3(px * 0.28, 1.48, -18.0)
			_target_cam_fov = 72.0
		GameState.Screen.PAUSE:
			_target_cam_pos = _cur_cam_pos
			_target_cam_look = _cur_cam_look
			_target_cam_fov = _cur_cam_fov
		_:
			_target_cam_pos = Vector3(2.45, 2.75, 6.40)
			_target_cam_look = Vector3(0.0, 1.35, -10.0)
			_target_cam_fov = 58.0


func _apply_camera_transform() -> void:
	_camera.fov = _cur_cam_fov
	_camera.look_at_from_position(_cur_cam_pos, _cur_cam_look, Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	if GameState.current_screen == GameState.Screen.TRACK_PREVIEW:
		if event.is_action_pressed("move_left"):
			var prev := GameState.preview_lane
			GameState.shift_preview_lane(-1)
			if GameState.preview_lane != prev:
				AudioBus.play("whoosh")
		elif event.is_action_pressed("move_right"):
			var prev := GameState.preview_lane
			GameState.shift_preview_lane(1)
			if GameState.preview_lane != prev:
				AudioBus.play("whoosh")
		elif event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				_drag_active = mb.pressed
				_drag_start_x = mb.position.x
				_swipe_consumed = false
		elif event is InputEventMouseMotion and _drag_active and not _swipe_consumed:
			var dx := (event as InputEventMouseMotion).position.x - _drag_start_x
			if absf(dx) >= SWIPE_THRESHOLD_PX:
				_swipe_consumed = true
				var dir := 1 if dx > 0.0 else -1
				var prev := GameState.preview_lane
				GameState.shift_preview_lane(dir)
				if GameState.preview_lane != prev:
					AudioBus.play("whoosh")
		elif event is InputEventScreenTouch:
			var st := event as InputEventScreenTouch
			_drag_active = st.pressed
			_drag_start_x = st.position.x
			_swipe_consumed = false
		elif event is InputEventScreenDrag and _drag_active and not _swipe_consumed:
			var dx := (event as InputEventScreenDrag).position.x - _drag_start_x
			if absf(dx) >= SWIPE_THRESHOLD_PX:
				_swipe_consumed = true
				var dir := 1 if dx > 0.0 else -1
				var prev := GameState.preview_lane
				GameState.shift_preview_lane(dir)
				if GameState.preview_lane != prev:
					AudioBus.play("whoosh")
	elif GameState.current_screen == GameState.Screen.SHOWROOM:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				_drag_active = mb.pressed
				_drag_last_x = mb.position.x
		elif event is InputEventMouseMotion and _drag_active:
			var mm := event as InputEventMouseMotion
			rotate_showroom((mm.position.x - _drag_last_x) * 0.55)
			_drag_last_x = mm.position.x
		elif event is InputEventScreenTouch:
			var st := event as InputEventScreenTouch
			_drag_active = st.pressed
			_drag_last_x = st.position.x
		elif event is InputEventScreenDrag and _drag_active:
			var sd := event as InputEventScreenDrag
			rotate_showroom((sd.position.x - _drag_last_x) * 0.55)
			_drag_last_x = sd.position.x


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if _session != null and _session.is_active():
		_anim_time += dt
		_animate_beacons()
		_animate_birds()
		return
	var is_paused := (GameState.current_screen == GameState.Screen.PAUSE)
	var is_preview := (GameState.current_screen == GameState.Screen.TRACK_PREVIEW)

	if not is_paused:
		_anim_time += dt
		if _hero != null:
			_hero.update_anim(dt, is_preview)
		_animate_coins(is_preview)
		_animate_moving_trains(dt, is_preview)
		_animate_beacons()
		_animate_birds()
		if _podium_spinner != null and GameState.current_screen == GameState.Screen.SHOWROOM:
			_podium_spinner.rotation.y = _anim_time * 0.52

	if not is_paused:
		_update_camera_targets(GameState.current_screen)
		var cam_w := 1.0 - exp(-7.5 * dt)
		_cur_cam_pos = _cur_cam_pos.lerp(_target_cam_pos, cam_w)
		_cur_cam_look = _cur_cam_look.lerp(_target_cam_look, cam_w)
		_cur_cam_fov = lerpf(_cur_cam_fov, _target_cam_fov, cam_w)
		# Subtle lively breathing motion on Title & Track Preview cameras.
		var breath_x := sin(_anim_time * 0.85) * (0.045 if is_preview else 0.03)
		var breath_y := cos(_anim_time * 1.15) * 0.025
		if GameState.current_screen == GameState.Screen.SHOWROOM:
			breath_x = 0.0
			breath_y = 0.0
		_camera.fov = _cur_cam_fov
		_camera.look_at_from_position(_cur_cam_pos + Vector3(breath_x, breath_y, 0.0), _cur_cam_look, Vector3.UP)


func _animate_coins(is_preview: bool) -> void:
	var spin_rate := 3.8 if is_preview else 2.8
	for coin: Node3D in _coins:
		var phase := float(coin.get_meta("phase", 0.0))
		var base_y := float(coin.get_meta("base_y", 1.0))
		coin.rotation.y = _anim_time * spin_rate + phase
		coin.position.y = base_y + sin(_anim_time * 3.0 + phase) * 0.095


func _animate_moving_trains(dt: float, is_preview: bool) -> void:
	var speed_mult := 1.35 if is_preview else 1.0
	for entry: Dictionary in _moving_trains:
		var node := entry["node"] as Node3D
		if node == null:
			continue
		var axis := str(entry["axis"])
		var speed := float(entry["speed"]) * speed_mult
		var min_v := float(entry["min"])
		var max_v := float(entry["max"])
		var dir := float(entry["dir"])
		if axis == "z":
			node.position.z += speed * dir * dt
			if node.position.z > max_v:
				node.position.z = min_v
		else:
			node.position.x += speed * dir * dt
			if node.position.x > max_v:
				node.position.x = min_v


func _animate_beacons() -> void:
	var pulse := 0.85 + 0.15 * sin(_anim_time * 4.5)
	for b: MeshInstance3D in _beacons:
		b.scale = Vector3(pulse, pulse, pulse)


func _animate_birds() -> void:
	for entry: Dictionary in _birds:
		var bird := entry["node"] as Node3D
		var wl := entry["wing_l"] as MeshInstance3D
		var wr := entry["wing_r"] as MeshInstance3D
		var origin := entry["origin"] as Vector3
		var amp := float(entry["amp"])
		var speed := float(entry["speed"])
		var phase := float(entry["phase"])
		var t := _anim_time * speed + phase
		bird.position.x = origin.x + sin(t) * amp
		bird.position.y = origin.y + cos(t * 1.4) * 1.15
		bird.position.z = origin.z + cos(t * 0.5) * 4.2
		bird.rotation.y = cos(t) * 0.45
		var flap := sin(_anim_time * 5.2 + phase * 2.0) * 24.0
		wl.rotation_degrees.z = 12.0 + flap
		wr.rotation_degrees.z = -12.0 - flap
