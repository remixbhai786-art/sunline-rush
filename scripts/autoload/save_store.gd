extends Node
## Persistent save store for Sunline Rush (coins, keys, skins, boards, upgrades, missions, settings).

signal changed

const SAVE_PATH := "user://sunline_rush_save.json"

const SKINS: Array[Dictionary] = [
	{
		"id": "sol",
		"name": "SOL BLAZE",
		"tag": "STARTER",
		"cost": 0,
		"jacket": Color("#FF5A26"),
		"accent": Color("#FFD644"),
		"pants": Color("#1D2E5E"),
		"cap": Color("#FF3B2F"),
		"skin": Color("#F2B892"),
		"shoes": Color("#FFFFFF"),
	},
	{
		"id": "cobalt",
		"name": "VOLT RUNNER",
		"tag": "STREET",
		"cost": 250,
		"jacket": Color("#00C2D1"),
		"accent": Color("#FF3B9A"),
		"pants": Color("#16213E"),
		"cap": Color("#111827"),
		"skin": Color("#C6865E"),
		"shoes": Color("#FF3B9A"),
	},
	{
		"id": "goldline",
		"name": "GOLDLINE ACE",
		"tag": "PRO",
		"cost": 500,
		"jacket": Color("#F5B700"),
		"accent": Color("#FFF8E1"),
		"pants": Color("#262040"),
		"cap": Color("#1F2937"),
		"skin": Color("#8D5524"),
		"shoes": Color("#F5B700"),
	},
	{
		"id": "crimson",
		"name": "NOVA PHANTOM",
		"tag": "ELITE",
		"cost": 900,
		"jacket": Color("#E11D48"),
		"accent": Color("#34D399"),
		"pants": Color("#18181B"),
		"cap": Color("#34D399"),
		"skin": Color("#F5CFA8"),
		"shoes": Color("#34D399"),
	},
]

const BOARDS: Array[Dictionary] = [
	{
		"id": "sunbeam",
		"name": "SUNBEAM MK-I",
		"perk": "BALANCED GLIDE",
		"cost": 0,
		"body": Color("#00D4E6"),
		"stripe": Color("#FFD644"),
		"glow": Color("#38BDF8"),
	},
	{
		"id": "flare",
		"name": "SOLAR FLARE",
		"perk": "SUPER JUMP",
		"cost": 300,
		"body": Color("#FF5A26"),
		"stripe": Color("#FFF176"),
		"glow": Color("#FB923C"),
	},
	{
		"id": "prism",
		"name": "PRISM DRIFT",
		"perk": "SPEED TRAIL",
		"cost": 650,
		"body": Color("#A855F7"),
		"stripe": Color("#2DD4BF"),
		"glow": Color("#E879F9"),
	},
]

const UPGRADES: Array[Dictionary] = [
	{"id": "magnet", "name": "COIN MAGNET", "desc": "Pull nearby coins", "base_cost": 100, "max_level": 5, "color": Color("#EF4444")},
	{"id": "jetpack", "name": "SOLAR JETPACK", "desc": "Sky rail boost", "base_cost": 150, "max_level": 5, "color": Color("#F59E0B")},
	{"id": "sneakers", "name": "AIR SNEAKERS", "desc": "Mega jump height", "base_cost": 120, "max_level": 5, "color": Color("#10B981")},
	{"id": "multiplier", "name": "SCORE X2", "desc": "Longer multiplier", "base_cost": 180, "max_level": 5, "color": Color("#3B82F6")},
]

const MISSIONS: Array[Dictionary] = [
	{"id": "welcome_kit", "title": "Claim Welcome Stash", "goal": 1, "reward": 200, "stat": "welcome_ready"},
	{"id": "inspect_skins", "title": "Preview 2 Runners in Showroom", "goal": 2, "reward": 120, "stat": "skins_previewed"},
	{"id": "test_lanes", "title": "Shift Lanes 3 Times on Track", "goal": 3, "reward": 150, "stat": "lane_shifts"},
	{"id": "buy_upgrade", "title": "Upgrade Any Gear Once", "goal": 1, "reward": 180, "stat": "upgrades_bought"},
]

var data: Dictionary = {}


func _ready() -> void:
	load_save()


func _defaults() -> Dictionary:
	return {
		"coins": 650,
		"keys": 5,
		"high_score": 0,
		"hoverboards": 3,
		"selected_skin": "sol",
		"owned_skins": ["sol"],
		"selected_board": "sunbeam",
		"owned_boards": ["sunbeam"],
		"upgrades": {"magnet": 1, "jetpack": 1, "sneakers": 1, "multiplier": 1},
		"stats": {
			"welcome_ready": 1,
			"skins_previewed": 1,
			"lane_shifts": 0,
			"upgrades_bought": 0,
			"runs_started": 0,
		},
		"claimed_missions": [],
		"settings": {
			"master_volume": 0.85,
			"sfx_volume": 0.90,
			"music_volume": 0.55,
			"muted": false,
			"quality": "HIGH",
			"haptics": true,
			"camera_shake": true,
		},
	}


func load_save() -> void:
	data = _defaults()
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	_merge_dict(data, parsed as Dictionary)


func _merge_dict(target: Dictionary, source: Dictionary) -> void:
	for k: Variant in source.keys():
		if target.has(k) and typeof(target[k]) == TYPE_DICTIONARY and typeof(source[k]) == TYPE_DICTIONARY:
			_merge_dict(target[k] as Dictionary, source[k] as Dictionary)
		else:
			target[k] = source[k]


func save() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()


func reset_progress() -> void:
	var keep_settings: Dictionary = (data.get("settings", {}) as Dictionary).duplicate(true)
	data = _defaults()
	data["settings"] = keep_settings
	save()
	changed.emit()


func get_coins() -> int:
	return int(data["coins"])


func get_keys() -> int:
	return int(data["keys"])


func get_high_score() -> int:
	return int(data["high_score"])


func get_hoverboards() -> int:
	return int(data["hoverboards"])


func add_coins(amount: int) -> void:
	data["coins"] = maxi(0, int(data["coins"]) + amount)
	save()
	changed.emit()


func increment_stat(stat_key: String, delta: int = 1) -> void:
	var stats: Dictionary = data["stats"]
	stats[stat_key] = int(stats.get(stat_key, 0)) + delta
	save()
	changed.emit()


func get_stat(stat_key: String) -> int:
	var stats: Dictionary = data["stats"]
	return int(stats.get(stat_key, 0))


func get_skin_by_id(skin_id: String) -> Dictionary:
	for s: Dictionary in SKINS:
		if s["id"] == skin_id:
			return s
	return SKINS[0]


func get_selected_skin() -> Dictionary:
	return get_skin_by_id(str(data["selected_skin"]))


func is_skin_owned(skin_id: String) -> bool:
	var owned: Array = data["owned_skins"]
	return owned.has(skin_id)


func buy_or_equip_skin(skin_id: String) -> bool:
	var skin := get_skin_by_id(skin_id)
	if is_skin_owned(skin_id):
		data["selected_skin"] = skin_id
		save()
		changed.emit()
		return true
	var cost := int(skin["cost"])
	if get_coins() < cost:
		return false
	data["coins"] = get_coins() - cost
	var owned: Array = data["owned_skins"]
	owned.append(skin_id)
	data["selected_skin"] = skin_id
	save()
	changed.emit()
	return true


func get_board_by_id(board_id: String) -> Dictionary:
	for b: Dictionary in BOARDS:
		if b["id"] == board_id:
			return b
	return BOARDS[0]


func get_selected_board() -> Dictionary:
	return get_board_by_id(str(data["selected_board"]))


func is_board_owned(board_id: String) -> bool:
	var owned: Array = data["owned_boards"]
	return owned.has(board_id)


func buy_or_equip_board(board_id: String) -> bool:
	var board := get_board_by_id(board_id)
	if is_board_owned(board_id):
		data["selected_board"] = board_id
		save()
		changed.emit()
		return true
	var cost := int(board["cost"])
	if get_coins() < cost:
		return false
	data["coins"] = get_coins() - cost
	var owned: Array = data["owned_boards"]
	owned.append(board_id)
	data["selected_board"] = board_id
	save()
	changed.emit()
	return true


func buy_hoverboard_pack(cost: int = 50) -> bool:
	if get_coins() < cost:
		return false
	data["coins"] = get_coins() - cost
	data["hoverboards"] = get_hoverboards() + 1
	save()
	changed.emit()
	return true


func get_upgrade_level(upgrade_id: String) -> int:
	var upgs: Dictionary = data["upgrades"]
	return int(upgs.get(upgrade_id, 1))


func get_upgrade_cost(upgrade_id: String) -> int:
	for u: Dictionary in UPGRADES:
		if u["id"] == upgrade_id:
			return int(u["base_cost"]) * get_upgrade_level(upgrade_id)
	return 9999


func get_upgrade_max_level(upgrade_id: String) -> int:
	for u: Dictionary in UPGRADES:
		if u["id"] == upgrade_id:
			return int(u["max_level"])
	return 5


func buy_upgrade(upgrade_id: String) -> bool:
	var lvl := get_upgrade_level(upgrade_id)
	if lvl >= get_upgrade_max_level(upgrade_id):
		return false
	var cost := get_upgrade_cost(upgrade_id)
	if get_coins() < cost:
		return false
	data["coins"] = get_coins() - cost
	var upgs: Dictionary = data["upgrades"]
	upgs[upgrade_id] = lvl + 1
	increment_stat("upgrades_bought", 1)
	save()
	changed.emit()
	return true


func is_mission_claimed(mission_id: String) -> bool:
	var claimed: Array = data["claimed_missions"]
	return claimed.has(mission_id)


func claim_mission(mission_id: String) -> int:
	if is_mission_claimed(mission_id):
		return 0
	for m: Dictionary in MISSIONS:
		if m["id"] == mission_id:
			var prog := get_stat(str(m["stat"]))
			if prog < int(m["goal"]):
				return 0
			var claimed: Array = data["claimed_missions"]
			claimed.append(mission_id)
			var reward := int(m["reward"])
			data["coins"] = get_coins() + reward
			save()
			changed.emit()
			return reward
	return 0


func get_setting(key: String, fallback: Variant = null) -> Variant:
	var settings: Dictionary = data["settings"]
	return settings.get(key, fallback)


func set_setting(key: String, value: Variant) -> void:
	var settings: Dictionary = data["settings"]
	settings[key] = value
	save()
	changed.emit()
