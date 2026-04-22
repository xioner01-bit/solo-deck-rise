extends RefCounted
class_name RunState

const FOUNDATION_STEP := 5

const ABILITY_DEFS := {
	"peek_hidden": {
		"title": "Подсмотреть карту",
		"rarity": "Common",
		"cost": 1,
		"description": "Показывает одну случайную закрытую карту на столе или в запасе на 3 секунды."
	},
	"rewind": {
		"title": "Откат хода",
		"rarity": "Common",
		"cost": 1,
		"description": "Возвращает игру к предыдущему сохранённому состоянию без штрафа по золоту."
	},
	"golden_rush": {
		"title": "Золотая лихорадка",
		"rarity": "Normal",
		"cost": 2,
		"description": "Следующие 5 карт в foundation приносят в 3 раза больше золота."
	},
	"double_bottom": {
		"title": "Двойное дно",
		"rarity": "Rare",
		"cost": 3,
		"description": "Следующий добор из stock открывает 1 карту вместо 3."
	},
	"shuffle_hidden": {
		"title": "Перетасовать закрытые",
		"rarity": "Rare",
		"cost": 3,
		"description": "Перемешивает все закрытые карты в tableau и оставшемся stock."
	},
	"magnetic_storm": {
		"title": "Магнитная буря",
		"rarity": "Rare",
		"cost": 3,
		"description": "Автоматически отправляет все доступные карты в foundation."
	},
	"shadow_pocket": {
		"title": "Теневой карман",
		"rarity": "Rare",
		"cost": 3,
		"description": "Позволяет убрать одну открытую карту в резервную ячейку."
	},
	"royal_decree": {
		"title": "Королевский указ",
		"rarity": "Unique",
		"cost": 4,
		"description": "Превращает выбранную открытую карту в короля той же масти."
	},
	"mimicry": {
		"title": "Мимикрия",
		"rarity": "Unique",
		"cost": 4,
		"description": "Меняет цвет выбранной открытой карты, не меняя масть."
	},
	"sacrifice": {
		"title": "Жертва королю",
		"rarity": "Rare",
		"cost": 3,
		"description": "Убирает одну мешающую карту, если после этого можно сразу отправить другую карту в foundation."
	},
	"echo_luck": {
		"title": "Эхо удачи",
		"rarity": "Legendary",
		"cost": 5,
		"description": "Повторяет последнюю использованную способность без траты зарядов."
	},
	"sight_through_time": {
		"title": "Взгляд сквозь время",
		"rarity": "Legendary",
		"cost": 5,
		"description": "На 15 секунд открывает все закрытые карты на столе и в stock."
	}
}

var foundation_cards_played := 0
var ability_charges := 0
var score := 0
var gold := 0
var memory_shards := 0
var moves := 0
var elapsed_seconds := 0.0
var selected_abilities: Array[String] = []
var golden_rush_remaining := 0
var next_draw_count_override := 0
var last_used_ability_id := ""
var has_won := false
var next_room_modifiers: Dictionary = {}


func reset_for_new_round(selected_ability_ids: Array[String], run_modifiers: Dictionary = {}) -> void:
	foundation_cards_played = 0
	ability_charges = int(run_modifiers.get("starting_charges", 0))
	score = 0
	gold = int(run_modifiers.get("starting_gold", 0))
	memory_shards = 0
	moves = 0
	elapsed_seconds = 0.0
	selected_abilities = selected_ability_ids.duplicate()
	golden_rush_remaining = 0
	next_draw_count_override = 0
	last_used_ability_id = ""
	has_won = false
	next_room_modifiers.clear()


func register_foundation_cards(count: int) -> Dictionary:
	var result := {
		"new_charge": false,
		"gold_gained": 0,
		"score_gained": 0
	}
	if count <= 0:
		return result

	var charges_before := ability_charges
	foundation_cards_played += count
	ability_charges = int(foundation_cards_played / FOUNDATION_STEP)
	result["new_charge"] = ability_charges > charges_before

	var bonus_multiplier := 3 if golden_rush_remaining > 0 else 1
	var gold_gained := count * bonus_multiplier
	var score_gained := count * 10

	gold += gold_gained
	score += score_gained
	result["gold_gained"] = gold_gained
	result["score_gained"] = score_gained

	if golden_rush_remaining > 0:
		golden_rush_remaining = max(0, golden_rush_remaining - count)

	return result


func register_move(score_delta: int = 0) -> void:
	moves += 1
	score += score_delta


func add_score(amount: int) -> void:
	score += amount


func add_gold(amount: int) -> void:
	gold += amount


func add_memory_shards(amount: int) -> void:
	memory_shards = max(0, memory_shards + amount)


func spend_charges(amount: int) -> bool:
	if ability_charges < amount:
		return false

	ability_charges -= amount
	return true


func progress_to_next_charge() -> int:
	var remainder := foundation_cards_played % FOUNDATION_STEP
	if remainder == 0:
		return FOUNDATION_STEP
	return FOUNDATION_STEP - remainder


func set_last_used_ability(ability_id: String) -> void:
	last_used_ability_id = ability_id


func get_ability(ability_id: String) -> Dictionary:
	return ABILITY_DEFS.get(ability_id, {})


func serialize() -> Dictionary:
	return {
		"foundation_cards_played": foundation_cards_played,
		"ability_charges": ability_charges,
		"score": score,
		"gold": gold,
		"memory_shards": memory_shards,
		"moves": moves,
		"elapsed_seconds": elapsed_seconds,
		"selected_abilities": selected_abilities.duplicate(),
		"golden_rush_remaining": golden_rush_remaining,
		"next_draw_count_override": next_draw_count_override,
		"last_used_ability_id": last_used_ability_id,
		"has_won": has_won,
		"next_room_modifiers": next_room_modifiers.duplicate(true)
	}


func deserialize(data: Dictionary) -> void:
	foundation_cards_played = int(data.get("foundation_cards_played", 0))
	ability_charges = int(data.get("ability_charges", 0))
	score = int(data.get("score", 0))
	gold = int(data.get("gold", 0))
	memory_shards = int(data.get("memory_shards", 0))
	moves = int(data.get("moves", 0))
	elapsed_seconds = float(data.get("elapsed_seconds", 0.0))
	selected_abilities = Array(data.get("selected_abilities", [])).duplicate()
	golden_rush_remaining = int(data.get("golden_rush_remaining", 0))
	next_draw_count_override = int(data.get("next_draw_count_override", 0))
	last_used_ability_id = String(data.get("last_used_ability_id", ""))
	has_won = bool(data.get("has_won", false))
	next_room_modifiers = Dictionary(data.get("next_room_modifiers", {})).duplicate(true)
