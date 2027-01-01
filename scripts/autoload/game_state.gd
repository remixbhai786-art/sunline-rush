extends Node
## Global state machine and signal bus for Sunline Rush Step 1-2 shell.

enum Screen {
	TITLE,
	TRACK_PREVIEW,
	PLAYING,
	GAME_OVER,
	SHOWROOM,
	UPGRADES,
	MISSIONS,
	SETTINGS,
	PAUSE,
}

signal screen_changed(new_screen: Screen, prev_screen: Screen)
signal preview_lane_changed(lane: int)
signal preview_skin_changed(skin_id: String)
signal preview_board_changed(board_id: String)
signal quality_changed(quality: String)
signal toast_requested(message: String, color: Color)

# Live gameplay HUD snapshot signals (bound by glass-ui & observers).
signal run_stats_changed(stats: Dictionary)
signal powerup_changed(powerups: Dictionary)
signal near_miss_triggered(combo: int, bonus: int)
signal game_over_triggered(summary: Dictionary)
signal play_action_requested(action: String)

var current_screen: Screen = Screen.TITLE
var previous_screen: Screen = Screen.TITLE
var _settings_return_screen: Screen = Screen.TITLE
var preview_lane: int = 0  # -1 left, 0 center, +1 right
var preview_skin_id: String = "sol"
var preview_board_id: String = "sunbeam"
var seen_skins: Dictionary = {"sol": true}
var is_run_active: bool = false
var last_run_summary: Dictionary = {}
var last_run_stats: Dictionary = {}


func _ready() -> void:
	reset_preview_to_equipped()


func go_to(next: Screen) -> void:
	if next == current_screen:
		return
	var prev := current_screen
	if next == Screen.SETTINGS and prev != Screen.SETTINGS:
		_settings_return_screen = prev
	previous_screen = prev
	current_screen = next
	if prev == Screen.SHOWROOM and next != Screen.SHOWROOM:
		reset_preview_to_equipped()
	if next == Screen.TRACK_PREVIEW:
		SaveStore.increment_stat("runs_started", 1)
	screen_changed.emit(current_screen, previous_screen)


func back_from_modal() -> void:
	if current_screen == Screen.SETTINGS:
		go_to(_settings_return_screen)
		return
	var target := previous_screen
	if target == Screen.SETTINGS or target == Screen.PAUSE:
		target = Screen.PAUSE if is_run_active else Screen.TITLE
	elif target == Screen.GAME_OVER:
		target = Screen.TITLE
	go_to(target)


func reset_preview_to_equipped() -> void:
	preview_skin_id = str(SaveStore.data.get("selected_skin", "sol"))
	preview_board_id = str(SaveStore.data.get("selected_board", "sunbeam"))
	preview_skin_changed.emit(preview_skin_id)
	preview_board_changed.emit(preview_board_id)


func request_action(action: String) -> void:
	play_action_requested.emit(action)


func emit_run_stats(stats: Dictionary) -> void:
	last_run_stats = stats
	run_stats_changed.emit(stats)


func emit_powerups(powerups: Dictionary) -> void:
	powerup_changed.emit(powerups)


func emit_near_miss(combo: int, bonus: int) -> void:
	near_miss_triggered.emit(combo, bonus)


func emit_game_over(summary: Dictionary) -> void:
	last_run_summary = summary
	game_over_triggered.emit(summary)


func shift_preview_lane(delta: int) -> void:
	var next := clampi(preview_lane + delta, -1, 1)
	if next != preview_lane:
		preview_lane = next
		SaveStore.increment_stat("lane_shifts", 1)
		preview_lane_changed.emit(preview_lane)


func set_preview_skin(skin_id: String) -> void:
	preview_skin_id = skin_id
	if not seen_skins.has(skin_id):
		seen_skins[skin_id] = true
		SaveStore.increment_stat("skins_previewed", 1)
	preview_skin_changed.emit(skin_id)


func set_preview_board(board_id: String) -> void:
	preview_board_id = board_id
	preview_board_changed.emit(board_id)


func apply_quality(quality: String) -> void:
	SaveStore.set_setting("quality", quality)
	quality_changed.emit(quality)


func show_toast(message: String, color: Color = Color("#FFD644")) -> void:
	toast_requested.emit(message, color)
