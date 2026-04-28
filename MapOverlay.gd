extends CanvasLayer
class_name MapOverlay

signal room_selected(node_id: String)

const NODE_SIZE := Vector2(188, 78)
const NODE_STATUS_ICON_SIZE := Vector2(26, 26)
const VisualCatalogScript = preload("res://VisualCatalog.gd")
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
var main_font_asset: Font
var title_font_asset: Font


func _ready() -> void:
	main_font_asset = VisualCatalogScript.get_font("main")
	title_font_asset = VisualCatalogScript.get_font("title")
	_apply_font(title_label, true)
	_apply_font(subtitle_label)
	_apply_font(progress_label)
	_apply_font(legend_label)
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
	var top_margin: float = 52.0
	var bottom_margin: float = 52.0
	var usable_height: float = max(1.0, map_viewport.size.y - top_margin - bottom_margin)
	var floor_step: float = usable_height / float(max(1, floors.size() - 1))

	for floor_index in range(floors.size()):
		var floor_nodes: Array = floors[floor_index]
		var row_y: float = map_viewport.size.y - bottom_margin - float(floor_index) * floor_step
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
		floor_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		floor_label.position = Vector2(8.0, map_viewport.size.y - bottom_margin - float(floor_index) * floor_step - 12.0)
		floor_label.size = Vector2(92.0, 24.0)
		floor_label.add_theme_font_size_override("font_size", 14)
		_apply_font(floor_label, true)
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
			button.add_theme_font_size_override("font_size", 15)
			_apply_font(button)
			_apply_node_theme(button, node)
			_add_node_status_icon(button, node)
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
		_ellipsize(String(node.get("title", "Зал")), 20),
		marker if marker != "..." else _ellipsize(String(node.get("preview", "")), 20)
	]


func _ellipsize(text: String, max_length: int) -> String:
	if text.length() <= max_length:
		return text
	return text.substr(0, max(0, max_length - 1)) + "…"


func _apply_node_theme(button: Button, node: Dictionary) -> void:
	var room_type := String(node.get("room_type", "green"))
	var is_available := bool(node.get("is_available", false))
	var base_color: Color = TYPE_COLORS.get(room_type, TYPE_COLORS["green"])
	var normal := StyleBoxFlat.new()
	normal.bg_color = base_color if is_available else Color(0.24, 0.25, 0.26, 1.0).lerp(base_color, 0.18)
	normal.corner_radius_top_left = 20
	normal.corner_radius_top_right = 20
	normal.corner_radius_bottom_right = 20
	normal.corner_radius_bottom_left = 20
	normal.border_width_left = 2
	normal.border_width_top = 2
	normal.border_width_right = 2
	normal.border_width_bottom = 2
	normal.border_color = Color(0.92, 0.89, 0.78, 0.75) if is_available else Color(0.48, 0.48, 0.48, 0.55)

	var hover := normal.duplicate()
	hover.bg_color = base_color.lightened(0.08)

	var pressed := normal.duplicate()
	pressed.bg_color = base_color.darkened(0.12)

	var disabled := normal.duplicate()
	disabled.bg_color = Color(0.21, 0.22, 0.23, 1.0).lerp(base_color, 0.16)
	disabled.border_color = Color(0.42, 0.42, 0.42, 0.48)

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_color_override("font_color", Color(0.98, 0.96, 0.90, 1.0))
	button.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
	button.add_theme_color_override("font_pressed_color", Color(1, 1, 1, 1))
	button.add_theme_color_override("font_disabled_color", Color(0.66, 0.66, 0.64, 0.92))


func _add_node_status_icon(button: Button, node: Dictionary) -> void:
	var is_available := bool(node.get("is_available", false))
	var icon_key := "room_open" if is_available else "room_locked"
	var icon_texture: Texture2D = VisualCatalogScript.get_icon(icon_key)
	if icon_texture != null:
		var texture_rect := TextureRect.new()
		texture_rect.texture = icon_texture
		texture_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		texture_rect.position = Vector2(button.size.x - NODE_STATUS_ICON_SIZE.x - 8.0, 6.0)
		texture_rect.size = NODE_STATUS_ICON_SIZE
		texture_rect.modulate = Color(1.0, 0.96, 0.82, 1.0) if is_available else Color(0.70, 0.70, 0.70, 0.95)
		button.add_child(texture_rect)
		return

	var icon_label := Label.new()
	icon_label.text = "🚪" if is_available else "🔒"
	icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_label.position = Vector2(button.size.x - NODE_STATUS_ICON_SIZE.x - 8.0, 4.0)
	icon_label.size = NODE_STATUS_ICON_SIZE
	icon_label.add_theme_font_size_override("font_size", 18)
	icon_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72, 1.0) if is_available else Color(0.72, 0.72, 0.72, 0.95))
	button.add_child(icon_label)


func _add_link(from_position: Vector2, to_position: Vector2) -> void:
	var line := Line2D.new()
	line.width = 5.0
	line.default_color = Color(0.85, 0.82, 0.72, 0.55)
	line.add_point(from_position)
	line.add_point(to_position)
	map_links.add_child(line)


func _apply_font(control: Control, use_title_font: bool = false) -> void:
	var selected_font := main_font_asset
	if use_title_font and title_font_asset != null:
		selected_font = title_font_asset

	if selected_font != null:
		control.add_theme_font_override("font", selected_font)


func _on_node_pressed(node_id: String) -> void:
	room_selected.emit(node_id)
