extends Node
class_name DeckManager

signal round_won(summary)
signal round_lost(summary)
signal consonance_leveled(level: int)
signal combo_multiplier_changed(multiplier: float)
signal path_synergy_triggered(synergy_id: String, data: Dictionary)

const DEFAULT_DRAW_COUNT := 3
const MAX_HISTORY := 64
const CORRUPTED_FOG_GROWTH_BONUS := 0.20
const RunState = preload("res://RunState.gd")
const SolitaireRules = preload("res://SolitaireRules.gd")
const RoomControllerScript = preload("res://RoomController.gd")
const VisualCatalogScript = preload("res://VisualCatalog.gd")

@export var card_scene: PackedScene
@export var piles_node: Node2D
@export var removed_zone_path: NodePath
@export var status_label_path: NodePath
@export var stats_label_path: NodePath
@export var charges_label_path: NodePath
@export var room_label_path: NodePath
@export var consonance_label_path: NodePath
@export var fog_label_path: NodePath
@export var consonance_bar_path: NodePath
@export var fog_bar_path: NodePath
@export var ability_button_1_path: NodePath
@export var ability_button_2_path: NodePath
@export var ability_button_3_path: NodePath

var deck: Array[Card] = []
var tableau_piles: Array[Pile] = []
var foundation_piles: Array[Pile] = []
var all_piles: Array[Pile] = []

var stock_pile: Pile
var waste_pile: Pile
var reserve_pile: Pile

var dragged_cards: Array[Card] = []
var drag_origin_pile: Pile
var drag_offsets: Array[Vector2] = []
var drag_mouse_offset := Vector2.ZERO
var pending_drag_snapshot: Dictionary = {}
var pending_target_ability_id := ""
var target_mode_message := ""

var run_state: RunState = RunState.new()
var rules: SolitaireRules = SolitaireRules.new()
var room_controller = RoomControllerScript.new()
var history_stack: Array[Dictionary] = []
var round_active := false
var round_paused := false
var last_reported_second := -1
var current_room_corruption_chance := 0.0

@onready var board_root: Node = get_parent()
@onready var removed_zone: Node = get_node_or_null(removed_zone_path)

var status_label: Label
var stats_label: Label
var charges_label: Label
var room_label: Label
var consonance_label: Label
var fog_label: Label
var consonance_bar: ProgressBar
var fog_bar: ProgressBar
var ability_buttons: Array[Button] = []
var path_passive_label: Label
var learned_ability_bar: HBoxContainer
var ability_popup_panel: PanelContainer
var ability_popup_label: Label


func _ready() -> void:
	randomize()
	init_piles()
	bind_ui_nodes()
	connect_ui()
	update_ui("Выберите способность перед стартом раунда.")


func _process(delta: float) -> void:
	if not round_active or round_paused:
		return

	run_state.elapsed_seconds += delta
	var elapsed_whole_seconds := int(floor(run_state.elapsed_seconds))
	if elapsed_whole_seconds != last_reported_second:
		last_reported_second = elapsed_whole_seconds
		update_ui()


func _input(event: InputEvent) -> void:
	if not round_active or round_paused:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			handle_left_press(event.position, event.double_click)
		else:
			handle_left_release(event.position)

	elif event is InputEventMouseMotion and not dragged_cards.is_empty():
		update_drag(event.position)


func generate_draft_choices() -> Array[String]:
	var ids: Array[String] = []
	for ability_id in RunState.ABILITY_DEFS.keys():
		ids.append(String(ability_id))

	ids.shuffle()
	return ids.slice(0, min(3, ids.size()))


func initialize_run(selected_ability_ids: Array[String], run_modifiers: Dictionary = {}, seal_passive_ids: Array[String] = []) -> void:
	bind_ui_nodes()
	if ability_buttons.is_empty():
		connect_ui()

	clear_existing_cards()
	clear_all_highlights()
	clear_drag_state()
	history_stack.clear()
	pending_drag_snapshot.clear()
	pending_target_ability_id = ""
	target_mode_message = ""
	round_active = false
	round_paused = false
	last_reported_second = -1
	room_controller = RoomControllerScript.new()
	room_controller.start_room(RoomControllerScript.DEFAULT_ROOM)

	run_state = RunState.new()
	var resolved_abilities := selected_ability_ids.duplicate()
	run_state.reset_for_new_round(resolved_abilities, run_modifiers, seal_passive_ids)
	_connect_run_state_signals()
	update_ui("Поход начат. Выбери зал на карте башни.")


func start_new_game(selected_ability_ids: Array[String], room_definition: Dictionary = {}, run_modifiers: Dictionary = {}) -> void:
	initialize_run(selected_ability_ids, run_modifiers)
	_start_room(room_definition)


func start_next_room(room_definition: Dictionary) -> void:
	bind_ui_nodes()
	if ability_buttons.is_empty():
		connect_ui()
	_start_room(room_definition)


func _start_room(room_definition: Dictionary = {}) -> void:
	clear_existing_cards()
	clear_all_highlights()
	clear_drag_state()
	history_stack.clear()
	pending_drag_snapshot.clear()
	pending_target_ability_id = ""
	target_mode_message = ""
	room_controller = RoomControllerScript.new()
	room_controller.start_room(room_definition if not room_definition.is_empty() else RoomControllerScript.DEFAULT_ROOM)
	current_room_corruption_chance = float(room_definition.get("corruption_chance", 0.0))
	deck.clear()
	create_deck()
	shuffle_deck()
	deal_solitaire()
	round_active = true
	round_paused = false
	last_reported_second = -1
	_push_history()
	update_ui("Раунд начался. Набери достаточно Созвучия и не переполни Туман.")


func set_round_paused(paused: bool) -> void:
	if round_paused == paused:
		return

	round_paused = paused
	if paused:
		clear_all_highlights()
		clear_drag_state()
		pending_target_ability_id = ""
		target_mode_message = ""
	update_ui("Пауза." if paused else "Возвращаемся к раскладу.")


func get_current_room_data() -> Dictionary:
	return {
		"room_id": room_controller.room_id,
		"room_type": room_controller.room_type,
		"title": room_controller.room_title,
		"description": room_controller.room_description
	}


func init_piles() -> void:
	all_piles.clear()
	tableau_piles.clear()
	foundation_piles.clear()
	stock_pile = null
	waste_pile = null
	reserve_pile = null

	for child in piles_node.get_children():
		if child is not Pile:
			continue

		var pile: Pile = child as Pile
		all_piles.append(pile)

		match pile.pile_type:
			Pile.PileType.TABLEAU:
				tableau_piles.append(pile)
			Pile.PileType.FOUNDATION:
				foundation_piles.append(pile)
			Pile.PileType.STOCK:
				stock_pile = pile
			Pile.PileType.WASTE:
				waste_pile = pile
			Pile.PileType.RESERVE:
				reserve_pile = pile


func connect_ui() -> void:
	bind_ui_nodes()
	ability_buttons.clear()
	var button_paths := [ability_button_1_path, ability_button_2_path, ability_button_3_path]
	for i in range(button_paths.size()):
		var button := get_node_or_null(button_paths[i]) as Button
		if button == null:
			continue

		ability_buttons.append(button)
		var callable := Callable(self, "_on_ability_button_pressed").bind(i)
		if not button.pressed.is_connected(callable):
			button.pressed.connect(callable)

	if ability_buttons.is_empty():
		var fallback_buttons := [
			get_node_or_null("../HudLayer/Root/SafeArea/MainLayout/LeftPanel/AbilityButton1"),
			get_node_or_null("../HudLayer/Root/SafeArea/MainLayout/LeftPanel/AbilityButton2"),
			get_node_or_null("../HudLayer/Root/SafeArea/MainLayout/LeftPanel/AbilityButton3")
		]
		for i in range(fallback_buttons.size()):
			var fallback_button := fallback_buttons[i] as Button
			if fallback_button == null:
				continue
			ability_buttons.append(fallback_button)
			var fallback_callable := Callable(self, "_on_ability_button_pressed").bind(i)
			if not fallback_button.pressed.is_connected(fallback_callable):
				fallback_button.pressed.connect(fallback_callable)


func _connect_run_state_signals() -> void:
	if not run_state.combo_multiplier_changed.is_connected(_on_run_combo_multiplier_changed):
		run_state.combo_multiplier_changed.connect(_on_run_combo_multiplier_changed)
	if not run_state.path_synergy_triggered.is_connected(_on_run_path_synergy_triggered):
		run_state.path_synergy_triggered.connect(_on_run_path_synergy_triggered)


func bind_ui_nodes() -> void:
	if removed_zone == null:
		removed_zone = get_node_or_null(removed_zone_path)
		if removed_zone == null:
			removed_zone = get_node_or_null("../RemovedZone")

	status_label = get_node_or_null(status_label_path)
	stats_label = get_node_or_null(stats_label_path)
	charges_label = get_node_or_null(charges_label_path)
	room_label = get_node_or_null(room_label_path)
	consonance_label = get_node_or_null(consonance_label_path)
	fog_label = get_node_or_null(fog_label_path)
	consonance_bar = get_node_or_null(consonance_bar_path)
	fog_bar = get_node_or_null(fog_bar_path)

	if status_label == null:
		status_label = get_node_or_null("../HudLayer/Root/SafeArea/MainLayout/CenterPanel/StatusLabel")
	if stats_label == null:
		stats_label = get_node_or_null("../HudLayer/Root/SafeArea/MainLayout/RightPanel/StatsLabel")
	if charges_label == null:
		charges_label = get_node_or_null("../HudLayer/Root/SafeArea/MainLayout/RightPanel/ChargesLabel")
	if room_label == null:
		room_label = get_node_or_null("../HudLayer/Root/SafeArea/MainLayout/LeftPanel/RoomLabel")
	if consonance_label == null:
		consonance_label = get_node_or_null("../HudLayer/Root/SafeArea/MainLayout/LeftPanel/ConsonanceLabel")
	if fog_label == null:
		fog_label = get_node_or_null("../HudLayer/Root/SafeArea/MainLayout/LeftPanel/FogLabel")
	if consonance_bar == null:
		consonance_bar = get_node_or_null("../HudLayer/Root/SafeArea/MainLayout/LeftPanel/ConsonanceBar")
	if fog_bar == null:
		fog_bar = get_node_or_null("../HudLayer/Root/SafeArea/MainLayout/LeftPanel/FogBar")
	_ensure_learned_ability_ui()


func _ensure_learned_ability_ui() -> void:
	var bottom_panel := get_node_or_null("../HudLayer/Root/SafeArea/MainLayout/LeftPanel") as Control
	if bottom_panel == null:
		bottom_panel = get_node_or_null("../HudLayer/BottomPanel") as Control
	if bottom_panel == null:
		return

	if learned_ability_bar == null:
		learned_ability_bar = bottom_panel.get_node_or_null("LearnedAbilityBar") as HBoxContainer
	if path_passive_label == null:
		path_passive_label = bottom_panel.get_node_or_null("PathPassiveLabel") as Label
	if learned_ability_bar == null:
		learned_ability_bar = HBoxContainer.new()
		learned_ability_bar.name = "LearnedAbilityBar"
		learned_ability_bar.position = Vector2(132.0, 900.0)
		learned_ability_bar.size = Vector2(244.0, 44.0)
		learned_ability_bar.add_theme_constant_override("separation", 6)
		bottom_panel.add_child(learned_ability_bar)

	if ability_popup_panel == null:
		ability_popup_panel = bottom_panel.get_node_or_null("AbilityDescriptionPopup") as PanelContainer
	if ability_popup_panel == null:
		ability_popup_panel = PanelContainer.new()
		ability_popup_panel.name = "AbilityDescriptionPopup"
		ability_popup_panel.visible = false
		ability_popup_panel.position = Vector2(24.0, 752.0)
		ability_popup_panel.size = Vector2(352.0, 132.0)
		bottom_panel.add_child(ability_popup_panel)

		ability_popup_label = Label.new()
		ability_popup_label.name = "DescriptionLabel"
		ability_popup_label.offset_left = 12.0
		ability_popup_label.offset_top = 10.0
		ability_popup_label.offset_right = 340.0
		ability_popup_label.offset_bottom = 122.0
		ability_popup_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ability_popup_label.add_theme_font_size_override("font_size", 18)
		ability_popup_panel.add_child(ability_popup_label)
	elif ability_popup_label == null:
		ability_popup_label = ability_popup_panel.get_node_or_null("DescriptionLabel") as Label


func clear_existing_cards() -> void:
	for pile in all_piles:
		var cards_to_remove: Array[Card] = pile.cards.duplicate()
		pile.cards.clear()
		for card in cards_to_remove:
			if is_instance_valid(card):
				card.queue_free()
		pile.update_layout()

	if removed_zone != null:
		for child in removed_zone.get_children():
			if child is Card:
				child.queue_free()


func create_deck() -> void:
	var suits := ["hearts", "diamonds", "clubs", "spades"]

	for suit in suits:
		for rank in range(1, 14):
			var card := card_scene.instantiate() as Card
			card.setup(suit, rank)
			if randf() < current_room_corruption_chance:
				card.set_corrupted(true)
			deck.append(card)


func shuffle_deck() -> void:
	for i in range(deck.size() - 1, 0, -1):
		var j := randi() % (i + 1)
		var temp := deck[i]
		deck[i] = deck[j]
		deck[j] = temp


func deal_solitaire() -> void:
	for i in range(tableau_piles.size()):
		var pile: Pile = tableau_piles[i]
		for j in range(i + 1):
			var card: Card = deck.pop_back()
			pile.add_card(card)
			card.set_face_up(j == i)

	for card in deck:
		stock_pile.add_card(card)
		card.set_face_up(false)

	deck.clear()


func handle_left_press(mouse_pos: Vector2, is_double_click: bool) -> void:
	if not dragged_cards.is_empty():
		return

	if pending_target_ability_id != "":
		_handle_targeted_ability_click(mouse_pos)
		return

	if stock_pile != null and stock_pile.contains_global_point(mouse_pos):
		draw_from_stock()
		return

	var clicked_card := find_top_card_at_point(mouse_pos)
	if clicked_card == null:
		return

	var source_pile := clicked_card.get_parent() as Pile
	if source_pile == null:
		return

	if is_double_click and try_auto_move_to_foundation(clicked_card, source_pile):
		return

	begin_drag(clicked_card, source_pile, mouse_pos)


func handle_left_release(mouse_pos: Vector2) -> void:
	if dragged_cards.is_empty():
		return

	var target_pile := find_pile_at_point(mouse_pos)
	if target_pile != null and can_drop_on_pile(dragged_cards, target_pile):
		commit_drag(target_pile)
	else:
		cancel_drag()


func begin_drag(card: Card, source_pile: Pile, mouse_pos: Vector2) -> void:
	var moving_cards := get_movable_stack(card, source_pile)
	if moving_cards.is_empty():
		return

	pending_drag_snapshot = create_snapshot()
	dragged_cards = source_pile.extract_cards_from(card)
	drag_origin_pile = source_pile
	drag_offsets.clear()

	var lead_global := dragged_cards[0].global_position
	drag_mouse_offset = lead_global - mouse_pos

	for moved_card in dragged_cards:
		drag_offsets.append(moved_card.global_position - lead_global)
		moved_card.reparent(board_root)
		moved_card.z_index = 1000 + drag_offsets.size()

	update_drag(mouse_pos)


func update_drag(mouse_pos: Vector2) -> void:
	if dragged_cards.is_empty():
		return

	var lead_position := mouse_pos + drag_mouse_offset
	for i in range(dragged_cards.size()):
		dragged_cards[i].global_position = lead_position + drag_offsets[i]

	update_drag_highlight(mouse_pos)


func commit_drag(target_pile: Pile) -> void:
	_record_pending_drag_snapshot()

	var moved_count := dragged_cards.size()
	target_pile.add_cards(dragged_cards)
	run_state.register_move(_score_for_move(target_pile))

	var message := "Ход выполнен."
	if target_pile.pile_type == Pile.PileType.FOUNDATION:
		AudioDirector.play_sfx("foundation")
		var room_result: Dictionary = room_controller.register_foundation_cards(moved_count)
		var foundation_result := _register_foundation_cards_moved(dragged_cards, room_result)
		message = "Foundation +%d очков, +%d Благодати, +%d Созвучия, %s." % [
			foundation_result["score_gained"],
			foundation_result["gold_gained"],
			room_result["consonance_gained"],
			_format_fog_delta(int(room_result["fog_gained"]))
		]
		if foundation_result["new_charge"]:
			message += " Получен новый заряд."
		if bool(foundation_result.get("cleansed_corruption", false)):
			message += " Проклятие карты очищено."
		if int(foundation_result.get("order_diamond_bonus", 0)) > 0:
			message += " Порядок Бубен: +%d Благодати." % int(foundation_result["order_diamond_bonus"])
		if bool(foundation_result.get("will_spade_refund", false)):
			message += " Воля Пик вернула заряд."
	elif target_pile.pile_type == Pile.PileType.TABLEAU:
		AudioDirector.play_sfx("card_move")
		var tableau_result: Dictionary = room_controller.register_tableau_move()
		_register_consonance_xp(tableau_result)
		if tableau_result["consonance_gained"] > 0:
			message = "Узор укреплён: +%d Созвучия." % tableau_result["consonance_gained"]

	var reveal_data := _reveal_top_card_with_synergy(drag_origin_pile)
	if bool(reveal_data.get("revealed", false)):
		AudioDirector.play_sfx("card_reveal")
		run_state.add_score(5)
		var reveal_result: Dictionary = room_controller.register_hidden_reveal()
		_register_consonance_xp(reveal_result)
		message += " Открыта новая карта, +%d Созвучия, %s." % [
			reveal_result["consonance_gained"],
			_format_fog_delta(int(reveal_result["fog_gained"]))
		]
		if int(reveal_data.get("fog_limit_bonus", 0)) > 0:
			message += " Взор Червей: лимит Тумана +%d." % int(reveal_data["fog_limit_bonus"])

	clear_all_highlights()
	clear_drag_state()
	check_for_room_completion()
	check_for_loss()
	update_ui(message)


func cancel_drag() -> void:
	drag_origin_pile.add_cards(dragged_cards)
	update_ui("Ход недоступен.")
	clear_all_highlights()
	clear_drag_state()


func clear_drag_state() -> void:
	dragged_cards.clear()
	drag_offsets.clear()
	drag_origin_pile = null
	pending_drag_snapshot.clear()


func get_movable_stack(card: Card, source_pile: Pile) -> Array[Card]:
	if not card.is_face_up:
		return _empty_card_array()

	match source_pile.pile_type:
		Pile.PileType.TABLEAU:
			var stack: Array[Card] = source_pile.cards.slice(source_pile.cards.find(card), source_pile.cards.size())
			if rules.is_valid_tableau_sequence(stack):
				return stack
			return _empty_card_array()

		Pile.PileType.WASTE, Pile.PileType.FOUNDATION, Pile.PileType.RESERVE:
			if source_pile.is_top_card(card):
				var single_card_stack: Array[Card] = []
				single_card_stack.append(card)
				return single_card_stack
			return _empty_card_array()

		_:
			return _empty_card_array()


func can_drop_on_pile(cards_to_move: Array[Card], target_pile: Pile) -> bool:
	if cards_to_move.is_empty():
		return false

	if target_pile == drag_origin_pile:
		return false

	var lead_card := cards_to_move[0]
	var target_top := target_pile.get_top_card()

	match target_pile.pile_type:
		Pile.PileType.TABLEAU:
			return rules.can_place_on_tableau(lead_card, target_top)

		Pile.PileType.FOUNDATION:
			return cards_to_move.size() == 1 and rules.can_place_on_foundation(lead_card, target_top)

		_:
			return false


func draw_from_stock() -> void:
	if stock_pile.cards.is_empty():
		if waste_pile.cards.is_empty():
			update_ui("Stock пуст.")
			return
		_push_history()
		reset_stock()
		return

	_push_history()

	var draw_count := run_state.next_draw_count_override if run_state.next_draw_count_override > 0 else DEFAULT_DRAW_COUNT
	run_state.next_draw_count_override = 0
	draw_count = min(draw_count, stock_pile.cards.size())

	var drawn_cards: Array[Card] = []
	for i in range(draw_count):
		var card: Card = stock_pile.cards.pop_back()
		drawn_cards.append(card)

	for card in drawn_cards:
		card.set_face_up(true)
		waste_pile.add_card(card)

	stock_pile.update_layout()
	AudioDirector.play_sfx("card_draw")
	run_state.register_move(-1)
	run_state.reset_combo_multiplier()
	var corrupted_count := _count_face_up_corrupted_tableau_cards()
	var fog_multiplier := _get_corrupted_fog_multiplier(corrupted_count)
	var room_result: Dictionary = room_controller.register_stock_draw(draw_count, fog_multiplier)
	check_for_loss()
	var message := "Открыто %d карты из stock. Туман +%d." % [draw_count, room_result["fog_gained"]]
	if corrupted_count > 0:
		message += " Проклятые карты усилили Туман x%.1f." % fog_multiplier
	update_ui(message)


func reset_stock() -> void:
	var cards_to_return: Array[Card] = waste_pile.cards.duplicate()
	waste_pile.cards.clear()

	for i in range(cards_to_return.size() - 1, -1, -1):
		var card: Card = cards_to_return[i]
		card.set_face_up(false)
		stock_pile.add_card(card)

	waste_pile.update_layout()
	AudioDirector.play_sfx("card_draw")
	run_state.register_move(-15)
	run_state.reset_combo_multiplier()
	var corrupted_count := _count_face_up_corrupted_tableau_cards()
	var fog_multiplier := _get_corrupted_fog_multiplier(corrupted_count)
	var room_result: Dictionary = room_controller.register_stock_recycle(fog_multiplier)
	check_for_loss()
	var message := "Waste возвращён в stock. Туман +%d." % room_result["fog_gained"]
	if corrupted_count > 0:
		message += " Проклятые карты усилили Туман x%.1f." % fog_multiplier
	update_ui(message)


func try_auto_move_to_foundation(card: Card, source_pile: Pile) -> bool:
	var movable_cards := get_movable_stack(card, source_pile)
	if movable_cards.size() != 1:
		return false

	var target_pile: Pile = rules.find_foundation_target(card, foundation_piles)
	if target_pile == null:
		return false

	var foundation_result := _execute_foundation_move(card, source_pile, target_pile)
	check_for_room_completion()
	var message := "Автоход в foundation: +%d Благодати, +%d Созвучия, %s." % [
		foundation_result["gold_gained"],
		foundation_result["room_consonance_gained"],
		_format_fog_delta(int(foundation_result["room_fog_gained"]))
	]
	if bool(foundation_result.get("cleansed_corruption", false)):
		message += " Проклятие карты очищено."
	if bool(foundation_result.get("will_spade_refund", false)):
		message += " Воля Пик вернула заряд."
	update_ui(message)
	return true


func find_top_card_at_point(point: Vector2) -> Card:
	var best_card: Card
	var best_score := -INF

	for pile in all_piles:
		for i in range(pile.cards.size()):
			var card: Card = pile.cards[i]
			if not card.visible:
				continue
			if not card.is_face_up:
				continue
			if pile.pile_type == Pile.PileType.WASTE and not pile.is_top_card(card):
				continue
			if pile.pile_type == Pile.PileType.FOUNDATION and not pile.is_top_card(card):
				continue
			if not card.contains_global_point(point):
				continue

			var score := float(card.z_index) + float(i) / 100.0
			if score > best_score:
				best_score = score
				best_card = card

	return best_card


func find_pile_at_point(point: Vector2) -> Pile:
	var best_pile: Pile
	var best_score := -INF

	for i in range(all_piles.size()):
		var pile: Pile = all_piles[i]
		if pile.contains_global_point(point):
			var score := float(i)
			if pile.pile_type == Pile.PileType.TABLEAU:
				score += 0.5
			if score > best_score:
				best_score = score
				best_pile = pile

	return best_pile


func update_drag_highlight(point: Vector2) -> void:
	clear_all_highlights()

	var target_pile := find_pile_at_point(point)
	if target_pile == null:
		return

	if can_drop_on_pile(dragged_cards, target_pile):
		target_pile.set_highlight(Pile.HighlightState.VALID)
	else:
		target_pile.set_highlight(Pile.HighlightState.INVALID)


func clear_all_highlights() -> void:
	for pile in all_piles:
		pile.clear_highlight()


func check_for_room_completion() -> void:
	if not round_active:
		return
	if room_controller.completed:
		if not room_controller.completion_announced:
			room_controller.completion_announced = true
			AudioDirector.play_sfx("room_goal")
			update_ui("Цель по Созвучию достигнута. Можно продолжать расклад.")
		return

	if run_state.has_won:
		return

	for pile in foundation_piles:
		if pile.cards.size() != 13:
			return

	run_state.has_won = true
	room_controller.register_perfect_clear()
	_finish_room_success("perfect_clear", "Идеальный расклад завершён.")


func check_for_loss() -> void:
	if not round_active or run_state.has_won:
		return
	if room_controller.failed:
		round_active = false
		round_lost.emit(_build_round_summary("fog_fail"))
		update_ui("Туман переполнил зал. Ритуал сорван.")
		return
	if _has_any_legal_move():
		return

	if room_controller.completed:
		_finish_room_success("room_complete", "Цель комнаты выполнена. Ритуал завершён.")
		return

	round_active = false
	round_lost.emit(_build_round_summary("loss"))
	update_ui("Ходов больше нет. Раунд проигран.")


func _finish_room_success(result: String, message: String) -> void:
	if not round_active:
		return

	round_active = false
	run_state.has_won = result == "perfect_clear"
	run_state.add_score(max(0, 250 - int(run_state.elapsed_seconds)))
	round_won.emit(_build_round_summary(result))
	update_ui(message)


func finish_completed_room_now() -> void:
	if not round_active:
		return
	if run_state.has_won:
		return
	if not room_controller.completed:
		return

	_finish_room_success("room_complete", "Комната завершена. Переходим к следующему залу.")


func _has_any_legal_move() -> bool:
	if stock_pile != null and not stock_pile.cards.is_empty():
		return true
	if waste_pile != null and not waste_pile.cards.is_empty():
		return true

	var sources: Array[Pile] = []
	sources.append_array(tableau_piles)
	sources.append_array(foundation_piles)
	if reserve_pile != null:
		sources.append(reserve_pile)

	for source in sources:
		if source.cards.is_empty():
			continue

		if source.pile_type == Pile.PileType.TABLEAU:
			for card in source.cards:
				if not card.is_face_up:
					continue
				var moving_cards := get_movable_stack(card, source)
				if moving_cards.is_empty():
					continue
				if _can_move_anywhere(moving_cards, source):
					return true
		else:
			var top := source.get_top_card()
			if top == null or not top.is_face_up:
				continue
			var moving_cards := _empty_card_array()
			moving_cards.append(top)
			if _can_move_anywhere(moving_cards, source):
				return true

	return false


func _can_move_anywhere(moving_cards: Array[Card], source: Pile) -> bool:
	for target in all_piles:
		if target == source:
			continue
		if can_drop_on_pile(moving_cards, target):
			return true
	return false


func _build_round_summary(result: String) -> Dictionary:
	return {
		"result": result,
		"score": run_state.score,
		"gold": run_state.gold,
		"memory_shards": run_state.memory_shards,
		"moves": run_state.moves,
		"time_text": _format_time(int(run_state.elapsed_seconds)),
		"room_id": room_controller.room_id,
		"room_type": room_controller.room_type,
		"room_title": room_controller.room_title,
		"consonance": room_controller.current_consonance,
		"target_consonance": room_controller.target_consonance,
		"fog": room_controller.current_fog,
		"fog_limit": room_controller.fog_limit
	}


func update_ui(message: String = "") -> void:
	if status_label == null or stats_label == null or charges_label == null or room_label == null:
		bind_ui_nodes()
	if ability_buttons.is_empty():
		connect_ui()

	if status_label != null:
		var next_charge := run_state.progress_to_next_charge()
		var status_text := message if message != "" else "Игра идёт."
		if pending_target_ability_id != "":
			status_text = target_mode_message
		elif room_controller.completed and message == "":
			status_text = "Цель по Созвучию достигнута. Можно дочистить расклад."
		status_label.text = "%s\nДо следующего заряда: %d" % [status_text, next_charge]

	if stats_label != null:
		stats_label.text = "Счёт: %d    Благодать: %d    Осколки: %d    Ходы: %d    Время: %s" % [
			run_state.score,
			run_state.gold,
			run_state.memory_shards,
			run_state.moves,
			_format_time(int(run_state.elapsed_seconds))
		]

	if charges_label != null:
		charges_label.text = "Заряды: %d    Foundation: %d/52    Комбо: x%.1f" % [
			run_state.ability_charges,
			_count_foundation_cards(),
			run_state.combo_multiplier
		]

	if room_label != null:
		room_label.text = "%s\n%s" % [room_controller.room_title, room_controller.room_description]

	if consonance_label != null:
		var level_cap := run_state.get_consonance_level_cap()
		if level_cap <= 0:
			consonance_label.text = "Созвучие: ур. %d / %d" % [run_state.consonance_level, run_state.max_consonance_level]
		else:
			consonance_label.text = "Созвучие: ур. %d  %d / %d" % [
				run_state.consonance_level,
				run_state.consonance_xp,
				level_cap
			]

	if fog_label != null:
		fog_label.text = "Туман: %d / %d" % [room_controller.current_fog, room_controller.fog_limit]

	if consonance_bar != null:
		var level_cap := run_state.get_consonance_level_cap()
		consonance_bar.max_value = max(1, level_cap)
		consonance_bar.value = min(run_state.consonance_xp, max(1, level_cap))

	if fog_bar != null:
		fog_bar.max_value = max(1, room_controller.fog_limit)
		fog_bar.value = min(room_controller.current_fog, room_controller.fog_limit)

	_refresh_ability_buttons()
	_refresh_path_passives()
	_refresh_learned_ability_icons()


func _refresh_ability_buttons() -> void:
	for i in range(ability_buttons.size()):
		var button := ability_buttons[i]
		var slot_id := String(RunState.SLOT_ORDER[i] if i < RunState.SLOT_ORDER.size() else "sight")
		var ability_id := run_state.get_selected_ability_for_slot(slot_id)
		if ability_id == "":
			button.text = "%s\nПуть пуст\nПолучи уровень Созвучия" % RunState.get_slot_short_label(slot_id)
			button.disabled = true
			continue

		var data := run_state.get_resolved_ability(ability_id)
		var cost := int(data.get("cost", 1))
		var base_cost := int(data.get("base_cost", cost))
		var cost_discount := int(data.get("cost_discount", 0))
		var raw_cost_discount := int(data.get("raw_cost_discount", 0))
		var cost_text := "%d зар." % cost
		if cost_discount > 0:
			cost_text = "%d→%d зар." % [base_cost, cost]
		elif raw_cost_discount > 0:
			cost_text = "%d зар. | мин." % cost

		button.text = "%s\n%s | %s | %s" % [
			RunState.get_slot_short_label(slot_id),
			data.get("title", "Ability"),
			data.get("rarity", "Common"),
			cost_text
		]
		var tooltip := String(data.get("description", ""))
		if cost_discount > 0:
			tooltip += "\nСкидка путей: -%d зар." % cost_discount
		elif raw_cost_discount > 0:
			tooltip += "\nСкидка путей активна, но цена уже на минимуме 1 заряд."
		button.tooltip_text = tooltip
		button.disabled = not round_active or round_paused or run_state.ability_charges < cost


func _refresh_path_passives() -> void:
	if path_passive_label == null:
		return

	var parts: Array[String] = []
	for passive_id in run_state.selected_seal_passive_ids:
		var data: Dictionary = RunState.SEAL_PASSIVE_DEFS.get(passive_id, {})
		if data.is_empty():
			continue
		var slot_id := String(data.get("slot", "sight"))
		parts.append("%s: %s" % [RunState.get_slot_short_label(slot_id), data.get("title", passive_id)])
	if parts.is_empty():
		path_passive_label.text = "Пассивки путей: выбери Взор, Порядок и Волю перед забегом."
		return
	path_passive_label.text = "Пассивки путей: %s" % "  |  ".join(parts)


func _register_consonance_xp(room_result: Dictionary) -> Dictionary:
	var gained := int(room_result.get("consonance_gained", 0))
	if gained <= 0:
		return {}

	var level_result := run_state.register_consonance_gain(gained)
	if int(level_result.get("levels_gained", 0)) > 0:
		consonance_leveled.emit(run_state.consonance_level)
	return level_result


func _register_foundation_cards_moved(cards: Array[Card], room_result: Dictionary) -> Dictionary:
	var combined := {
		"new_charge": false,
		"gold_gained": 0,
		"score_gained": 0,
		"cleansed_corruption": false,
		"order_diamond_bonus": 0,
		"will_spade_refund": false
	}

	for card in cards:
		run_state.register_foundation_combo_step()
		var foundation_result := run_state.register_foundation_card(card.suit)
		combined["new_charge"] = bool(combined["new_charge"]) or bool(foundation_result.get("new_charge", false))
		combined["gold_gained"] = int(combined["gold_gained"]) + int(foundation_result.get("gold_gained", 0))
		combined["score_gained"] = int(combined["score_gained"]) + int(foundation_result.get("score_gained", 0))
		combined["order_diamond_bonus"] = int(combined["order_diamond_bonus"]) + int(foundation_result.get("order_diamond_bonus", 0))
		combined["will_spade_refund"] = bool(combined["will_spade_refund"]) or bool(foundation_result.get("will_spade_refund", false))
		if card.is_corrupted:
			card.set_corrupted(false)
			combined["cleansed_corruption"] = true

	var xp_result := _register_consonance_xp(room_result)
	combined["xp_gained"] = int(xp_result.get("xp_gained", 0))
	combined["combo_multiplier"] = run_state.combo_multiplier
	return combined


func _reveal_top_card_with_synergy(pile: Pile) -> Dictionary:
	var result := {
		"revealed": false,
		"fog_limit_bonus": 0
	}
	if pile == null:
		return result

	var hidden_card := pile.get_top_card()
	if hidden_card == null or hidden_card.is_face_up:
		return result

	if not pile.reveal_top_card():
		return result

	result["revealed"] = true
	var synergy_data := run_state.get_reveal_synergy(hidden_card.suit)
	if not synergy_data.is_empty():
		var fog_limit_bonus := int(synergy_data.get("fog_limit_bonus", 0))
		if fog_limit_bonus > 0:
			room_controller.add_fog_limit(fog_limit_bonus)
			result["fog_limit_bonus"] = fog_limit_bonus
			run_state.emit_reveal_synergy(synergy_data)
	return result


func _count_face_up_corrupted_tableau_cards() -> int:
	var count := 0
	for pile in tableau_piles:
		for card in pile.cards:
			if card.is_face_up and card.is_corrupted:
				count += 1
	return count


func _get_corrupted_fog_multiplier(corrupted_count: int) -> float:
	return 1.0 + float(max(0, corrupted_count)) * CORRUPTED_FOG_GROWTH_BONUS


func _on_run_combo_multiplier_changed(multiplier: float) -> void:
	combo_multiplier_changed.emit(multiplier)


func _on_run_path_synergy_triggered(synergy_id: String, data: Dictionary) -> void:
	path_synergy_triggered.emit(synergy_id, data)


func _refresh_learned_ability_icons() -> void:
	if learned_ability_bar == null:
		return

	for child in learned_ability_bar.get_children():
		child.queue_free()

	for ability_id in run_state.learned_ability_ids:
		var data: Dictionary = run_state.get_ability(ability_id)
		if data.is_empty():
			continue

		var button := Button.new()
		button.custom_minimum_size = Vector2(34.0, 30.0)
		button.text = _get_ability_icon_text(ability_id)
		button.tooltip_text = "%s\n%s" % [data.get("title", ability_id), data.get("description", "")]
		var icon_texture := _get_ability_icon_texture(ability_id)
		if icon_texture != null:
			button.icon = icon_texture
			button.expand_icon = true
			button.text = ""
		button.pressed.connect(_show_learned_ability_popup.bind(ability_id))
		learned_ability_bar.add_child(button)


func _show_learned_ability_popup(ability_id: String) -> void:
	if ability_popup_panel == null or ability_popup_label == null:
		return

	var data: Dictionary = run_state.get_resolved_ability(ability_id)
	if data.is_empty():
		return
	var slot_id := String(data.get("slot", "sight"))
	ability_popup_label.text = "%s | %s | %s\n%s" % [
		data.get("title", ability_id),
		RunState.get_slot_label(slot_id),
		_format_ability_cost(data),
		data.get("description", "")
	]
	ability_popup_panel.visible = true


func _get_ability_icon_texture(ability_id: String) -> Texture2D:
	var path := "res://assets/art/icons/ability_%s.png" % ability_id
	return VisualCatalogScript.get_texture(path)


func _get_ability_icon_text(ability_id: String) -> String:
	var slot_id := run_state.get_slot_for_ability(ability_id)
	match slot_id:
		"sight":
			return "◐"
		"order":
			return "▥"
		"will":
			return "✦"
		_:
			return "•"


func _format_ability_cost(data: Dictionary) -> String:
	var cost := int(data.get("cost", 1))
	var base_cost := int(data.get("base_cost", cost))
	var cost_discount := int(data.get("cost_discount", 0))
	var raw_cost_discount := int(data.get("raw_cost_discount", 0))
	if cost_discount > 0:
		return "%d→%d зар." % [base_cost, cost]
	if raw_cost_discount > 0:
		return "%d зар. мин." % cost
	return "%d зар." % cost


func _on_ability_button_pressed(index: int) -> void:
	if index < 0 or index >= RunState.SLOT_ORDER.size():
		return

	var slot_id := String(RunState.SLOT_ORDER[index])
	var ability_id := run_state.get_selected_ability_for_slot(slot_id)
	if ability_id == "":
		return

	use_ability(ability_id)


func use_ability(ability_id: String, free_cast: bool = false) -> void:
	var data: Dictionary = run_state.get_resolved_ability(ability_id)
	if data.is_empty():
		return

	var cost := int(data.get("cost", 1))
	var paid := false
	if not free_cast:
		if not run_state.spend_charges(cost):
			update_ui("Недостаточно зарядов.")
			return
		paid = true

	AudioDirector.play_sfx("ability")
	var success := false
	match ability_id:
		"peek_hidden":
			success = _use_peek_hidden()
		"rewind":
			success = _use_rewind()
		"golden_rush":
			success = _use_golden_rush()
		"double_bottom":
			success = _use_double_bottom()
		"shuffle_hidden":
			success = _use_shuffle_hidden()
		"magnetic_storm":
			success = _use_magnetic_storm()
		"shadow_pocket":
			success = _enter_target_mode(ability_id, "Выбери открытую карту, чтобы убрать её в резерв.")
		"royal_decree":
			success = _enter_target_mode(ability_id, "Выбери открытую карту на столе, чтобы превратить её в короля.")
		"mimicry":
			success = _enter_target_mode(ability_id, "Выбери открытую карту, чтобы сменить её цвет.")
		"sacrifice":
			success = _enter_target_mode(ability_id, "Выбери карту для жертвы. После неё должен найтись автоход в foundation.")
		"echo_luck":
			success = _use_echo_luck()
		"sight_through_time":
			success = _use_sight_through_time()

	if success:
		if ability_id != "echo_luck":
			run_state.set_last_used_ability(ability_id)
	else:
		if paid:
			run_state.ability_charges += cost

	update_ui()


func _use_peek_hidden() -> bool:
	var hidden_cards := _collect_hidden_cards(true)
	if hidden_cards.is_empty():
		update_ui("Нет закрытых карт для подсмотра.")
		return false

	var target: Card = hidden_cards[randi() % hidden_cards.size()]
	target.show_preview()
	var timer := get_tree().create_timer(3.0)
	timer.timeout.connect(func() -> void:
		if is_instance_valid(target):
			target.clear_preview()
	)
	update_ui("Подсмотр одной скрытой карты.")
	return true


func _use_rewind() -> bool:
	if history_stack.size() <= 1:
		update_ui("Откатывать пока нечего.")
		return false

	history_stack.pop_back()
	var snapshot: Dictionary = history_stack.back()
	apply_snapshot(snapshot)
	update_ui("Последний ход отменён.")
	return true


func _use_golden_rush() -> bool:
	run_state.golden_rush_remaining = 5
	update_ui("Следующие 5 карт в foundation дадут тройное золото.")
	return true


func _use_double_bottom() -> bool:
	run_state.next_draw_count_override = 1
	update_ui("Следующий добор откроет 1 карту.")
	return true


func _use_shuffle_hidden() -> bool:
	var hidden_cards := _collect_hidden_cards(false)
	if hidden_cards.size() < 2:
		update_ui("Недостаточно закрытых карт для перемешивания.")
		return false

	_push_history()
	_shuffle_cards(hidden_cards)
	_rebuild_hidden_cards(hidden_cards)
	update_ui("Закрытые карты на столе и в stock перемешаны.")
	return true


func _use_magnetic_storm() -> bool:
	var moved_any := false
	_push_history()

	while true:
		var moved_in_loop := false

		for pile in all_piles:
			if pile.pile_type == Pile.PileType.STOCK:
				continue

			var top := pile.get_top_card()
			if top == null or not top.is_face_up:
				continue

			var target := rules.find_foundation_target(top, foundation_piles)
			if target == null:
				continue

			_execute_foundation_move(top, pile, target, false)
			moved_any = true
			moved_in_loop = true
			break

		if not moved_in_loop:
			break

	if not moved_any:
		history_stack.pop_back()
		update_ui("Подходящих автоходов в foundation нет.")
		return false

	check_for_room_completion()
	update_ui("Магнитная буря отправила карты в foundation.")
	return true


func _use_echo_luck() -> bool:
	if run_state.last_used_ability_id == "" or run_state.last_used_ability_id == "echo_luck":
		update_ui("Эху нечего повторять.")
		return false

	use_ability(run_state.last_used_ability_id, true)
	return true


func _use_sight_through_time() -> bool:
	var hidden_cards := _collect_hidden_cards(true)
	if hidden_cards.is_empty():
		update_ui("Нет скрытых карт для раскрытия.")
		return false

	for card in hidden_cards:
		card.show_preview()

	var timer := get_tree().create_timer(15.0)
	timer.timeout.connect(func() -> void:
		for card in hidden_cards:
			if is_instance_valid(card):
				card.clear_preview()
	)
	update_ui("Все скрытые карты подсвечены на 15 секунд.")
	return true


func _enter_target_mode(ability_id: String, message: String) -> bool:
	pending_target_ability_id = ability_id
	target_mode_message = message
	update_ui(message)
	return true


func _handle_targeted_ability_click(mouse_pos: Vector2) -> void:
	var clicked_card := find_top_card_at_point(mouse_pos)
	if clicked_card == null:
		update_ui(target_mode_message)
		return

	var source_pile := clicked_card.get_parent() as Pile
	if source_pile == null:
		update_ui(target_mode_message)
		return

	var success := false
	match pending_target_ability_id:
		"shadow_pocket":
			success = _apply_shadow_pocket(clicked_card, source_pile)
		"royal_decree":
			success = _apply_royal_decree(clicked_card, source_pile)
		"mimicry":
			success = _apply_mimicry(clicked_card, source_pile)
		"sacrifice":
			success = _apply_sacrifice(clicked_card, source_pile)

	if success:
		pending_target_ability_id = ""
		target_mode_message = ""
		check_for_room_completion()
		check_for_loss()


func _apply_shadow_pocket(card: Card, source_pile: Pile) -> bool:
	if reserve_pile == null or not reserve_pile.cards.is_empty():
		update_ui("Резервная ячейка занята.")
		return false
	if source_pile.pile_type != Pile.PileType.TABLEAU and source_pile.pile_type != Pile.PileType.WASTE:
		update_ui("В резерв можно убрать карту только со стола или из waste.")
		return false
	if not source_pile.is_top_card(card):
		update_ui("Можно убрать только верхнюю карту.")
		return false

	_push_history()
	var moved_cards := source_pile.extract_cards_from(card)
	reserve_pile.add_cards(moved_cards)
	_reveal_top_card_with_synergy(source_pile)
	update_ui("Карта убрана в резерв.")
	return true


func _apply_royal_decree(card: Card, source_pile: Pile) -> bool:
	if source_pile.pile_type != Pile.PileType.TABLEAU:
		update_ui("Королевский указ работает только на карты tableau.")
		return false
	if not card.is_face_up:
		update_ui("Нужна открытая карта.")
		return false

	_push_history()
	card.set_rank(13)
	update_ui("Карта превращена в короля.")
	return true


func _apply_mimicry(card: Card, _source_pile: Pile) -> bool:
	if not card.is_face_up:
		update_ui("Нужна открытая карта.")
		return false

	_push_history()
	var new_color := "red" if card.is_black() else "black"
	card.set_color_override(new_color)
	update_ui("Цвет карты изменён.")
	return true


func _apply_sacrifice(card: Card, source_pile: Pile) -> bool:
	if source_pile.pile_type == Pile.PileType.FOUNDATION or source_pile.pile_type == Pile.PileType.STOCK:
		update_ui("Эту карту нельзя принести в жертву.")
		return false
	if not card.is_face_up:
		update_ui("Жертвовать можно только открытую карту.")
		return false

	var candidate := _find_any_foundation_move(card)
	if candidate.is_empty():
		update_ui("Нет карты, которую можно сразу отправить в foundation.")
		return false

	_push_history()
	var moved_cards := source_pile.extract_cards_from(card)
	for removed_card in moved_cards:
		removed_card.set_corrupted(false)
		if removed_zone != null:
			removed_card.reparent(removed_zone)
			removed_card.visible = false

	_reveal_top_card_with_synergy(source_pile)
	_execute_foundation_move(candidate["card"], candidate["source"], candidate["target"], false)
	update_ui("Карта принесена в жертву, другая карта отправлена в foundation.")
	return true


func _collect_hidden_cards(include_stock: bool) -> Array[Card]:
	var hidden_cards: Array[Card] = []

	for pile in tableau_piles:
		for card in pile.cards:
			if not card.is_face_up:
				hidden_cards.append(card)

	if include_stock and stock_pile != null:
		for card in stock_pile.cards:
			if not card.is_face_up:
				hidden_cards.append(card)

	return hidden_cards


func _find_any_foundation_move(excluded_card: Card = null) -> Dictionary:
	var sources: Array[Pile] = []
	sources.append_array(tableau_piles)
	if waste_pile != null:
		sources.append(waste_pile)
	if reserve_pile != null:
		sources.append(reserve_pile)

	for source in sources:
		var top := source.get_top_card()
		if top == null or not top.is_face_up or top == excluded_card:
			continue

		var target := rules.find_foundation_target(top, foundation_piles)
		if target != null:
			return {
				"card": top,
				"source": source,
				"target": target
			}

	return {}


func _execute_foundation_move(card: Card, source: Pile, target: Pile, save_history: bool = true) -> Dictionary:
	if save_history:
		_push_history()

	var moved_cards := source.extract_cards_from(card)
	target.add_cards(moved_cards)
	AudioDirector.play_sfx("foundation")
	run_state.register_move(10)
	var room_result: Dictionary = room_controller.register_foundation_cards(1)
	var foundation_result := _register_foundation_cards_moved(moved_cards, room_result)
	var reveal_data := _reveal_top_card_with_synergy(source)
	if bool(reveal_data.get("revealed", false)):
		AudioDirector.play_sfx("card_reveal")
		run_state.add_score(5)
		var reveal_result: Dictionary = room_controller.register_hidden_reveal()
		_register_consonance_xp(reveal_result)
		foundation_result["reveal_fog_limit_bonus"] = int(reveal_data.get("fog_limit_bonus", 0))
	foundation_result["room_consonance_gained"] = room_result["consonance_gained"]
	foundation_result["room_fog_gained"] = room_result["fog_gained"]
	return foundation_result


func _shuffle_cards(cards_to_shuffle: Array[Card]) -> void:
	for i in range(cards_to_shuffle.size() - 1, 0, -1):
		var j := randi() % (i + 1)
		var temp := cards_to_shuffle[i]
		cards_to_shuffle[i] = cards_to_shuffle[j]
		cards_to_shuffle[j] = temp


func _rebuild_hidden_cards(shuffled_hidden_cards: Array[Card]) -> void:
	var hidden_index := 0

	for pile in tableau_piles:
		var rebuilt: Array[Card] = []
		var face_up_cards: Array[Card] = []
		var hidden_count := 0

		for card in pile.cards:
			if card.is_face_up:
				face_up_cards.append(card)
			else:
				hidden_count += 1

		for i in range(hidden_count):
			var hidden_card := shuffled_hidden_cards[hidden_index]
			hidden_card.set_face_up(false)
			rebuilt.append(hidden_card)
			hidden_index += 1

		rebuilt.append_array(face_up_cards)
		pile.cards.clear()
		pile.add_cards(rebuilt)

	var rebuilt_stock: Array[Card] = []
	while hidden_index < shuffled_hidden_cards.size():
		var stock_card := shuffled_hidden_cards[hidden_index]
		stock_card.set_face_up(false)
		rebuilt_stock.append(stock_card)
		hidden_index += 1

	if not rebuilt_stock.is_empty():
		stock_pile.cards.clear()
		stock_pile.add_cards(rebuilt_stock)


func _count_foundation_cards() -> int:
	var total := 0
	for pile in foundation_piles:
		total += pile.cards.size()
	return total


func _score_for_move(target_pile: Pile) -> int:
	match target_pile.pile_type:
		Pile.PileType.TABLEAU:
			return 5
		Pile.PileType.FOUNDATION:
			return 10
		_:
			return 0


func _format_time(total_seconds: int) -> String:
	var minutes := total_seconds / 60
	var seconds := total_seconds % 60
	return "%02d:%02d" % [minutes, seconds]


func _format_fog_delta(delta: int) -> String:
	if delta > 0:
		return "Туман +%d" % delta
	if delta < 0:
		return "Туман %d" % delta
	return "Туман без изменений"


func _empty_card_array() -> Array[Card]:
	var empty: Array[Card] = []
	return empty


func _push_history() -> void:
	if not round_active and history_stack.size() > 0:
		return

	history_stack.append(create_snapshot())
	if history_stack.size() > MAX_HISTORY:
		history_stack.pop_front()


func _record_pending_drag_snapshot() -> void:
	if pending_drag_snapshot.is_empty():
		return

	history_stack.append(pending_drag_snapshot.duplicate(true))
	if history_stack.size() > MAX_HISTORY:
		history_stack.pop_front()
	pending_drag_snapshot.clear()


func create_snapshot() -> Dictionary:
	var piles_data := {}
	for pile in all_piles:
		var pile_cards := []
		for card in pile.cards:
			pile_cards.append({
				"id": _card_id(card),
				"face_up": card.is_face_up,
				"rank": card.rank,
				"color_override": card.color_override,
				"is_corrupted": card.is_corrupted
			})
		piles_data[pile.name] = pile_cards

	var removed_cards := []
	if removed_zone != null:
		for child in removed_zone.get_children():
			if child is Card:
				var removed_card := child as Card
				removed_cards.append({
					"id": _card_id(removed_card),
					"face_up": removed_card.is_face_up,
					"rank": removed_card.rank,
					"color_override": removed_card.color_override,
					"is_corrupted": removed_card.is_corrupted
				})

	return {
		"piles": piles_data,
		"removed": removed_cards,
		"run_state": run_state.serialize(),
		"room_state": room_controller.serialize()
	}


func apply_snapshot(snapshot: Dictionary) -> void:
	clear_all_highlights()
	clear_drag_state()

	var card_lookup := {}
	for pile in all_piles:
		for card in pile.cards:
			card_lookup[_card_id(card)] = card
		pile.cards.clear()
	if removed_zone != null:
		for child in removed_zone.get_children():
			if child is Card:
				var removed_card := child as Card
				card_lookup[_card_id(removed_card)] = removed_card

	var piles_data: Dictionary = snapshot.get("piles", {})
	for pile in all_piles:
		var rebuilt_cards: Array[Card] = []
		var pile_cards: Array = piles_data.get(pile.name, [])
		for card_data in pile_cards:
			var card: Card = card_lookup.get(card_data.get("id", ""), null)
			if card == null:
				continue
			card.clear_preview()
			card.set_rank(int(card_data.get("rank", card.rank)))
			card.set_color_override(String(card_data.get("color_override", "")))
			card.set_corrupted(bool(card_data.get("is_corrupted", card.is_corrupted)))
			card.set_face_up(bool(card_data.get("face_up", false)))
			rebuilt_cards.append(card)
		pile.add_cards(rebuilt_cards)

	if removed_zone != null:
		var removed_data: Array = snapshot.get("removed", [])
		for removed_card_data in removed_data:
			var removed_card: Card = card_lookup.get(removed_card_data.get("id", ""), null)
			if removed_card == null:
				continue
			removed_card.reparent(removed_zone)
			removed_card.set_rank(int(removed_card_data.get("rank", removed_card.rank)))
			removed_card.set_color_override(String(removed_card_data.get("color_override", "")))
			removed_card.set_corrupted(bool(removed_card_data.get("is_corrupted", removed_card.is_corrupted)))
			removed_card.set_face_up(bool(removed_card_data.get("face_up", false)))
			removed_card.visible = false

	run_state.deserialize(snapshot.get("run_state", {}))
	room_controller.deserialize(snapshot.get("room_state", {}))
	round_active = not run_state.has_won and room_controller.can_continue()
	round_paused = false
	last_reported_second = int(floor(run_state.elapsed_seconds))


func _card_id(card: Card) -> String:
	return str(card.card_uid)
