extends CanvasLayer
class_name UI_Manager

const VisualCatalogScript = preload("res://VisualCatalog.gd")

const LEFT_PANEL_WIDTH := 400.0
const RIGHT_PANEL_WIDTH := 400.0
const MIN_SIDE_PANEL_WIDTH := 260.0
const MAX_SIDE_PANEL_WIDTH := 400.0
const DESKTOP_SAFE_MARGIN := 18.0
const MOBILE_SAFE_MARGIN := 34.0
const PANEL_SEPARATION := 18
const SLOT_SIZE := Vector2(120.0, 160.0)

@export var piles_root_path: NodePath = NodePath("../Piles")
@export var board_backdrop_path: NodePath = NodePath("../BoardBackdrop")
@export var resource_backdrop_path: NodePath = NodePath("../ResourceBackdrop")

@onready var root_control: Control = $Root
@onready var safe_area: MarginContainer = $Root/SafeArea
@onready var main_layout: HBoxContainer = $Root/SafeArea/MainLayout
@onready var left_panel: Control = $Root/SafeArea/MainLayout/LeftPanel
@onready var center_panel: Control = $Root/SafeArea/MainLayout/CenterPanel
@onready var right_panel: Control = $Root/SafeArea/MainLayout/RightPanel

var piles_root: Node2D
var board_backdrop: ColorRect
var resource_backdrop: ColorRect
var main_font_asset: Font
var title_font_asset: Font


func _ready() -> void:
	piles_root = get_node_or_null(piles_root_path) as Node2D
	if piles_root == null and get_parent() != null:
		piles_root = get_parent().get_node_or_null("Piles") as Node2D
	board_backdrop = get_node_or_null(board_backdrop_path) as ColorRect
	if board_backdrop == null and get_parent() != null:
		board_backdrop = get_parent().get_node_or_null("BoardBackdrop") as ColorRect
	resource_backdrop = get_node_or_null(resource_backdrop_path) as ColorRect
	if resource_backdrop == null and get_parent() != null:
		resource_backdrop = get_parent().get_node_or_null("ResourceBackdrop") as ColorRect

	main_font_asset = VisualCatalogScript.get_font("main")
	title_font_asset = VisualCatalogScript.get_font("title")
	_apply_fonts(root_control)
	_prepare_transparent_gameplay_panels()

	if not get_viewport().size_changed.is_connected(refresh_layout):
		get_viewport().size_changed.connect(refresh_layout)

	refresh_layout()


func refresh_layout() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_apply_safe_area(viewport_size)
	_adjust_panel_widths(viewport_size)
	_layout_piles()
	call_deferred("_layout_piles")
	call_deferred("_layout_piles_after_container_update")


func _layout_piles_after_container_update() -> void:
	await get_tree().process_frame
	_layout_piles()


func get_center_board_rect() -> Rect2:
	return center_panel.get_global_rect()


func _apply_safe_area(viewport_size: Vector2) -> void:
	var fallback_margin := MOBILE_SAFE_MARGIN if _is_mobile_like(viewport_size) else DESKTOP_SAFE_MARGIN
	var margins := {
		"left": fallback_margin,
		"top": fallback_margin,
		"right": fallback_margin,
		"bottom": fallback_margin
	}

	if DisplayServer.has_method("get_display_safe_area") and DisplayServer.has_method("window_get_size"):
		var safe_rect: Rect2i = DisplayServer.get_display_safe_area()
		var window_size: Vector2i = DisplayServer.window_get_size()
		if safe_rect.size.x > 0 and safe_rect.size.y > 0 and window_size.x > 0 and window_size.y > 0:
			var scale := Vector2(viewport_size.x / float(window_size.x), viewport_size.y / float(window_size.y))
			margins["left"] = max(fallback_margin, float(safe_rect.position.x) * scale.x)
			margins["top"] = max(fallback_margin, float(safe_rect.position.y) * scale.y)
			margins["right"] = max(fallback_margin, float(window_size.x - safe_rect.end.x) * scale.x)
			margins["bottom"] = max(fallback_margin, float(window_size.y - safe_rect.end.y) * scale.y)

	safe_area.add_theme_constant_override("margin_left", int(margins["left"]))
	safe_area.add_theme_constant_override("margin_top", int(margins["top"]))
	safe_area.add_theme_constant_override("margin_right", int(margins["right"]))
	safe_area.add_theme_constant_override("margin_bottom", int(margins["bottom"]))
	main_layout.add_theme_constant_override("separation", PANEL_SEPARATION)


func _adjust_panel_widths(viewport_size: Vector2) -> void:
	var target_left := LEFT_PANEL_WIDTH
	var target_right := RIGHT_PANEL_WIDTH

	if viewport_size.x < 1600.0:
		target_left = clamp(viewport_size.x * 0.22, MIN_SIDE_PANEL_WIDTH, MAX_SIDE_PANEL_WIDTH)
		target_right = clamp(viewport_size.x * 0.22, MIN_SIDE_PANEL_WIDTH, MAX_SIDE_PANEL_WIDTH)

	left_panel.custom_minimum_size.x = target_left
	right_panel.custom_minimum_size.x = target_right
	center_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _layout_piles() -> void:
	if piles_root == null:
		return

	var center_rect := center_panel.get_global_rect()
	var right_rect := right_panel.get_global_rect()
	if center_rect.size.x <= 0.0 or center_rect.size.y <= 0.0:
		return

	piles_root.position = Vector2.ZERO
	_layout_backdrop(board_backdrop, center_rect)
	_layout_backdrop(resource_backdrop, right_rect)
	_layout_tableau(center_rect)
	_layout_resources(right_rect)
	_update_pile_spacing(center_rect)


func _prepare_transparent_gameplay_panels() -> void:
	center_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if center_panel is Panel:
		(center_panel as Panel).add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	right_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	if right_panel is Panel:
		(right_panel as Panel).add_theme_stylebox_override("panel", StyleBoxEmpty.new())


func _layout_backdrop(backdrop: ColorRect, target_rect: Rect2) -> void:
	if backdrop == null:
		return

	backdrop.position = target_rect.position
	backdrop.size = target_rect.size


func _layout_tableau(center_rect: Rect2) -> void:
	var usable_width: float = maxf(SLOT_SIZE.x, center_rect.size.x - SLOT_SIZE.x)
	var step: float = clampf(usable_width / 6.0, Card.CARD_SIZE.x + 8.0, 174.0)
	var total_width: float = step * 6.0
	var start_x: float = center_rect.position.x + center_rect.size.x * 0.5 - total_width * 0.5
	var tableau_y: float = center_rect.position.y + maxf(190.0, center_rect.size.y * 0.24)

	for i in range(7):
		var pile := _get_pile("Tableau_%d" % [i + 1])
		if pile != null:
			pile.position = Vector2(start_x + step * float(i), tableau_y)


func _layout_resources(right_rect: Rect2) -> void:
	if right_rect.size.x <= 0.0 or right_rect.size.y <= 0.0:
		return

	var left_x: float = right_rect.position.x + right_rect.size.x * 0.30
	var right_x: float = right_rect.position.x + right_rect.size.x * 0.72
	var center_x: float = right_rect.position.x + right_rect.size.x * 0.5
	var top_y: float = right_rect.position.y + maxf(220.0, right_rect.size.y * 0.24)
	var foundation_y: float = top_y + 210.0
	var second_foundation_y: float = foundation_y + 190.0
	var reserve_y: float = minf(right_rect.end.y - 110.0, second_foundation_y + 200.0)

	_set_pile_position("Stock", Vector2(left_x, top_y))
	_set_pile_position("Waste", Vector2(right_x, top_y))
	_set_pile_position("Foundation_1", Vector2(left_x, foundation_y))
	_set_pile_position("Foundation_2", Vector2(right_x, foundation_y))
	_set_pile_position("Foundation_3", Vector2(left_x, second_foundation_y))
	_set_pile_position("Foundation_4", Vector2(right_x, second_foundation_y))
	_set_pile_position("Reserve", Vector2(center_x, reserve_y))


func _update_pile_spacing(center_rect: Rect2) -> void:
	var tableau_top: float = center_rect.position.y + maxf(190.0, center_rect.size.y * 0.24) - SLOT_SIZE.y * 0.5
	var available_stack_height: float = maxf(420.0, center_rect.end.y - tableau_top - SLOT_SIZE.y - 16.0)
	var face_up_spacing: float = clampf(available_stack_height / 18.0, 28.0, Pile.FACE_UP_SPACING)
	var face_down_spacing: float = clampf(face_up_spacing * 0.55, 16.0, Pile.FACE_DOWN_SPACING)
	var waste_spacing: float = clampf(center_rect.size.x * 0.03, 22.0, Pile.WASTE_SPACING)

	for child in piles_root.get_children():
		if child is Pile:
			(child as Pile).set_layout_spacing(face_down_spacing, face_up_spacing, waste_spacing)


func _get_pile(pile_name: String) -> Pile:
	if piles_root == null:
		return null
	return piles_root.get_node_or_null(pile_name) as Pile


func _set_pile_position(pile_name: String, pile_position: Vector2) -> void:
	var pile := _get_pile(pile_name)
	if pile != null:
		pile.position = pile_position


func _is_mobile_like(viewport_size: Vector2) -> bool:
	return OS.has_feature("mobile") or DisplayServer.is_touchscreen_available() or viewport_size.x < 1400.0


func _apply_fonts(node: Node) -> void:
	if node is Control:
		_apply_font_to_control(node as Control)

	for child in node.get_children():
		_apply_fonts(child)


func _apply_font_to_control(control: Control) -> void:
	var selected_font := main_font_asset
	if _uses_title_font(control) and title_font_asset != null:
		selected_font = title_font_asset

	if selected_font != null:
		control.add_theme_font_override("font", selected_font)


func _uses_title_font(control: Control) -> bool:
	var node_name := control.name.to_lower()
	return node_name.contains("title") or node_name.contains("header")
