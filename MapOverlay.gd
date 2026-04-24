extends CanvasLayer
class_name MapOverlay

signal room_selected(node_id: String)

const NODE_SIZE := Vector2(220, 108)
const TYPE_COLORS := {
	"green": Color(0.20, 0.48, 0.28, 1.0),
	"red": Color(0.52, 0.18, 0.18, 1.0),
	"treasury": Color(0.62, 0.50, 0.16, 1.0),
	"shrine": Color(0.23, 0.38, 0.47, 1.0),
	"workshop": Color(0.40, 0.28, 0.18, 1.0),
	"quiet_garden": Color(0.16, 0.40, 0.34, 1.0),
	"archive": Color(0.24, 0.24, 0.42, 1.0),
	"legendary": Color(0.54, 0.32, 0.16, 1.0),
	"trial": Color(0.44, 0.26, 0.14, 1.0),
	"throne": Color(0.62, 0.58, 0.28, 1.0)
}

@onready var title_label: Label = $MapPanel/TitleLabel
@onready var subtitle_label: Label = $MapPanel/SubtitleLabel
@onready var progress_label: Label = $MapPanel/ProgressLabel
@onready var legend_label: Label = $MapPanel/LegendLabel
@onready var map_viewport: Control = $MapPanel/MapViewport
@onready var map_links: Node2D = $MapPanel/MapViewport/MapLinks
@onready var map_buttons: Control = $MapPanel/MapViewport/MapButtons

var current_map_state: Dictionary = {}


func _ready() -> void:
	map_viewport.resized.connect(_rebuild_map)


func set_map_state(map_state: Dictionary, run_state, hint_text: String = "") -> void:
	current_map_state = map_state.duplicate(true)
	var cleared := int(current_map_state.get("completed_rooms", 0))
	var total := int(current_map_state.get("total_rooms", 0))
	var next_choices := Array(current_map_state.get("available_node_ids", []))
	var next_biome := ""
	var floors: Array = current_map_state.get("floors", [])
	for floor_variant in floors:
		for node_variant in Array(floor_variant):
			var node: Dictionary = node_variant
			if bool(node.get("is_available", false)):
				next_biome = String(node.get("biome_name", ""))
				break
		if next_biome != "":
			break

	title_label.text = "Карта башни"
	subtitle_label.text = hint_text if hint_text != "" else "Выбери следующий зал. Путь сужается после каждого решения."
	progress_label.text = "Пройдено этажей: %d / %d\nТекущий биом: %s\nБлагодать: %d    Осколки: %d    Заряды: %d\nСледующих путей: %d" % [
		cleared,
		total,
		next_biome,
		run_state.gold,
		run_state.memory_shards,
		run_state.ability_charges,
		next_choices.size()
	]
	legend_label.text = "Зелёная: передышка    Красная: риск    Сокровищница: награда    Святилище: восстановление    Испытание: элита"

	_rebuild_map()


func _rebuild_map() -> void:
	for child in map_buttons.get_children():
		child.queue_free()
	for child in map_links.get_children():
		child.queue_free()

	var floors: Array = current_map_state.get("floors", [])
	if floors.is_empty():
		return
	if map_viewport.size.x <= 0.0 or map_viewport.size.y <= 0.0:
		return

	var positions: Dictionary = {}
	var top_margin: float = 68.0
	var bottom_margin: float = 52.0
	var usable_height: float = max(1.0, map_viewport.size.y - top_margin - bottom_margin)
	var floor_step: float = usable_height / float(max(1, floors.size() - 1))

	for floor_index in range(floors.size()):
		var floor_nodes: Array = floors[floor_index]
		var row_y: float = top_margin + float(floor_index) * floor_step
		var columns: int = max(1, floor_nodes.size())
		var horizontal_step: float = map_viewport.size.x / float(columns + 1)

		for node_index in range(floor_nodes.size()):
			var node: Dictionary = floor_nodes[node_index]
			var node_id := String(node.get("node_id", ""))
			var position := Vector2(horizontal_step * float(node_index + 1), row_y)
			positions[node_id] = position

	for floor in floors:
		for node_variant in floor:
			var node: Dictionary = node_variant
			var from_id := String(node.get("node_id", ""))
			var from_position := Vector2(positions.get(from_id, Vector2.ZERO))
			for connection_id_variant in Array(node.get("connections", [])):
				var connection_id := String(connection_id_variant)
				if not positions.has(connection_id):
					continue
				_add_link(from_position, Vector2(positions[connection_id]))

	for floor_index in range(floors.size()):
		var floor_label := Label.new()
		floor_label.text = "Этаж %d" % (floor_index + 1)
		floor_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		floor_label.position = Vector2(16.0, top_margin - 24.0 + float(floor_index) * floor_step)
		floor_label.size = Vector2(120.0, 24.0)
		map_buttons.add_child(floor_label)

	for floor in floors:
		for node_variant in floor:
			var node: Dictionary = node_variant
			var node_id := String(node.get("node_id", ""))
			var button := Button.new()
			var position := Vector2(positions.get(node_id, Vector2.ZERO))
			button.custom_minimum_size = NODE_SIZE
			button.position = position - NODE_SIZE * 0.5
			button.size = NODE_SIZE
			button.alignment = HORIZONTAL_ALIGNMENT_CENTER
			button.text = _format_node_text(node)
			_apply_node_theme(button, node)
			button.disabled = not bool(node.get("is_available", false))
			button.pressed.connect(_on_node_pressed.bind(node_id))
			map_buttons.add_child(button)


func _format_node_text(node: Dictionary) -> String:
	var marker := "..."
	if bool(node.get("is_available", false)):
		marker = "Выбор"
	elif bool(node.get("is_cleared", false)):
		marker = "Очищено"
	elif bool(node.get("is_current", false)):
		marker = "Текущий"

	return "%s\n%s\n%s" % [
		node.get("type_label", "Комната"),
		"%s\n%s" % [node.get("biome_name", ""), node.get("title", "Зал")],
		marker if marker != "..." else node.get("preview", "")
	]


func _apply_node_theme(button: Button, node: Dictionary) -> void:
	var room_type := String(node.get("room_type", "green"))
	var base_color: Color = TYPE_COLORS.get(room_type, TYPE_COLORS["green"])
	var normal := StyleBoxFlat.new()
	normal.bg_color = base_color
	normal.corner_radius_top_left = 20
	normal.corner_radius_top_right = 20
	normal.corner_radius_bottom_right = 20
	normal.corner_radius_bottom_left = 20
	normal.border_width_left = 2
	normal.border_width_top = 2
	normal.border_width_right = 2
	normal.border_width_bottom = 2
	normal.border_color = Color(0.92, 0.89, 0.78, 0.75)

	var hover := normal.duplicate()
	hover.bg_color = base_color.lightened(0.08)

	var pressed := normal.duplicate()
	pressed.bg_color = base_color.darkened(0.12)

	var disabled := normal.duplicate()
	disabled.bg_color = base_color.darkened(0.34)
	disabled.border_color = Color(0.62, 0.61, 0.58, 0.45)

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_color_override("font_color", Color(0.98, 0.96, 0.90, 1.0))
	button.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
	button.add_theme_color_override("font_pressed_color", Color(1, 1, 1, 1))
	button.add_theme_color_override("font_disabled_color", Color(0.88, 0.85, 0.78, 0.88))


func _add_link(from_position: Vector2, to_position: Vector2) -> void:
	var line := Line2D.new()
	line.width = 5.0
	line.default_color = Color(0.85, 0.82, 0.72, 0.55)
	line.add_point(from_position)
	line.add_point(to_position)
	map_links.add_child(line)


func _on_node_pressed(node_id: String) -> void:
	room_selected.emit(node_id)
