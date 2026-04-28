extends RefCounted
class_name RunController

const RoomDefinitionScript = preload("res://RoomDefinition.gd")

const BIOME_DEFS := {
	"garden": {
		"title": "Сад Первой Раздачи",
		"subtitle": "Мягкие залы, reveal-механики и обучение ритму foundation."
	},
	"archive": {
		"title": "Архив Перемешанных Судеб",
		"subtitle": "Скрытая информация, странные правила и редкие дары."
	},
	"throne": {
		"title": "Лестница Трона",
		"subtitle": "Торжественные палаты, высокая цена ошибки и финальная сборка билда."
	}
}
const FLOOR_BLUEPRINTS := [
	{"biome_id": "garden", "biome_depth": 0, "nodes": ["green", "green", "shrine"]},
	{"biome_id": "garden", "biome_depth": 1, "nodes": ["green", "workshop", "red"]},
	{"biome_id": "garden", "biome_depth": 2, "nodes": ["quiet_garden", "archive", "trial"]},
	{"biome_id": "archive", "biome_depth": 0, "nodes": ["green", "archive", "red"]},
	{"biome_id": "archive", "biome_depth": 1, "nodes": ["shrine", "workshop", "red"]},
	{"biome_id": "archive", "biome_depth": 2, "nodes": ["treasury", "legendary", "trial"]},
	{"biome_id": "throne", "biome_depth": 0, "nodes": ["red", "archive", "workshop"]},
	{"biome_id": "throne", "biome_depth": 1, "nodes": ["quiet_garden", "legendary", "red"]},
	{"biome_id": "throne", "biome_depth": 2, "nodes": ["treasury", "trial"]},
	{"biome_id": "throne", "biome_depth": 3, "nodes": ["throne"]}
]

var base_run_modifiers: Dictionary = {}
var map_floors: Array = []
var node_lookup: Dictionary = {}
var current_node_id := ""
var available_node_ids: Array[String] = []
var cleared_node_ids: Array[String] = []
var current_reward_lookup: Dictionary = {}


func start_run(run_modifiers: Dictionary = {}) -> void:
	base_run_modifiers = run_modifiers.duplicate(true)
	map_floors.clear()
	node_lookup.clear()
	current_node_id = ""
	available_node_ids.clear()
	cleared_node_ids.clear()
	current_reward_lookup.clear()
	_generate_map()
	if not map_floors.is_empty():
		for node_variant in map_floors[0]:
			var node: Dictionary = node_variant
			available_node_ids.append(String(node.get("node_id", "")))


func get_map_state() -> Dictionary:
	var floors_state: Array = []
	for floor_variant in map_floors:
		var floor: Array = floor_variant
		var floor_state: Array = []
		for raw_node in floor:
			var node: Dictionary = raw_node.duplicate(true)
			var node_id := String(node.get("node_id", ""))
			node["is_available"] = available_node_ids.has(node_id)
			node["is_cleared"] = cleared_node_ids.has(node_id)
			node["is_current"] = current_node_id == node_id
			floor_state.append(node)
		floors_state.append(floor_state)

	return {
		"floors": floors_state,
		"available_node_ids": available_node_ids.duplicate(),
		"cleared_node_ids": cleared_node_ids.duplicate(),
		"current_node_id": current_node_id,
		"completed_rooms": cleared_node_ids.size(),
		"total_rooms": map_floors.size()
	}


func take_selected_room_definition(run_state, node_id: String) -> Dictionary:
	if not available_node_ids.has(node_id):
		return {}
	if not node_lookup.has(node_id):
		return {}

	current_node_id = node_id
	var room_definition := _build_room_definition(run_state, node_lookup[node_id])
	run_state.apply_room_setup(room_definition)
	return room_definition


func complete_current_room() -> void:
	if current_node_id == "":
		return
	if not cleared_node_ids.has(current_node_id):
		cleared_node_ids.append(current_node_id)

	available_node_ids.clear()
	var node: Dictionary = node_lookup.get(current_node_id, {})
	for connection_id_variant in Array(node.get("connections", [])):
		var next_id := String(connection_id_variant)
		if next_id == "" or cleared_node_ids.has(next_id):
			continue
		available_node_ids.append(next_id)


func is_run_complete() -> bool:
	return current_node_id != "" and available_node_ids.is_empty()


func generate_reward_choices(room_definition: Dictionary, run_state) -> Array[String]:
	current_reward_lookup.clear()
	var room_type := String(room_definition.get("room_type", "green"))
	var offers: Array = []

	match room_type:
		"green":
			offers = _build_boon_offers(run_state, ["Common", "Normal"], "", 3)
		"red":
			offers = _build_boon_offers(run_state, ["Normal", "Rare", "Unique"], "", 3)
		"trial":
			offers = _build_boon_offers(run_state, ["Rare", "Unique"], "", 3)
		"shrine":
			offers = _build_shrine_offers(run_state)
		"workshop":
			offers = _build_workshop_offers(run_state)
		"quiet_garden":
			offers = _build_garden_offers()
		"treasury":
			offers = _build_treasury_offers()
		"archive":
			offers = _build_archive_offers()
		"legendary":
			offers = _build_legendary_offers(run_state)
		"throne":
			offers = _build_throne_offers()
		_:
			offers = _build_boon_offers(run_state, ["Common", "Normal"], "", 3)

	for index in range(min(3, offers.size())):
		var offer: Dictionary = Dictionary(offers[index]).duplicate(true)
		var reward_id := "offer_%d" % index
		current_reward_lookup[reward_id] = offer

	var reward_ids: Array[String] = []
	for reward_id_variant in current_reward_lookup.keys():
		reward_ids.append(String(reward_id_variant))
	reward_ids.sort()
	return reward_ids


func get_reward(reward_id: String) -> Dictionary:
	return current_reward_lookup.get(reward_id, {})


func get_reward_screen_title(room_definition: Dictionary) -> String:
	var room_type := String(room_definition.get("room_type", "green"))
	match room_type:
		"shrine":
			return "Дар Дома масти"
		"workshop":
			return "Усиление Пути"
		"quiet_garden":
			return "Передышка в Саду Тишины"
		"treasury":
			return "Добыча из Сокровищницы"
		"archive":
			return "Знание Архива"
		"legendary":
			return "Великий Дар"
		"throne":
			return "Глас Трона"
		_:
			return "Дар после комнаты"


func apply_reward(reward_id: String, run_state) -> void:
	var reward_data: Dictionary = get_reward(reward_id)
	if reward_data.is_empty():
		return

	match String(reward_data.get("kind", "resource")):
		"boon":
			run_state.add_boon(String(reward_data.get("boon_id", "")))
		"relic":
			run_state.add_relic(String(reward_data.get("relic_id", "")))
		"ability":
			run_state.replace_ability_in_slot(String(reward_data.get("slot_id", "")), String(reward_data.get("ability_id", "")))
		"slot_upgrade":
			run_state.upgrade_slot(String(reward_data.get("slot_id", "")))
		"resource":
			run_state.add_gold(int(reward_data.get("gold", 0)) + int(run_state.passive_modifiers.get("reward_grace_bonus", 0)))
			run_state.add_memory_shards(int(reward_data.get("memory_shards", 0)))
			run_state.ability_charges += int(reward_data.get("charges", 0))
		"modifier":
			var modifier_data: Dictionary = reward_data.get("modifiers", {})
			for key in modifier_data.keys():
				var modifier_key := String(key)
				run_state.next_room_modifiers[modifier_key] = int(run_state.next_room_modifiers.get(modifier_key, 0)) + int(modifier_data[modifier_key])
			run_state.add_gold(int(reward_data.get("gold", 0)))
			run_state.ability_charges += int(reward_data.get("charges", 0))


func _generate_map() -> void:
	var incoming_counts: Dictionary = {}
	for floor_index in range(FLOOR_BLUEPRINTS.size()):
		var blueprint: Dictionary = FLOOR_BLUEPRINTS[floor_index]
		var biome_id := String(blueprint.get("biome_id", "garden"))
		var biome_depth := int(blueprint.get("biome_depth", 0))
		var biome_data: Dictionary = BIOME_DEFS.get(biome_id, BIOME_DEFS["garden"])
		var floor_types: Array = Array(blueprint.get("nodes", [])).duplicate()
		var legend_bias := int(base_run_modifiers.get("legend_path_bias", 0))
		if legend_bias > 0 and biome_id != "garden":
			for type_index in range(floor_types.size()):
				if String(floor_types[type_index]) == "red" and randi() % max(2, 5 - legend_bias) == 0:
					floor_types[type_index] = "legendary"
				elif String(floor_types[type_index]) == "green" and randi() % max(2, 6 - legend_bias) == 0:
					floor_types[type_index] = "archive"
		if floor_types.size() > 1:
			floor_types.shuffle()

		var floor_nodes: Array = []
		for node_index in range(floor_types.size()):
			var room_type := String(floor_types[node_index])
			var node_id := "floor_%d_node_%d" % [floor_index, node_index]
			var type_data: Dictionary = RoomDefinitionScript.get_room_type_data(room_type)
			var node: Dictionary = {
				"node_id": node_id,
				"room_type": room_type,
				"type_label": String(type_data.get("label", room_type)),
				"title": RoomDefinitionScript.get_room_title(room_type, floor_index + node_index),
				"preview": String(type_data.get("preview", "")),
				"depth": floor_index,
				"floor_index": floor_index,
				"biome_id": biome_id,
				"biome_name": String(biome_data.get("title", biome_id)),
				"biome_depth": biome_depth,
				"connections": []
			}
			floor_nodes.append(node)
			node_lookup[node_id] = node
			incoming_counts[node_id] = 0
		map_floors.append(floor_nodes)

	for floor_index in range(map_floors.size() - 1):
		var current_floor: Array = map_floors[floor_index]
		var next_floor: Array = map_floors[floor_index + 1]
		if next_floor.is_empty():
			continue

		for node_index in range(current_floor.size()):
			var primary_index: int = _project_node_index(node_index, current_floor.size(), next_floor.size())
			var next_indices: Array = [primary_index]
			if next_floor.size() > 1:
				var offset: int = 1 if randi() % 2 == 0 else -1
				var secondary_index: int = clamp(primary_index + offset, 0, next_floor.size() - 1)
				if secondary_index != primary_index:
					next_indices.append(secondary_index)

			var current_node: Dictionary = current_floor[node_index]
			for next_index in next_indices:
				var next_node: Dictionary = next_floor[next_index]
				var next_id := String(next_node.get("node_id", ""))
				var connections: Array = current_node["connections"]
				if not connections.has(next_id):
					connections.append(next_id)
					incoming_counts[next_id] = int(incoming_counts.get(next_id, 0)) + 1
				current_node["connections"] = connections
				current_floor[node_index] = current_node
				node_lookup[String(current_node.get("node_id", ""))] = current_node

		for next_index in range(next_floor.size()):
			var next_node: Dictionary = next_floor[next_index]
			var next_id := String(next_node.get("node_id", ""))
			if int(incoming_counts.get(next_id, 0)) > 0:
				continue

			var source_index: int = _project_node_index(next_index, next_floor.size(), current_floor.size())
			var source_node: Dictionary = current_floor[source_index]
			var source_connections: Array = source_node["connections"]
			if not source_connections.has(next_id):
				source_connections.append(next_id)
				source_node["connections"] = source_connections
				current_floor[source_index] = source_node
				node_lookup[String(source_node.get("node_id", ""))] = source_node
				incoming_counts[next_id] = 1


func _project_node_index(node_index: int, source_count: int, target_count: int) -> int:
	if target_count <= 1 or source_count <= 1:
		return 0
	var ratio := float(node_index) / float(source_count - 1)
	return clamp(int(round(ratio * float(target_count - 1))), 0, target_count - 1)


func _build_room_definition(run_state, node_data: Dictionary) -> Dictionary:
	var room_definition: Dictionary = RoomDefinitionScript.build_room_definition(node_data)
	room_definition["room_index"] = int(node_data.get("depth", 0))
	room_definition["corruption_chance"] = 0.10

	if base_run_modifiers.has("fog_limit_bonus"):
		room_definition["fog_limit"] = int(room_definition.get("fog_limit", 0)) + int(base_run_modifiers.get("fog_limit_bonus", 0))

	var effective_modifiers: Dictionary = run_state.get_effective_room_modifiers() if run_state != null else {}
	if base_run_modifiers.has("room_memory_bonus"):
		room_definition["memory_reward"] = int(room_definition.get("memory_reward", 0)) + int(base_run_modifiers.get("room_memory_bonus", 0))

	for key in effective_modifiers.keys():
		match String(key):
			"fog_limit_bonus":
				room_definition["fog_limit"] = int(room_definition.get("fog_limit", 0)) + int(effective_modifiers[key])
			"target_consonance_bonus":
				room_definition["target_consonance"] = max(30, int(room_definition.get("target_consonance", 0)) + int(effective_modifiers[key]))
			"draw_fog_bonus":
				room_definition["draw_fog"] = max(0, int(room_definition.get("draw_fog", 0)) + int(effective_modifiers[key]))
			"reveal_consonance_bonus":
				room_definition["reveal_consonance"] = int(room_definition.get("reveal_consonance", 0)) + int(effective_modifiers[key])
			"foundation_consonance_bonus":
				room_definition["foundation_consonance"] = int(room_definition.get("foundation_consonance", 0)) + int(effective_modifiers[key])
			"tableau_consonance_bonus":
				room_definition["tableau_consonance"] = int(room_definition.get("tableau_consonance", 0)) + int(effective_modifiers[key])
			"recycle_fog_bonus":
				room_definition["recycle_fog"] = max(0, int(room_definition.get("recycle_fog", 0)) + int(effective_modifiers[key]))
			"memory_reward_bonus":
				room_definition["memory_reward"] = int(room_definition.get("memory_reward", 0)) + int(effective_modifiers[key])

	if run_state != null:
		run_state.next_room_modifiers.clear()
	return room_definition


func _build_boon_offers(run_state, rarities: Array, house_id: String, count: int) -> Array:
	var boon_ids: Array[String] = []
	for boon_id_variant in run_state.BOON_DEFS.keys():
		var boon_id := String(boon_id_variant)
		if run_state.active_boon_ids.has(boon_id):
			continue
		var data: Dictionary = run_state.get_boon(boon_id)
		if not rarities.has(String(data.get("rarity", "Common"))):
			continue
		if house_id != "" and String(data.get("house", "")) != house_id:
			continue
		boon_ids.append(boon_id)

	boon_ids.shuffle()
	var offers: Array = []
	for boon_id in boon_ids.slice(0, min(count, boon_ids.size())):
		var boon_data: Dictionary = run_state.get_boon(boon_id)
		offers.append({
			"kind": "boon",
			"title": boon_data.get("title", boon_id),
			"subtitle": "%s | %s" % [run_state.get_house_label(String(boon_data.get("house", ""))), boon_data.get("rarity", "Common")],
			"description": boon_data.get("description", ""),
			"boon_id": boon_id,
			"rarity": boon_data.get("rarity", "Common")
		})

	if offers.size() < count:
		offers.append_array(_build_treasury_offers().slice(0, count - offers.size()))
	return offers.slice(0, min(3, offers.size()))


func _build_shrine_offers(run_state) -> Array:
	var houses := ["hearts", "diamonds", "clubs", "spades"]
	houses.shuffle()
	return _build_boon_offers(run_state, ["Common", "Normal", "Rare"], houses[0], 3)


func _build_workshop_offers(run_state) -> Array:
	var offers: Array = []
	for slot_id in run_state.SLOT_ORDER:
		var slot_level := int(run_state.slot_upgrades.get(slot_id, 0))
		if slot_level < 2:
			offers.append({
				"kind": "slot_upgrade",
				"title": "%s +1" % run_state.get_slot_label(slot_id),
				"subtitle": "Усиление слота",
				"description": "Снижает цену способности пути и делает слот сильнее в будущих залах.",
				"slot_id": slot_id
			})
			continue

		var current_ability_id: String = run_state.get_selected_ability_for_slot(slot_id)
		var alternatives: Array[String] = []
		for ability_id_variant in run_state.ABILITY_DEFS.keys():
			var ability_id := String(ability_id_variant)
			if run_state.get_slot_for_ability(ability_id) != slot_id:
				continue
			if ability_id == current_ability_id:
				continue
			alternatives.append(ability_id)

		alternatives.shuffle()
		var chosen_ability_id: String = String(alternatives[0] if not alternatives.is_empty() else current_ability_id)
		var ability_data: Dictionary = run_state.get_ability(String(chosen_ability_id))
		offers.append({
			"kind": "ability",
			"title": ability_data.get("title", chosen_ability_id),
			"subtitle": "%s | Новая способность пути" % run_state.get_slot_short_label(slot_id),
			"description": ability_data.get("description", ""),
			"slot_id": slot_id,
			"ability_id": chosen_ability_id
		})

	return offers.slice(0, min(3, offers.size()))


func _build_garden_offers() -> Array:
	return [
		{
			"kind": "modifier",
			"title": "Тихий Выдох",
			"subtitle": "Сад Тишины",
			"description": "Следующая палата получит +12 к лимиту Тумана и +1 заряд.",
			"modifiers": {"fog_limit_bonus": 12},
			"charges": 1
		},
		{
			"kind": "modifier",
			"title": "Чистая Тропа",
			"subtitle": "Сад Тишины",
			"description": "Следующая палата потребует на 12 меньше Созвучия.",
			"modifiers": {"target_consonance_bonus": -12}
		},
		{
			"kind": "resource",
			"title": "Светлая Передышка",
			"subtitle": "Сад Тишины",
			"description": "Немедленно получить 18 Благодати и 1 заряд.",
			"gold": 18,
			"charges": 1
		}
	]


func _build_treasury_offers() -> Array:
	return [
		{
			"kind": "resource",
			"title": "Сундук Благодати",
			"subtitle": "Сокровищница",
			"description": "Немедленно получить 40 Благодати.",
			"gold": 40
		},
		{
			"kind": "resource",
			"title": "Памятный Ларец",
			"subtitle": "Сокровищница",
			"description": "Немедленно получить 24 Благодати и 4 осколка памяти.",
			"gold": 24,
			"memory_shards": 4
		},
		{
			"kind": "resource",
			"title": "Заряженный Ковчег",
			"subtitle": "Сокровищница",
			"description": "Немедленно получить 16 Благодати и 2 заряда.",
			"gold": 16,
			"charges": 2
		}
	]


func _build_archive_offers() -> Array:
	return [
		{
			"kind": "modifier",
			"title": "Чтение Узора",
			"subtitle": "Архив",
			"description": "Следующая палата потребует на 10 меньше Созвучия и даст больше reveal.",
			"modifiers": {"target_consonance_bonus": -10, "reveal_consonance_bonus": 2}
		},
		{
			"kind": "modifier",
			"title": "Предвидение Stock",
			"subtitle": "Архив",
			"description": "Следующая палата мягче накажет за draw и recycle.",
			"modifiers": {"draw_fog_bonus": -1, "fog_limit_bonus": 6}
		},
		{
			"kind": "resource",
			"title": "Записанное Предчувствие",
			"subtitle": "Архив",
			"description": "Немедленно получить 12 Благодати и 1 заряд прозрения.",
			"gold": 12,
			"charges": 1
		}
	]


func _build_legendary_offers(run_state) -> Array:
	var offers := _build_boon_offers(run_state, ["Legendary"], "", 2)
	var relic_ids: Array[String] = []
	for relic_id_variant in run_state.RELIC_DEFS.keys():
		var relic_id := String(relic_id_variant)
		if run_state.relic_ids.has(relic_id):
			continue
		relic_ids.append(relic_id)
	relic_ids.shuffle()
	if not relic_ids.is_empty():
		var relic_id: String = relic_ids[0]
		var relic_data: Dictionary = run_state.get_relic(relic_id)
		offers.append({
				"kind": "relic",
				"title": relic_data.get("title", relic_id),
				"subtitle": "Реликвия",
				"description": relic_data.get("description", ""),
				"relic_id": relic_id
			})
	return offers.slice(0, min(3, offers.size()))


func _build_throne_offers() -> Array:
	return [
		{
			"kind": "resource",
			"title": "Благословение Трона",
			"subtitle": "Финальная милость",
			"description": "Немедленно получить 30 Благодати и 6 осколков памяти.",
			"gold": 30,
			"memory_shards": 6
		},
		{
			"kind": "modifier",
			"title": "Высший Порядок",
			"subtitle": "Финальная милость",
			"description": "Последние ступени требуют меньше Созвучия и прощают больше Тумана.",
			"modifiers": {"target_consonance_bonus": -16, "fog_limit_bonus": 10}
		},
		{
			"kind": "slot_upgrade",
				"title": "Последний Путь",
			"subtitle": "Финальная милость",
				"description": "Усилить Путь Воли перед завершением восхождения.",
			"slot_id": "will"
		}
	]
