extends RefCounted
class_name RoomController

const DEFAULT_ROOM := {
	"room_id": "green_entry",
	"room_type": "green",
	"title": "Изумрудный Зал",
	"description": "Мягкое вступительное испытание. Собирай foundation и удерживай Туман под контролем.",
	"target_consonance": 80,
	"fog_limit": 55,
	"foundation_consonance": 12,
	"reveal_consonance": 6,
	"tableau_consonance": 2,
	"foundation_fog_change": -1,
	"reveal_fog_change": -2,
	"draw_fog": 1,
	"recycle_fog": 8,
	"perfect_clear_bonus": 20
}

var room_id := ""
var room_type := ""
var room_title := ""
var room_description := ""
var target_consonance := 0
var fog_limit := 0
var current_consonance := 0
var current_fog := 0
var foundation_consonance := 0
var reveal_consonance := 0
var tableau_consonance := 0
var foundation_fog_change := 0
var reveal_fog_change := 0
var draw_fog := 0
var recycle_fog := 0
var perfect_clear_bonus := 0
var completed := false
var failed := false
var completion_announced := false


func start_room(room_definition: Dictionary = DEFAULT_ROOM) -> void:
	room_id = String(room_definition.get("room_id", "room"))
	room_type = String(room_definition.get("room_type", "green"))
	room_title = String(room_definition.get("title", "Комната"))
	room_description = String(room_definition.get("description", ""))
	target_consonance = int(room_definition.get("target_consonance", 80))
	fog_limit = int(room_definition.get("fog_limit", 40))
	foundation_consonance = int(room_definition.get("foundation_consonance", 12))
	reveal_consonance = int(room_definition.get("reveal_consonance", 6))
	tableau_consonance = int(room_definition.get("tableau_consonance", 2))
	foundation_fog_change = int(room_definition.get("foundation_fog_change", -1))
	reveal_fog_change = int(room_definition.get("reveal_fog_change", -2))
	draw_fog = int(room_definition.get("draw_fog", 1))
	recycle_fog = int(room_definition.get("recycle_fog", 8))
	perfect_clear_bonus = int(room_definition.get("perfect_clear_bonus", 20))
	current_consonance = 0
	current_fog = 0
	completed = false
	failed = false
	completion_announced = false


func register_foundation_cards(count: int) -> Dictionary:
	return _apply_progress(count * foundation_consonance, count * foundation_fog_change)


func register_hidden_reveal(count: int = 1) -> Dictionary:
	return _apply_progress(count * reveal_consonance, count * reveal_fog_change)


func register_tableau_move() -> Dictionary:
	return _apply_progress(tableau_consonance, 0)


func register_stock_draw(count: int, fog_multiplier: float = 1.0) -> Dictionary:
	return _apply_progress(0, _scale_fog_growth(count * draw_fog, fog_multiplier))


func register_stock_recycle(fog_multiplier: float = 1.0) -> Dictionary:
	return _apply_progress(0, _scale_fog_growth(recycle_fog, fog_multiplier))


func register_perfect_clear() -> Dictionary:
	return _apply_progress(perfect_clear_bonus, 0)


func add_fog_limit(amount: int) -> void:
	fog_limit = max(1, fog_limit + amount)


func can_continue() -> bool:
	return not failed


func serialize() -> Dictionary:
	return {
		"room_id": room_id,
		"room_type": room_type,
		"title": room_title,
		"description": room_description,
		"target_consonance": target_consonance,
		"fog_limit": fog_limit,
			"current_consonance": current_consonance,
			"current_fog": current_fog,
			"foundation_consonance": foundation_consonance,
			"reveal_consonance": reveal_consonance,
			"tableau_consonance": tableau_consonance,
			"foundation_fog_change": foundation_fog_change,
			"reveal_fog_change": reveal_fog_change,
			"draw_fog": draw_fog,
			"recycle_fog": recycle_fog,
		"perfect_clear_bonus": perfect_clear_bonus,
		"completed": completed,
		"failed": failed,
		"completion_announced": completion_announced
	}


func deserialize(data: Dictionary) -> void:
	room_id = String(data.get("room_id", room_id))
	room_type = String(data.get("room_type", room_type))
	room_title = String(data.get("title", room_title))
	room_description = String(data.get("description", room_description))
	target_consonance = int(data.get("target_consonance", target_consonance))
	fog_limit = int(data.get("fog_limit", fog_limit))
	current_consonance = int(data.get("current_consonance", current_consonance))
	current_fog = int(data.get("current_fog", current_fog))
	foundation_consonance = int(data.get("foundation_consonance", foundation_consonance))
	reveal_consonance = int(data.get("reveal_consonance", reveal_consonance))
	tableau_consonance = int(data.get("tableau_consonance", tableau_consonance))
	foundation_fog_change = int(data.get("foundation_fog_change", foundation_fog_change))
	reveal_fog_change = int(data.get("reveal_fog_change", reveal_fog_change))
	draw_fog = int(data.get("draw_fog", draw_fog))
	recycle_fog = int(data.get("recycle_fog", recycle_fog))
	perfect_clear_bonus = int(data.get("perfect_clear_bonus", perfect_clear_bonus))
	completed = bool(data.get("completed", completed))
	failed = bool(data.get("failed", failed))
	completion_announced = bool(data.get("completion_announced", completion_announced))


func _apply_progress(consonance_delta: int, fog_delta: int) -> Dictionary:
	var result := {
		"consonance_gained": consonance_delta,
		"fog_gained": fog_delta,
		"completed_now": false,
		"failed_now": false
	}

	if failed:
		return result

	if completed and fog_delta > 0:
		fog_delta = 0

	current_consonance += consonance_delta
	current_fog = max(0, current_fog + fog_delta)

	if current_consonance >= target_consonance:
		completed = true
		result["completed_now"] = true

	if not completed and current_fog >= fog_limit:
		failed = true
		result["failed_now"] = true

	return result


func _scale_fog_growth(fog_delta: int, multiplier: float) -> int:
	if fog_delta <= 0:
		return fog_delta
	return int(ceil(float(fog_delta) * max(1.0, multiplier)))
