extends RefCounted
class_name RunState

signal combo_multiplier_changed(multiplier: float)
signal path_synergy_triggered(synergy_id: String, data: Dictionary)

const FOUNDATION_STEP := 5
const BASE_MAX_CONSONANCE_LEVEL := 10
const CONSONANCE_LEVEL_CAPS := [40, 65, 95, 130, 170, 215, 265, 320, 380]
const SLOT_ORDER := ["sight", "order", "will"]
const SLOT_DEFS := {
	"sight": {
		"title": "Путь Взора",
		"short": "Взор"
	},
	"order": {
		"title": "Путь Порядка",
		"short": "Порядок"
	},
	"will": {
		"title": "Путь Воли",
		"short": "Воля"
	}
}
const HOUSE_DEFS := {
	"hearts": {
		"title": "Черви",
		"theme": "память и интуиция"
	},
	"diamonds": {
		"title": "Бубны",
		"theme": "свет и благодать"
	},
	"clubs": {
		"title": "Трефы",
		"theme": "рост и устойчивость"
	},
	"spades": {
		"title": "Пики",
		"theme": "закон и восхождение"
	}
}
const ABILITY_DEFS := {
	"peek_hidden": {
		"title": "Шёпот Червей",
		"rarity": "Common",
		"slot": "sight",
		"cost": 1,
		"description": "Показывает одну случайную закрытую карту на столе или в запасе на 3 секунды."
	},
	"rewind": {
		"title": "Откат хода",
		"rarity": "Common",
		"slot": "order",
		"cost": 1,
		"description": "Возвращает игру к предыдущему сохранённому состоянию без штрафа по Благодати."
	},
	"golden_rush": {
		"title": "Свет Бубен",
		"rarity": "Normal",
		"slot": "order",
		"cost": 2,
		"description": "Следующие 5 карт в foundation приносят в 3 раза больше Благодати."
	},
	"double_bottom": {
		"title": "Рука Мастера",
		"rarity": "Normal",
		"slot": "sight",
		"cost": 2,
		"description": "Следующий добор из stock открывает 1 карту вместо 3."
	},
	"shuffle_hidden": {
		"title": "Садовник Узора",
		"rarity": "Rare",
		"slot": "order",
		"cost": 3,
		"description": "Перемешивает все закрытые карты в tableau и оставшемся stock."
	},
	"magnetic_storm": {
		"title": "Закон Пик",
		"rarity": "Rare",
		"slot": "order",
		"cost": 3,
		"description": "Автоматически отправляет все доступные карты в foundation."
	},
	"shadow_pocket": {
		"title": "Теневой Карман",
		"rarity": "Rare",
		"slot": "will",
		"cost": 3,
		"description": "Позволяет убрать одну открытую карту в резервную ячейку."
	},
	"royal_decree": {
		"title": "Королевский Указ",
		"rarity": "Unique",
		"slot": "will",
		"cost": 4,
		"description": "Превращает выбранную открытую карту в короля той же масти."
	},
	"mimicry": {
		"title": "Мимикрия Архива",
		"rarity": "Unique",
		"slot": "will",
		"cost": 4,
		"description": "Меняет цвет выбранной открытой карты, не меняя масть."
	},
	"sacrifice": {
		"title": "Жертва Королю",
		"rarity": "Rare",
		"slot": "will",
		"cost": 3,
		"description": "Убирает одну мешающую карту, если после этого можно сразу отправить другую карту в foundation."
	},
	"echo_luck": {
		"title": "Эхо Узора",
		"rarity": "Legendary",
		"slot": "will",
		"cost": 5,
		"description": "Повторяет последнюю использованную способность без траты зарядов."
	},
	"sight_through_time": {
		"title": "Взгляд Сквозь Время",
		"rarity": "Legendary",
		"slot": "sight",
		"cost": 5,
		"description": "На 15 секунд открывает все скрытые карты стола и stock."
	}
}
const SEAL_PASSIVE_DEFS := {
	"sight_memory": {
		"title": "Память Скрытых Карт",
		"slot": "sight",
		"icon": "◐",
		"description": "Открытие скрытых карт даёт больше Созвучия. Хороший старт для внимательной игры через reveal.",
		"effect": {"reveal_consonance_bonus": 2}
	},
	"sight_resonance": {
		"title": "Внутренний Слух",
		"slot": "sight",
		"icon": "◇",
		"description": "Всё получаемое Созвучие быстрее заполняет уровень забега.",
		"effect": {"consonance_xp_percent": 20}
	},
	"order_foundation": {
		"title": "Ритм Оснований",
		"slot": "order",
		"icon": "▥",
		"description": "Карты в foundation дают больше Созвучия. Ускоряет прогресс через чистую сборку мастей.",
		"effect": {"foundation_consonance_bonus": 2}
	},
	"order_columns": {
		"title": "Строй Колонн",
		"slot": "order",
		"icon": "▤",
		"description": "Перестройка tableau даёт больше Созвучия и немного быстрее качает уровень забега.",
		"effect": {"tableau_consonance_bonus": 1, "consonance_xp_percent": 10}
	},
	"will_depth": {
		"title": "Глубокая Воля",
		"slot": "will",
		"icon": "✦",
		"description": "Максимальный уровень Созвучия в забеге выше. Позволяет собрать больше способностей.",
		"effect": {"max_consonance_level_bonus": 2}
	},
	"will_ward": {
		"title": "Обет Непрерывности",
		"slot": "will",
		"icon": "◆",
		"description": "Лимит Тумана выше во всех комнатах. Даёт больше времени на развитие билда.",
		"effect": {"fog_limit_bonus": 8}
	}
}
const STARTING_LOADOUTS := [
	{
		"title": "Путь Шёпота",
		"subtitle": "Информация, ритм и мягкое спасение от тупиков.",
		"abilities": ["peek_hidden", "rewind", "shadow_pocket"]
	},
	{
		"title": "Путь Порядка",
		"subtitle": "Больше темпа foundation и надёжная перестройка стола.",
		"abilities": ["double_bottom", "golden_rush", "sacrifice"]
	},
	{
		"title": "Путь Архива",
		"subtitle": "Сильное чтение скрытых карт и радикальные вмешательства.",
		"abilities": ["peek_hidden", "shuffle_hidden", "mimicry"]
	}
]
const BOON_DEFS := {
	"soft_memory": {
		"title": "Мягкая Память",
		"rarity": "Common",
		"house": "hearts",
		"description": "Каждая комната даёт больше Созвучия за открытие скрытых карт.",
		"effect": {"reveal_consonance_bonus": 2}
	},
	"heart_rhythm": {
		"title": "Сердечный Ритм",
		"rarity": "Common",
		"house": "hearts",
		"description": "Темп без лишнего добора смягчает рост Тумана.",
		"effect": {"draw_fog_bonus": -1}
	},
	"crimson_trace": {
		"title": "Алый След",
		"rarity": "Normal",
		"house": "hearts",
		"description": "Открытия скрытых карт усиливают следующий зал.",
		"effect": {"target_consonance_bonus": -4, "reveal_consonance_bonus": 1}
	},
	"secret_mint": {
		"title": "Сокровенная Чеканка",
		"rarity": "Normal",
		"house": "hearts",
		"description": "Чистое завершение комнаты возвращает больше Памяти.",
		"effect": {"memory_reward_bonus": 2}
	},
	"diamond_light": {
		"title": "Свет Бубен",
		"rarity": "Common",
		"house": "diamonds",
		"description": "Foundation приносит больше Благодати.",
		"effect": {"foundation_gold_bonus": 1}
	},
	"golden_thread": {
		"title": "Золотая Нить",
		"rarity": "Normal",
		"house": "diamonds",
		"description": "Каждая награда включает чуть больше Благодати.",
		"effect": {"reward_grace_bonus": 12}
	},
	"master_hand": {
		"title": "Рука Мастера",
		"rarity": "Normal",
		"house": "diamonds",
		"description": "В начале каждой комнаты первый добор становится точнее.",
		"effect": {"start_room_single_draw": 1}
	},
	"vertical_fate": {
		"title": "Вертикаль Судьбы",
		"rarity": "Rare",
		"house": "diamonds",
		"description": "Каждая четвёртая карта в foundation приносит больше Благодати.",
		"effect": {"foundation_gold_bonus": 2}
	},
	"club_roots": {
		"title": "Корни Треф",
		"rarity": "Common",
		"house": "clubs",
		"description": "Комнаты становятся устойчивее, а Туман растёт медленнее.",
		"effect": {"fog_limit_bonus": 4}
	},
	"leaf_patience": {
		"title": "Терпение Листьев",
		"rarity": "Common",
		"house": "clubs",
		"description": "Перезапуск stock меньше наказывает ритуал.",
		"effect": {"recycle_fog_bonus": -2}
	},
	"living_column": {
		"title": "Живая Колонна",
		"rarity": "Normal",
		"house": "clubs",
		"description": "Пустые колонны усиливают перестройку tableau и комнатный темп.",
		"effect": {"tableau_consonance_bonus": 1, "fog_limit_bonus": 2}
	},
	"garden_breath": {
		"title": "Сад Тишины",
		"rarity": "Rare",
		"house": "clubs",
		"description": "Следующие комнаты мягче переносят draw и recycle.",
		"effect": {"draw_fog_bonus": -1, "recycle_fog_bonus": -1}
	},
	"spade_law": {
		"title": "Закон Пик",
		"rarity": "Normal",
		"house": "spades",
		"description": "Foundation укрепляет Созвучие быстрее.",
		"effect": {"foundation_consonance_bonus": 2}
	},
	"strict_order": {
		"title": "Строгий Порядок",
		"rarity": "Rare",
		"house": "spades",
		"description": "Чистая игра смягчает требование по Созвучию и даёт лучший итог.",
		"effect": {"target_consonance_bonus": -8}
	},
	"kings_ladder": {
		"title": "Лестница Королей",
		"rarity": "Rare",
		"house": "spades",
		"description": "Сильные перестройки повышают общий ритм комнаты.",
		"effect": {"tableau_consonance_bonus": 2}
	},
	"archive_sight": {
		"title": "Архивное Прозрение",
		"rarity": "Unique",
		"house": "spades",
		"description": "Будущие комнаты читаются легче, а Узоры требуют меньше усилий.",
		"effect": {"target_consonance_bonus": -6, "reveal_consonance_bonus": 1}
	},
	"silent_deck": {
		"title": "Путь Безмолвной Колоды",
		"rarity": "Legendary",
		"house": "hearts",
		"description": "Первый recycle stock в каждой комнате почти не поднимает Туман.",
		"effect": {"recycle_fog_bonus": -6}
	},
	"throne_call": {
		"title": "Зов Трона",
		"rarity": "Legendary",
		"house": "spades",
		"description": "Foundation даёт больше зарядов и делает способности путей дешевле.",
		"effect": {"foundation_charge_bonus": 1, "ability_cost_discount": 1}
	},
	"perfect_layout": {
		"title": "Совершенный Расклад",
		"rarity": "Legendary",
		"house": "diamonds",
		"description": "Чистые ритуалы вознаграждаются двойной щедростью.",
		"effect": {"memory_reward_bonus": 4, "reward_grace_bonus": 20}
	},
	"echo_pattern": {
		"title": "Эхо Узора",
		"rarity": "Legendary",
		"house": "clubs",
		"description": "Пути усиливаются, а комнаты терпимее к Туману.",
		"effect": {"ability_cost_discount": 1, "fog_limit_bonus": 6}
	}
}
const RELIC_DEFS := {
	"amber_hourglass": {
		"title": "Янтарные Пески",
		"description": "Лимит Тумана во всех следующих комнатах выше.",
		"effect": {"fog_limit_bonus": 8}
	},
	"ivory_compass": {
		"title": "Костяной Компас",
		"description": "Следующие палаты требуют меньше Созвучия.",
		"effect": {"target_consonance_bonus": -10}
	},
	"velvet_sheath": {
		"title": "Бархатные Ножны",
		"description": "Способности путей обходятся дешевле и заряжаются быстрее.",
		"effect": {"ability_cost_discount": 1, "foundation_charge_bonus": 1}
	},
	"glass_archive": {
		"title": "Стеклянный Архив",
		"description": "Reveal приносит больше Созвучия и Памяти.",
		"effect": {"reveal_consonance_bonus": 3, "memory_reward_bonus": 2}
	},
	"sun_coin": {
		"title": "Солнечная Монета",
		"description": "Foundation приносит заметно больше Благодати.",
		"effect": {"foundation_gold_bonus": 2, "reward_grace_bonus": 10}
	}
}

var foundation_cards_played := 0
var ability_charges := 0
var score := 0
var gold := 0
var memory_shards := 0
var consonance_level := 1
var consonance_xp := 0
var max_consonance_level := BASE_MAX_CONSONANCE_LEVEL
var combo_multiplier := 1.0
var moves := 0
var elapsed_seconds := 0.0
var selected_abilities: Array[String] = []
var learned_ability_ids: Array[String] = []
var selected_seal_passive_ids: Array[String] = []
var golden_rush_remaining := 0
var next_draw_count_override := 0
var last_used_ability_id := ""
var has_won := false
var next_room_modifiers: Dictionary = {}
var active_boon_ids: Array[String] = []
var relic_ids: Array[String] = []
var slot_upgrades := {
	"sight": 0,
	"order": 0,
	"will": 0
}
var passive_modifiers: Dictionary = {}
var current_biome_id := ""


static func build_starting_loadouts() -> Array:
	var loadouts: Array = []
	for loadout_variant in STARTING_LOADOUTS:
		loadouts.append(Dictionary(loadout_variant).duplicate(true))
	loadouts.shuffle()
	return loadouts


static func build_seal_passive_choices(slot_id: String) -> Array:
	var choices: Array = []
	for passive_id_variant in SEAL_PASSIVE_DEFS.keys():
		var passive_id := String(passive_id_variant)
		var data: Dictionary = SEAL_PASSIVE_DEFS[passive_id]
		if String(data.get("slot", "")) == slot_id:
			var choice := data.duplicate(true)
			choice["passive_id"] = passive_id
			choices.append(choice)
	return choices


static func get_slot_label(slot_id: String) -> String:
	return String(SLOT_DEFS.get(slot_id, SLOT_DEFS["sight"]).get("title", slot_id))


static func get_slot_short_label(slot_id: String) -> String:
	return String(SLOT_DEFS.get(slot_id, SLOT_DEFS["sight"]).get("short", slot_id))


static func get_house_label(house_id: String) -> String:
	return String(HOUSE_DEFS.get(house_id, HOUSE_DEFS["hearts"]).get("title", house_id))


func reset_for_new_round(selected_ability_ids: Array[String], run_modifiers: Dictionary = {}, seal_passive_ids: Array[String] = []) -> void:
	foundation_cards_played = 0
	ability_charges = int(run_modifiers.get("starting_charges", 0))
	score = 0
	gold = int(run_modifiers.get("starting_gold", 0))
	memory_shards = 0
	consonance_level = 1
	consonance_xp = 0
	max_consonance_level = BASE_MAX_CONSONANCE_LEVEL
	combo_multiplier = 1.0
	moves = 0
	elapsed_seconds = 0.0
	selected_abilities = selected_ability_ids.duplicate()
	learned_ability_ids = selected_ability_ids.duplicate()
	selected_seal_passive_ids = seal_passive_ids.duplicate()
	golden_rush_remaining = 0
	next_draw_count_override = 0
	last_used_ability_id = ""
	has_won = false
	next_room_modifiers.clear()
	active_boon_ids.clear()
	relic_ids.clear()
	slot_upgrades = {
		"sight": 0,
		"order": 0,
		"will": 0
	}
	passive_modifiers.clear()
	current_biome_id = ""

	if int(run_modifiers.get("ability_cost_discount", 0)) > 0:
		passive_modifiers["ability_cost_discount"] = int(run_modifiers.get("ability_cost_discount", 0))

	for passive_id in selected_seal_passive_ids:
		add_seal_passive(passive_id)
	max_consonance_level = BASE_MAX_CONSONANCE_LEVEL + int(passive_modifiers.get("max_consonance_level_bonus", 0))


func register_foundation_card(card_suit: String = "") -> Dictionary:
	var result := {
		"new_charge": false,
		"gold_gained": 0,
		"score_gained": 0,
		"combo_multiplier": combo_multiplier,
		"order_diamond_bonus": 0,
		"will_spade_refund": false
	}
	var charge_step: int = FOUNDATION_STEP - int(passive_modifiers.get("foundation_charge_bonus", 0))
	charge_step = maxi(1, charge_step)
	var foundation_charges_before := int(floor(float(foundation_cards_played) / float(charge_step)))
	foundation_cards_played += 1
	var foundation_charges_after := int(floor(float(foundation_cards_played) / float(charge_step)))
	var new_charges: int = maxi(0, foundation_charges_after - foundation_charges_before)
	if new_charges > 0:
		ability_charges += new_charges
	result["new_charge"] = new_charges > 0

	var bonus_multiplier := 3 if golden_rush_remaining > 0 else 1
	var gold_gained := 1 * bonus_multiplier
	gold_gained += int(passive_modifiers.get("foundation_gold_bonus", 0))
	if _has_selected_path("order") and card_suit == "diamonds":
		var order_bonus: int = max(1, int(ceil(float(gold_gained) * 0.05)))
		gold_gained += order_bonus
		result["order_diamond_bonus"] = order_bonus
		path_synergy_triggered.emit("order_diamonds", {"gold_bonus": order_bonus})

	if _has_selected_path("will") and card_suit == "spades" and randf() < 0.05:
		ability_charges += 1
		result["will_spade_refund"] = true
		path_synergy_triggered.emit("will_spades", {"charges_refunded": 1})

	var score_gained := 10

	gold += gold_gained
	score += score_gained
	result["gold_gained"] = gold_gained
	result["score_gained"] = score_gained

	if golden_rush_remaining > 0:
		golden_rush_remaining = max(0, golden_rush_remaining - 1)

	return result


func register_foundation_cards(count: int) -> Dictionary:
	var combined := {
		"new_charge": false,
		"gold_gained": 0,
		"score_gained": 0,
		"combo_multiplier": combo_multiplier,
		"order_diamond_bonus": 0,
		"will_spade_refund": false
	}
	for i in range(max(0, count)):
		var result := register_foundation_card()
		combined["new_charge"] = bool(combined["new_charge"]) or bool(result.get("new_charge", false))
		combined["gold_gained"] = int(combined["gold_gained"]) + int(result.get("gold_gained", 0))
		combined["score_gained"] = int(combined["score_gained"]) + int(result.get("score_gained", 0))
		combined["order_diamond_bonus"] = int(combined["order_diamond_bonus"]) + int(result.get("order_diamond_bonus", 0))
		combined["will_spade_refund"] = bool(combined["will_spade_refund"]) or bool(result.get("will_spade_refund", false))
	combined["combo_multiplier"] = combo_multiplier
	return combined


func register_foundation_combo_step() -> float:
	combo_multiplier = snappedf(combo_multiplier + 0.1, 0.01)
	combo_multiplier_changed.emit(combo_multiplier)
	return combo_multiplier


func reset_combo_multiplier() -> bool:
	if is_equal_approx(combo_multiplier, 1.0):
		return false
	combo_multiplier = 1.0
	combo_multiplier_changed.emit(combo_multiplier)
	return true


func register_move(score_delta: int = 0) -> void:
	moves += 1
	score += score_delta


func add_score(amount: int) -> void:
	score += amount


func add_gold(amount: int) -> void:
	gold += amount


func add_memory_shards(amount: int) -> void:
	memory_shards = max(0, memory_shards + amount)


func register_consonance_gain(amount: int) -> Dictionary:
	var result := {
		"xp_gained": 0,
		"levels_gained": 0,
		"level": consonance_level,
		"cap": get_consonance_level_cap(),
		"reached_max": consonance_level >= max_consonance_level
	}
	if amount <= 0 or consonance_level >= max_consonance_level:
		return result

	var percent_bonus := int(passive_modifiers.get("consonance_xp_percent", 0))
	var xp_gained := int(ceil(float(amount) * combo_multiplier * (100.0 + float(percent_bonus)) / 100.0))
	consonance_xp += xp_gained
	result["xp_gained"] = xp_gained

	while consonance_level < max_consonance_level:
		var cap := get_consonance_level_cap()
		if consonance_xp < cap:
			break
		consonance_xp -= cap
		consonance_level += 1
		result["levels_gained"] = int(result["levels_gained"]) + 1

	if consonance_level >= max_consonance_level:
		consonance_xp = 0

	result["level"] = consonance_level
	result["cap"] = get_consonance_level_cap()
	result["reached_max"] = consonance_level >= max_consonance_level
	return result


func get_consonance_level_cap() -> int:
	if consonance_level >= max_consonance_level:
		return 0
	var cap_index: int = clamp(consonance_level - 1, 0, CONSONANCE_LEVEL_CAPS.size() - 1)
	return int(CONSONANCE_LEVEL_CAPS[cap_index])


func spend_charges(amount: int) -> bool:
	if ability_charges < amount:
		return false

	ability_charges -= amount
	return true


func get_reveal_synergy(card_suit: String) -> Dictionary:
	if _has_selected_path("sight") and card_suit == "hearts":
		return {
			"synergy_id": "sight_hearts",
			"fog_limit_bonus": 2
		}
	return {}


func emit_reveal_synergy(synergy_data: Dictionary) -> void:
	if synergy_data.is_empty():
		return
	path_synergy_triggered.emit(String(synergy_data.get("synergy_id", "")), synergy_data.duplicate(true))


func progress_to_next_charge() -> int:
	var charge_step := FOUNDATION_STEP - int(passive_modifiers.get("foundation_charge_bonus", 0))
	charge_step = max(1, charge_step)
	var remainder := foundation_cards_played % charge_step
	if remainder == 0:
		return charge_step
	return charge_step - remainder


func set_last_used_ability(ability_id: String) -> void:
	last_used_ability_id = ability_id


func get_ability(ability_id: String) -> Dictionary:
	return ABILITY_DEFS.get(ability_id, {})


func get_resolved_ability(ability_id: String) -> Dictionary:
	var base_data: Dictionary = get_ability(ability_id)
	if base_data.is_empty():
		return {}

	var data: Dictionary = base_data.duplicate(true)
	var slot_id := String(data.get("slot", "sight"))
	var slot_level := int(slot_upgrades.get(slot_id, 0))
	var base_cost := int(data.get("cost", 1))
	var passive_cost_discount := int(passive_modifiers.get("ability_cost_discount", 0))
	var slot_cost_discount := int(floor(float(slot_level) / 2.0))
	var raw_cost_discount := passive_cost_discount + slot_cost_discount
	var resolved_cost: int = max(1, base_cost - raw_cost_discount)
	data["base_cost"] = base_cost
	data["cost"] = resolved_cost
	data["cost_discount"] = base_cost - resolved_cost
	data["raw_cost_discount"] = raw_cost_discount
	if slot_level > 0:
		data["title"] = "%s +%d" % [data.get("title", "Ability"), slot_level]
	return data


func get_slot_for_ability(ability_id: String) -> String:
	return String(ABILITY_DEFS.get(ability_id, {}).get("slot", "sight"))


func get_selected_ability_for_slot(slot_id: String) -> String:
	for ability_id in selected_abilities:
		if get_slot_for_ability(ability_id) == slot_id:
			return ability_id
	return ""


func replace_ability_in_slot(slot_id: String, ability_id: String) -> bool:
	if get_slot_for_ability(ability_id) != slot_id:
		return false

	for index in range(selected_abilities.size()):
		if get_slot_for_ability(selected_abilities[index]) == slot_id:
			selected_abilities[index] = ability_id
			return true

	selected_abilities.append(ability_id)
	return true


func learn_ability(ability_id: String) -> bool:
	if not ABILITY_DEFS.has(ability_id):
		return false
	if not learned_ability_ids.has(ability_id):
		learned_ability_ids.append(ability_id)
	return replace_ability_in_slot(get_slot_for_ability(ability_id), ability_id)


func upgrade_slot(slot_id: String) -> void:
	slot_upgrades[slot_id] = int(slot_upgrades.get(slot_id, 0)) + 1


func add_boon(boon_id: String) -> bool:
	if not BOON_DEFS.has(boon_id):
		return false
	if active_boon_ids.has(boon_id):
		return false

	active_boon_ids.append(boon_id)
	_apply_effects(Dictionary(BOON_DEFS[boon_id]).get("effect", {}))
	return true


func add_seal_passive(passive_id: String) -> bool:
	if not SEAL_PASSIVE_DEFS.has(passive_id):
		return false
	if not selected_seal_passive_ids.has(passive_id):
		selected_seal_passive_ids.append(passive_id)
	_apply_effects(Dictionary(SEAL_PASSIVE_DEFS[passive_id]).get("effect", {}))
	return true


func add_relic(relic_id: String) -> bool:
	if not RELIC_DEFS.has(relic_id):
		return false
	if relic_ids.has(relic_id):
		return false

	relic_ids.append(relic_id)
	_apply_effects(Dictionary(RELIC_DEFS[relic_id]).get("effect", {}))
	return true


func get_boon(boon_id: String) -> Dictionary:
	return BOON_DEFS.get(boon_id, {})


func get_relic(relic_id: String) -> Dictionary:
	return RELIC_DEFS.get(relic_id, {})


func apply_room_setup(room_definition: Dictionary) -> void:
	current_biome_id = String(room_definition.get("biome_id", current_biome_id))
	if int(passive_modifiers.get("start_room_single_draw", 0)) > 0:
		next_draw_count_override = 1


func get_effective_room_modifiers() -> Dictionary:
	var modifiers := passive_modifiers.duplicate(true)
	for key in next_room_modifiers.keys():
		modifiers[key] = int(modifiers.get(key, 0)) + int(next_room_modifiers[key])
	return modifiers


func get_run_collection_summary() -> String:
	return "Благословения: %d    Реликвии: %d" % [active_boon_ids.size(), relic_ids.size()]


func _apply_effects(effect_data: Dictionary) -> void:
	for key in effect_data.keys():
		passive_modifiers[key] = int(passive_modifiers.get(key, 0)) + int(effect_data[key])


func serialize() -> Dictionary:
	return {
		"foundation_cards_played": foundation_cards_played,
		"ability_charges": ability_charges,
		"score": score,
		"gold": gold,
		"memory_shards": memory_shards,
		"consonance_level": consonance_level,
		"consonance_xp": consonance_xp,
		"max_consonance_level": max_consonance_level,
		"combo_multiplier": combo_multiplier,
		"moves": moves,
		"elapsed_seconds": elapsed_seconds,
		"selected_abilities": selected_abilities.duplicate(),
		"learned_ability_ids": learned_ability_ids.duplicate(),
		"selected_seal_passive_ids": selected_seal_passive_ids.duplicate(),
		"golden_rush_remaining": golden_rush_remaining,
		"next_draw_count_override": next_draw_count_override,
		"last_used_ability_id": last_used_ability_id,
		"has_won": has_won,
		"next_room_modifiers": next_room_modifiers.duplicate(true),
		"active_boon_ids": active_boon_ids.duplicate(),
		"relic_ids": relic_ids.duplicate(),
		"slot_upgrades": slot_upgrades.duplicate(true),
		"passive_modifiers": passive_modifiers.duplicate(true),
		"current_biome_id": current_biome_id
	}


func deserialize(data: Dictionary) -> void:
	foundation_cards_played = int(data.get("foundation_cards_played", 0))
	ability_charges = int(data.get("ability_charges", 0))
	score = int(data.get("score", 0))
	gold = int(data.get("gold", 0))
	memory_shards = int(data.get("memory_shards", 0))
	consonance_level = int(data.get("consonance_level", 1))
	consonance_xp = int(data.get("consonance_xp", 0))
	max_consonance_level = int(data.get("max_consonance_level", BASE_MAX_CONSONANCE_LEVEL))
	combo_multiplier = float(data.get("combo_multiplier", 1.0))
	moves = int(data.get("moves", 0))
	elapsed_seconds = float(data.get("elapsed_seconds", 0.0))
	selected_abilities = Array(data.get("selected_abilities", [])).duplicate()
	learned_ability_ids = Array(data.get("learned_ability_ids", selected_abilities)).duplicate()
	selected_seal_passive_ids = Array(data.get("selected_seal_passive_ids", [])).duplicate()
	golden_rush_remaining = int(data.get("golden_rush_remaining", 0))
	next_draw_count_override = int(data.get("next_draw_count_override", 0))
	last_used_ability_id = String(data.get("last_used_ability_id", ""))
	has_won = bool(data.get("has_won", false))
	next_room_modifiers = Dictionary(data.get("next_room_modifiers", {})).duplicate(true)
	active_boon_ids = Array(data.get("active_boon_ids", [])).duplicate()
	relic_ids = Array(data.get("relic_ids", [])).duplicate()
	slot_upgrades = Dictionary(data.get("slot_upgrades", slot_upgrades)).duplicate(true)
	passive_modifiers = Dictionary(data.get("passive_modifiers", {})).duplicate(true)
	current_biome_id = String(data.get("current_biome_id", ""))


func _has_selected_path(slot_id: String) -> bool:
	for passive_id in selected_seal_passive_ids:
		var data: Dictionary = SEAL_PASSIVE_DEFS.get(passive_id, {})
		if String(data.get("slot", "")) == slot_id:
			return true
	return false
