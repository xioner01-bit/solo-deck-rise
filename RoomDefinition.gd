extends RefCounted
class_name RoomDefinition

const ROOM_TYPE_DEFS := {
	"green": {
		"label": "Зелёная палата",
		"difficulty": "easy",
		"description": "Спокойный зал с мягким ритмом. Даёт время услышать расклад и войти в темп.",
		"target_bonus": -10,
		"fog_limit_bonus": 10,
		"memory_bonus": 0,
		"perfect_memory_bonus": 1,
		"abandon_penalty_percent": 0,
		"abandon_warning": "Зелёная палата отпускает путника без взысканий.",
		"foundation_consonance": 11,
		"reveal_consonance": 6,
		"tableau_consonance": 2,
		"foundation_fog_change": -1,
		"reveal_fog_change": -2,
		"draw_fog": 1,
		"recycle_fog": 8,
		"perfect_clear_bonus": 18,
		"preview": "Безопасный зал и мягкая награда."
	},
	"red": {
		"label": "Красная палата",
		"difficulty": "hard",
		"description": "Суровая палата с быстрым ростом Тумана и щедрой наградой за точную игру.",
		"target_bonus": 6,
		"fog_limit_bonus": -4,
		"memory_bonus": 3,
		"perfect_memory_bonus": 2,
		"abandon_penalty_percent": 35,
		"abandon_warning": "Досрочный уход из Красной палаты сотрёт часть добытых осколков.",
		"foundation_consonance": 14,
		"reveal_consonance": 5,
		"tableau_consonance": 3,
		"foundation_fog_change": -1,
		"reveal_fog_change": -1,
		"draw_fog": 2,
		"recycle_fog": 9,
		"perfect_clear_bonus": 24,
		"preview": "Рискованная палата с редкими дарами."
	},
	"treasury": {
		"label": "Сокровищница",
		"difficulty": "reward",
		"description": "Короткий жадный зал. Награждает Благодатью и даёт передышку перед следующей ступенью.",
		"target_bonus": -12,
		"fog_limit_bonus": 4,
		"memory_bonus": 2,
		"perfect_memory_bonus": 2,
		"abandon_penalty_percent": 15,
		"abandon_warning": "Сокровищница рассыплет часть добычи, если ритуал будет прерван.",
		"foundation_consonance": 12,
		"reveal_consonance": 5,
		"tableau_consonance": 2,
		"foundation_fog_change": -2,
		"reveal_fog_change": -1,
		"draw_fog": 1,
		"recycle_fog": 7,
		"perfect_clear_bonus": 22,
		"preview": "Короткая палата на Благодать."
	},
	"shrine": {
		"label": "Святилище",
		"difficulty": "ritual",
		"description": "Святилище Домов Мастей. После ритуала предлагает благословения одного Дома.",
		"target_bonus": -14,
		"fog_limit_bonus": 8,
		"memory_bonus": 1,
		"perfect_memory_bonus": 2,
		"abandon_penalty_percent": 10,
		"abandon_warning": "Святилище удержит лишь малую часть найденного, если уйти раньше срока.",
		"foundation_consonance": 10,
		"reveal_consonance": 8,
		"tableau_consonance": 2,
		"foundation_fog_change": -1,
		"reveal_fog_change": -3,
		"draw_fog": 1,
		"recycle_fog": 7,
		"perfect_clear_bonus": 20,
		"preview": "Выбор даров одного Дома."
	},
	"workshop": {
		"label": "Мастерская",
		"difficulty": "ritual",
		"description": "Мастерская печатей. Укрепляет один из трёх постоянных слотов Хранителя.",
		"target_bonus": -8,
		"fog_limit_bonus": 6,
		"memory_bonus": 1,
		"perfect_memory_bonus": 1,
		"abandon_penalty_percent": 10,
		"abandon_warning": "Незавершённый ритуал в мастерской рассеивает часть заготовленной силы.",
		"foundation_consonance": 11,
		"reveal_consonance": 6,
		"tableau_consonance": 3,
		"foundation_fog_change": -1,
		"reveal_fog_change": -2,
		"draw_fog": 1,
		"recycle_fog": 8,
		"perfect_clear_bonus": 20,
		"preview": "Усиление или смена печати."
	},
	"quiet_garden": {
		"label": "Сад Тишины",
		"difficulty": "rest",
		"description": "Тихая палата для восстановления ритма. Возвращает устойчивость и очищает Туман.",
		"target_bonus": -16,
		"fog_limit_bonus": 12,
		"memory_bonus": 0,
		"perfect_memory_bonus": 1,
		"abandon_penalty_percent": 0,
		"abandon_warning": "Сад Тишины не взыщет долг за ранний уход.",
		"foundation_consonance": 9,
		"reveal_consonance": 7,
		"tableau_consonance": 2,
		"foundation_fog_change": -2,
		"reveal_fog_change": -3,
		"draw_fog": 0,
		"recycle_fog": 5,
		"perfect_clear_bonus": 16,
		"preview": "Восстановление, тишина и мягкий путь."
	},
	"archive": {
		"label": "Архив",
		"difficulty": "trick",
		"description": "Палата странных правил и скрытого знания. Дарит предвидение следующего пути.",
		"target_bonus": 2,
		"fog_limit_bonus": 0,
		"memory_bonus": 2,
		"perfect_memory_bonus": 2,
		"abandon_penalty_percent": 25,
		"abandon_warning": "Архив не любит прерванных чтений и забирает часть добычи.",
		"foundation_consonance": 13,
		"reveal_consonance": 7,
		"tableau_consonance": 2,
		"foundation_fog_change": -1,
		"reveal_fog_change": -2,
		"draw_fog": 2,
		"recycle_fog": 8,
		"perfect_clear_bonus": 22,
		"preview": "Знание о следующих шагах."
	},
	"legendary": {
		"label": "Легендарная палата",
		"difficulty": "legendary",
		"description": "Особая палата мира. Награждает реликвией или великим благословением.",
		"target_bonus": 8,
		"fog_limit_bonus": -2,
		"memory_bonus": 4,
		"perfect_memory_bonus": 3,
		"abandon_penalty_percent": 40,
		"abandon_warning": "Прерванная легендарная палата рассеивает значительную часть добычи.",
		"foundation_consonance": 15,
		"reveal_consonance": 6,
		"tableau_consonance": 3,
		"foundation_fog_change": -1,
		"reveal_fog_change": -1,
		"draw_fog": 2,
		"recycle_fog": 9,
		"perfect_clear_bonus": 26,
		"preview": "Реликвия или великий дар."
	},
	"trial": {
		"label": "Испытание",
		"difficulty": "elite",
		"description": "Жёсткое испытание с высоким порогом Созвучия. Требует чистой и точной игры.",
		"target_bonus": 12,
		"fog_limit_bonus": -8,
		"memory_bonus": 5,
		"perfect_memory_bonus": 3,
		"abandon_penalty_percent": 50,
		"abandon_warning": "Испытание срежет половину осколков, если ритуал будет прерван.",
		"foundation_consonance": 15,
		"reveal_consonance": 5,
		"tableau_consonance": 3,
		"foundation_fog_change": -1,
		"reveal_fog_change": -1,
		"draw_fog": 2,
		"recycle_fog": 10,
		"perfect_clear_bonus": 28,
		"preview": "Высокие ставки и редкие дары."
	},
	"throne": {
		"label": "Трон Солитера",
		"difficulty": "final",
		"description": "Высшее испытание расклада. Не бой, а сакральная проверка гармонии мастей.",
		"target_bonus": 18,
		"fog_limit_bonus": -10,
		"memory_bonus": 8,
		"perfect_memory_bonus": 5,
		"abandon_penalty_percent": 60,
		"abandon_warning": "Перед Троном Солитера нельзя отступать без тяжёлой потери.",
		"foundation_consonance": 16,
		"reveal_consonance": 7,
		"tableau_consonance": 3,
		"foundation_fog_change": -1,
		"reveal_fog_change": -2,
		"draw_fog": 2,
		"recycle_fog": 10,
		"perfect_clear_bonus": 34,
		"preview": "Финальная фаза Великого Узора."
	}
}
const ROOM_TITLES := {
	"green": ["Изумрудный Проход", "Сад Спокойных Мастей", "Нефритовый Балкон", "Тихая Галерея Листьев"],
	"red": ["Алый Архив", "Рубиновая Капелла", "Багровый Пролёт", "Палата Тлеющих Символов"],
	"treasury": ["Золотая Галерея", "Кладовая Благодати", "Палата Семи Ларцов", "Янтарная Сокровищница"],
	"shrine": ["Святилище Памяти", "Келья Безмолвной Масти", "Лунный Алтарь Расклада", "Обсерватория Шёпота"],
	"workshop": ["Мастерская Печатей", "Палата Резчиков Колоды", "Кузница Узора", "Литейная Благодати"],
	"quiet_garden": ["Сад Тишины", "Зелёная Оранжерея", "Павильон Успокоения", "Тихий Двор Памяти"],
	"archive": ["Архив Перемешанных Судеб", "Зеркальный Коридор", "Склеп Предвидения", "Палата Тайных Индексов"],
	"legendary": ["Легендарная Галерея", "Чертог Эха", "Зал Семи Печатей", "Палата Великого Знака"],
	"trial": ["Чертог Испытания", "Зал Разломанных Узорьев", "Клинковый Порог", "Высокий Суд Мастей"],
	"throne": ["Трон Солитера"]
}


static func get_room_type_data(room_type: String) -> Dictionary:
	return ROOM_TYPE_DEFS.get(room_type, ROOM_TYPE_DEFS["green"])


static func get_room_title(room_type: String, variant_index: int = 0) -> String:
	var titles: Array = ROOM_TITLES.get(room_type, ROOM_TITLES["green"])
	if titles.is_empty():
		return "Комната"
	return String(titles[variant_index % titles.size()])


static func build_room_definition(node_data: Dictionary) -> Dictionary:
	var room_type := String(node_data.get("room_type", "green"))
	var type_data := get_room_type_data(room_type)
	var depth := int(node_data.get("depth", 0))
	var floor_index := int(node_data.get("floor_index", depth))
	var biome_depth := int(node_data.get("biome_depth", depth))
	var target_consonance := 76 + depth * 8 + biome_depth * 4 + int(type_data.get("target_bonus", 0))
	var fog_limit := 54 + biome_depth * 3 + int(type_data.get("fog_limit_bonus", 0))
	var memory_reward := 6 + biome_depth * 2 + int(type_data.get("memory_bonus", 0))
	var perfect_memory_bonus := 4 + int(type_data.get("perfect_memory_bonus", 0))

	return {
		"room_id": String(node_data.get("node_id", room_type)),
		"room_type": room_type,
		"biome_id": String(node_data.get("biome_id", "")),
		"biome_name": String(node_data.get("biome_name", "")),
		"difficulty": String(type_data.get("difficulty", "easy")),
		"title": String(node_data.get("title", get_room_title(room_type, floor_index))),
		"description": String(type_data.get("description", "")),
		"target_consonance": max(36, target_consonance),
		"fog_limit": max(24, fog_limit),
		"memory_reward": max(1, memory_reward),
		"perfect_memory_bonus": max(1, perfect_memory_bonus),
		"abandon_penalty_percent": int(type_data.get("abandon_penalty_percent", 0)),
		"abandon_warning": String(type_data.get("abandon_warning", "")),
		"foundation_consonance": int(type_data.get("foundation_consonance", 12)),
		"reveal_consonance": int(type_data.get("reveal_consonance", 6)),
		"tableau_consonance": int(type_data.get("tableau_consonance", 2)),
		"foundation_fog_change": int(type_data.get("foundation_fog_change", -1)),
		"reveal_fog_change": int(type_data.get("reveal_fog_change", -2)),
		"draw_fog": int(type_data.get("draw_fog", 1)),
		"recycle_fog": int(type_data.get("recycle_fog", 8)),
		"perfect_clear_bonus": int(type_data.get("perfect_clear_bonus", 20))
	}
