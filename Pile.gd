extends Node2D
class_name Pile

enum PileType {
	STOCK,
	WASTE,
	FOUNDATION,
	TABLEAU,
	RESERVE
}

const HITBOX_SIZE := Vector2(120, 160)
const FACE_DOWN_SPACING := 24.0
const FACE_UP_SPACING := 42.0
const WASTE_SPACING := 28.0
const SLOT_BORDER_COLOR := Color(0.85, 0.83, 0.72, 0.9)
const SLOT_FILL_COLOR := Color(0.14, 0.24, 0.18, 0.35)
const HIGHLIGHT_VALID_COLOR := Color(0.35, 0.85, 0.45, 0.55)
const HIGHLIGHT_INVALID_COLOR := Color(0.9, 0.3, 0.3, 0.45)

enum HighlightState {
	NONE,
	VALID,
	INVALID
}

@export var pile_type: PileType

var cards: Array[Card] = []
var highlight_state := HighlightState.NONE
var face_down_spacing := FACE_DOWN_SPACING
var face_up_spacing := FACE_UP_SPACING
var waste_spacing := WASTE_SPACING


func add_card(card: Card) -> void:
	add_cards([card])


func add_cards(cards_to_add: Array[Card]) -> void:
	for card in cards_to_add:
		cards.append(card)
		if card.get_parent() != self:
			if card.get_parent() != null:
				card.reparent(self)
			else:
				add_child(card)
	update_layout()
	queue_redraw()


func remove_card(card: Card) -> void:
	cards.erase(card)
	update_layout()
	queue_redraw()


func extract_cards_from(card: Card) -> Array[Card]:
	var index := cards.find(card)
	if index == -1:
		return []

	var extracted: Array[Card] = []
	for i in range(index, cards.size()):
		extracted.append(cards[i])

	cards = cards.slice(0, index)
	update_layout()
	queue_redraw()
	return extracted


func get_top_card() -> Card:
	if cards.is_empty():
		return null
	return cards.back()


func is_top_card(card: Card) -> bool:
	return get_top_card() == card


func reveal_top_card() -> bool:
	if pile_type != PileType.TABLEAU:
		return false

	var top := get_top_card()
	if top != null and not top.is_face_up:
		top.set_face_up(true)
		return true

	return false


func update_layout() -> void:
	var y_offset := 0.0
	var visible_waste_cards: int = _get_visible_waste_cards()
	var waste_start_index: int = max(0, cards.size() - visible_waste_cards)

	for i in range(cards.size()):
		var card := cards[i]
		card.visible = true
		card.z_index = i

		match pile_type:
			PileType.TABLEAU:
				card.position = Vector2(0, y_offset)
				y_offset += face_up_spacing if card.is_face_up else face_down_spacing

			PileType.FOUNDATION, PileType.STOCK, PileType.RESERVE:
				card.position = Vector2.ZERO

			PileType.WASTE:
				if i < waste_start_index:
					card.visible = false
					card.position = Vector2.ZERO
				else:
					var visible_index: int = i - waste_start_index
					card.position = Vector2(-visible_index * waste_spacing, 0)

	queue_redraw()


func set_layout_spacing(new_face_down_spacing: float, new_face_up_spacing: float, new_waste_spacing: float) -> void:
	face_down_spacing = max(8.0, new_face_down_spacing)
	face_up_spacing = max(12.0, new_face_up_spacing)
	waste_spacing = max(12.0, new_waste_spacing)
	update_layout()


func contains_global_point(point: Vector2) -> bool:
	var local_point := to_local(point)
	var rect := _get_hit_rect()
	return rect.has_point(local_point)


func set_highlight(new_state: HighlightState) -> void:
	if highlight_state == new_state:
		return

	highlight_state = new_state
	queue_redraw()


func clear_highlight() -> void:
	set_highlight(HighlightState.NONE)


func _draw() -> void:
	var rect := _get_slot_rect()
	var fill_color := SLOT_FILL_COLOR

	match highlight_state:
		HighlightState.VALID:
			fill_color = HIGHLIGHT_VALID_COLOR
		HighlightState.INVALID:
			fill_color = HIGHLIGHT_INVALID_COLOR

	draw_rect(rect, fill_color, true)
	draw_rect(rect, SLOT_BORDER_COLOR, false, 3.0)


func _get_hit_rect() -> Rect2:
	var width := HITBOX_SIZE.x
	var height := HITBOX_SIZE.y

	match pile_type:
		PileType.TABLEAU:
			height = max(height, _get_tableau_height())
		PileType.WASTE:
			var visible_waste_cards := _get_visible_waste_cards()
			width = max(width, HITBOX_SIZE.x + max(0.0, (visible_waste_cards - 1) * waste_spacing))
			return Rect2(
				Vector2(-HITBOX_SIZE.x / 2.0 - max(0.0, (visible_waste_cards - 1) * waste_spacing), -HITBOX_SIZE.y / 2.0),
				Vector2(width, height)
			)

	return Rect2(Vector2(-HITBOX_SIZE.x / 2.0, -HITBOX_SIZE.y / 2.0), Vector2(width, height))


func _get_slot_rect() -> Rect2:
	return Rect2(Vector2(-HITBOX_SIZE.x / 2.0, -HITBOX_SIZE.y / 2.0), HITBOX_SIZE)


func _get_tableau_height() -> float:
	if cards.is_empty():
		return HITBOX_SIZE.y

	var extra_height := 0.0
	for i in range(cards.size() - 1):
		extra_height += face_up_spacing if cards[i].is_face_up else face_down_spacing

	return HITBOX_SIZE.y + extra_height


func _get_visible_waste_cards() -> int:
	return min(3, cards.size())
