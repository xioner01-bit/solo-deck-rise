extends RefCounted
class_name MetaProgress

const SAVE_PATH := "user://meta_progress.json"
const UPGRADE_DEFS := {
	"starting_charge": {
		"title": "Резонансный Пояс",
		"description": "Каждый уровень даёт +1 стартовый заряд.",
		"branch": "Пути",
		"base_cost": 5
	},
	"fog_ward": {
		"title": "Обет Тишины",
		"description": "Каждый уровень даёт +4 к лимиту Тумана во всех комнатах.",
		"branch": "Ритм",
		"base_cost": 6
	},
	"gold_cache": {
		"title": "Путевой Ларец",
		"description": "Каждый уровень даёт +10 стартовой Благодати в забеге.",
		"branch": "Мастерство",
		"base_cost": 4
	},
	"memory_loom": {
		"title": "Нить Памяти",
		"description": "Каждый уровень даёт +1 Памяти за очищенную комнату.",
		"branch": "Память",
		"base_cost": 7
	},
	"seal_study": {
		"title": "Школа Путей",
		"description": "Каждый уровень делает способности путей чуть дешевле.",
		"branch": "Пути",
		"base_cost": 8
	},
	"legend_path": {
		"title": "Путь Легенд",
		"description": "Каждый уровень повышает шанс сильных залов и великих даров.",
		"branch": "Мастерство",
		"base_cost": 9
	}
}

var memory := 0
var total_runs := 0
var total_room_clears := 0
var upgrades := {
	"starting_charge": 0,
	"fog_ward": 0,
	"gold_cache": 0,
	"memory_loom": 0,
	"seal_study": 0,
	"legend_path": 0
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
	return base_cost + level * 4


func get_run_modifiers() -> Dictionary:
	return {
		"starting_charges": int(upgrades.get("starting_charge", 0)),
		"fog_limit_bonus": int(upgrades.get("fog_ward", 0)) * 4,
		"starting_gold": int(upgrades.get("gold_cache", 0)) * 10,
		"room_memory_bonus": int(upgrades.get("memory_loom", 0)),
		"ability_cost_discount": min(2, int(upgrades.get("seal_study", 0))),
		"legend_path_bias": int(upgrades.get("legend_path", 0))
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
