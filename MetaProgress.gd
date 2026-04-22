extends RefCounted
class_name MetaProgress

const SAVE_PATH := "user://meta_progress.json"
const UPGRADE_DEFS := {
	"starting_charge": {
		"title": "Резонансный Пояс",
		"description": "Каждый уровень даёт +1 стартовый заряд.",
		"base_cost": 5
	},
	"fog_ward": {
		"title": "Обет Тишины",
		"description": "Каждый уровень даёт +4 к лимиту Тумана в каждой комнате.",
		"base_cost": 6
	},
	"gold_cache": {
		"title": "Путевой Ларец",
		"description": "Каждый уровень даёт +10 стартового золота в забеге.",
		"base_cost": 4
	}
}

var memory := 0
var total_runs := 0
var total_room_clears := 0
var upgrades := {
	"starting_charge": 0,
	"fog_ward": 0,
	"gold_cache": 0
}


func load_or_create() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		save()
		return

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return

	var parsed = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		deserialize(parsed)


func save() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(serialize(), "\t"))


func add_memory(amount: int) -> void:
	memory = max(0, memory + amount)
	save()


func can_purchase(upgrade_id: String) -> bool:
	return memory >= get_upgrade_cost(upgrade_id)


func purchase_upgrade(upgrade_id: String) -> bool:
	if not UPGRADE_DEFS.has(upgrade_id):
		return false
	if not can_purchase(upgrade_id):
		return false

	memory -= get_upgrade_cost(upgrade_id)
	upgrades[upgrade_id] = int(upgrades.get(upgrade_id, 0)) + 1
	save()
	return true


func get_upgrade_cost(upgrade_id: String) -> int:
	var base_cost := int(UPGRADE_DEFS.get(upgrade_id, {}).get("base_cost", 5))
	var level := int(upgrades.get(upgrade_id, 0))
	return base_cost + level * 3


func get_run_modifiers() -> Dictionary:
	return {
		"starting_charges": int(upgrades.get("starting_charge", 0)),
		"fog_limit_bonus": int(upgrades.get("fog_ward", 0)) * 4,
		"starting_gold": int(upgrades.get("gold_cache", 0)) * 10
	}


func register_run_started() -> void:
	total_runs += 1
	save()


func register_room_clear() -> void:
	total_room_clears += 1
	save()


func serialize() -> Dictionary:
	return {
		"memory": memory,
		"total_runs": total_runs,
		"total_room_clears": total_room_clears,
		"upgrades": upgrades.duplicate(true)
	}


func deserialize(data: Dictionary) -> void:
	memory = int(data.get("memory", 0))
	total_runs = int(data.get("total_runs", 0))
	total_room_clears = int(data.get("total_room_clears", 0))
	upgrades = Dictionary(data.get("upgrades", upgrades)).duplicate(true)
