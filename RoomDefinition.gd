extends RefCounted
class_name RoomDefinition

const ROOM_SEQUENCE := [
	{
		"room_id": "green_entry",
		"room_type": "green",
		"difficulty": "easy",
		"title": "Изумрудный Зал",
		"description": "Мягкое вступительное испытание. Собирай foundation и удерживай Туман под контролем.",
		"target_consonance": 80,
		"fog_limit": 55,
		"memory_reward": 6,
		"perfect_memory_bonus": 4,
		"abandon_penalty_percent": 0,
		"abandon_warning": "Изумрудный зал отпускает путника без взысканий.",
		"foundation_consonance": 12,
		"reveal_consonance": 6,
		"tableau_consonance": 2,
		"foundation_fog_change": -1,
		"reveal_fog_change": -2,
		"draw_fog": 1,
		"recycle_fog": 8,
		"perfect_clear_bonus": 20
	},
	{
		"room_id": "scarlet_archive",
		"room_type": "red",
		"difficulty": "hard",
		"title": "Алый Архив",
		"description": "Более жёсткая палата. Расклад щедрее на Созвучие, но Туман копится быстрее.",
		"target_consonance": 96,
		"fog_limit": 52,
		"memory_reward": 9,
		"perfect_memory_bonus": 5,
		"abandon_penalty_percent": 35,
		"abandon_warning": "Досрочный уход из Алого Архива сотрёт часть собранных осколков памяти.",
		"foundation_consonance": 14,
		"reveal_consonance": 5,
		"tableau_consonance": 3,
		"foundation_fog_change": -1,
		"reveal_fog_change": -1,
		"draw_fog": 2,
		"recycle_fog": 9,
		"perfect_clear_bonus": 24
	},
	{
		"room_id": "golden_gallery",
		"room_type": "treasury",
		"difficulty": "elite",
		"title": "Золотая Галерея",
		"description": "Финальная палата короткого забега. Нужен высокий ритм и чистая игра.",
		"target_consonance": 112,
		"fog_limit": 58,
		"memory_reward": 12,
		"perfect_memory_bonus": 6,
		"abandon_penalty_percent": 50,
		"abandon_warning": "Уход из Золотой Галереи заберёт половину добытых осколков памяти.",
		"foundation_consonance": 15,
		"reveal_consonance": 6,
		"tableau_consonance": 3,
		"foundation_fog_change": -2,
		"reveal_fog_change": -2,
		"draw_fog": 2,
		"recycle_fog": 10,
		"perfect_clear_bonus": 30
	}
]


static func build_room_definition(index: int) -> Dictionary:
	var safe_index: int = clamp(index, 0, ROOM_SEQUENCE.size() - 1)
	return ROOM_SEQUENCE[safe_index].duplicate(true)
