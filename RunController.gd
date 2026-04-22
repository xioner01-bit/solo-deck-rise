extends RefCounted
class_name RunController

const RoomDefinitionScript = preload("res://RoomDefinition.gd")

const REWARD_DEFS := {
	"grace_cache": {
		"title": "Запас Благодати",
		"description": "Немедленно получить 30 золота.",
		"rarity": "Common"
	},
	"resonant_charge": {
		"title": "Резонансный Заряд",
		"description": "Немедленно получить 1 заряд способности.",
		"rarity": "Common"
	},
	"clear_air": {
		"title": "Чистый Воздух",
		"description": "Следующая комната получит +12 к лимиту Тумана.",
		"rarity": "Normal"
	},
	"easy_pattern": {
		"title": "Упрощённый Узор",
		"description": "Следующая комната потребует на 14 меньше Созвучия.",
		"rarity": "Normal"
	},
	"soft_draw": {
		"title": "Мягкий Поток",
		"description": "Следующая комната будет давать меньше Тумана за добор из stock.",
		"rarity": "Rare"
	},
	"keen_insight": {
		"title": "Острое Прозрение",
		"description": "Следующая комната даст больше Созвучия за открытие скрытых карт.",
		"rarity": "Rare"
	}
}

var current_room_index := 0
var total_rooms := RoomDefinitionScript.ROOM_SEQUENCE.size()
var base_run_modifiers: Dictionary = {}


func start_run(run_modifiers: Dictionary = {}) -> void:
	current_room_index = 0
	base_run_modifiers = run_modifiers.duplicate(true)


func has_more_rooms() -> bool:
	return current_room_index < total_rooms - 1


func take_current_room_definition(run_state = null) -> Dictionary:
	return _build_room_definition(run_state, current_room_index)


func advance_and_take_next_room_definition(run_state) -> Dictionary:
	current_room_index += 1
	return _build_room_definition(run_state, current_room_index)


func generate_reward_choices() -> Array[String]:
	var reward_ids: Array[String] = []
	for reward_id in REWARD_DEFS.keys():
		reward_ids.append(String(reward_id))
	reward_ids.shuffle()
	return reward_ids.slice(0, min(3, reward_ids.size()))


func get_reward(reward_id: String) -> Dictionary:
	return REWARD_DEFS.get(reward_id, {})


func apply_reward(reward_id: String, run_state) -> void:
	match reward_id:
		"grace_cache":
			run_state.add_gold(30)
		"resonant_charge":
			run_state.ability_charges += 1
		"clear_air":
			run_state.next_room_modifiers["fog_limit_bonus"] = int(run_state.next_room_modifiers.get("fog_limit_bonus", 0)) + 12
		"easy_pattern":
			run_state.next_room_modifiers["target_consonance_bonus"] = int(run_state.next_room_modifiers.get("target_consonance_bonus", 0)) - 14
		"soft_draw":
			run_state.next_room_modifiers["draw_fog_bonus"] = int(run_state.next_room_modifiers.get("draw_fog_bonus", 0)) - 1
		"keen_insight":
			run_state.next_room_modifiers["reveal_consonance_bonus"] = int(run_state.next_room_modifiers.get("reveal_consonance_bonus", 0)) + 2


func _build_room_definition(run_state, room_index: int) -> Dictionary:
	var room_definition := RoomDefinitionScript.build_room_definition(room_index)
	room_definition["room_index"] = room_index

	if base_run_modifiers.has("fog_limit_bonus"):
		room_definition["fog_limit"] = int(room_definition.get("fog_limit", 0)) + int(base_run_modifiers.get("fog_limit_bonus", 0))

	if run_state == null:
		return room_definition

	for key in run_state.next_room_modifiers.keys():
		match String(key):
			"fog_limit_bonus":
				room_definition["fog_limit"] = int(room_definition.get("fog_limit", 0)) + int(run_state.next_room_modifiers[key])
			"target_consonance_bonus":
				room_definition["target_consonance"] = max(30, int(room_definition.get("target_consonance", 0)) + int(run_state.next_room_modifiers[key]))
			"draw_fog_bonus":
				room_definition["draw_fog"] = max(0, int(room_definition.get("draw_fog", 0)) + int(run_state.next_room_modifiers[key]))
			"reveal_consonance_bonus":
				room_definition["reveal_consonance"] = int(room_definition.get("reveal_consonance", 0)) + int(run_state.next_room_modifiers[key])

	run_state.next_room_modifiers.clear()
	return room_definition
