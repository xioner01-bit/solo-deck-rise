extends Node2D

const MENU_BUTTON_SIZE := Vector2(500.0, 120.0)
const RUN_COMPLETE_MEMORY_BONUS := 8
const RunControllerScript = preload("res://RunController.gd")
const RewardControllerScript = preload("res://RewardController.gd")
const MetaProgressScript = preload("res://MetaProgress.gd")
const VisualCatalogScript = preload("res://VisualCatalog.gd")

@onready var piles: Node2D = $Piles
@onready var hud_layer: CanvasLayer = $HudLayer
@onready var ui_manager = $HudLayer
@onready var menu_layer: CanvasLayer = $MenuLayer
@onready var shelter_layer: CanvasLayer = $ShelterLayer
@onready var draft_layer: CanvasLayer = $DraftLayer
@onready var reward_layer: CanvasLayer = $RewardLayer
@onready var end_layer: CanvasLayer = $EndLayer
@onready var pause_layer: CanvasLayer = $PauseLayer
@onready var map_layer = $MapLayer
@onready var deck_manager: DeckManager = $DeckManager
@onready var gameplay_background: Sprite2D = $GameplayBackground
@onready var board_backdrop: ColorRect = $BoardBackdrop
@onready var resource_backdrop: ColorRect = $ResourceBackdrop

@onready var hud_menu_button: Button = $HudLayer/Root/SafeArea/MainLayout/RightPanel/MenuButton
@onready var hud_finish_room_button: Button = $HudLayer/Root/SafeArea/MainLayout/RightPanel/FinishRoomButton

@onready var draft_title_label: Label = $DraftLayer/DraftPanel/DraftTitleLabel
@onready var draft_buttons: Array[Button] = [
	$DraftLayer/DraftPanel/DraftButton1,
	$DraftLayer/DraftPanel/DraftButton2,
	$DraftLayer/DraftPanel/DraftButton3
]

@onready var reward_title_label: Label = $RewardLayer/RewardPanel/RewardTitleLabel
@onready var reward_subtitle_label: Label = $RewardLayer/RewardPanel/RewardSubtitleLabel
@onready var reward_buttons: Array[Button] = [
	$RewardLayer/RewardPanel/RewardButton1,
	$RewardLayer/RewardPanel/RewardButton2,
	$RewardLayer/RewardPanel/RewardButton3
]

@onready var end_title_label: Label = $EndLayer/EndPanel/EndTitleLabel
@onready var end_summary_label: Label = $EndLayer/EndPanel/EndSummaryLabel
@onready var end_retry_button: Button = $EndLayer/EndPanel/RetryButton
@onready var end_menu_button: Button = $EndLayer/EndPanel/MenuButton

@onready var shelter_memory_label: Label = $ShelterLayer/HeaderPanel/MemoryLabel
@onready var shelter_progress_label: Label = $ShelterLayer/HeaderPanel/ProgressLabel
@onready var shelter_info_label: Label = $ShelterLayer/InfoPanel/ShelterInfoLabel
@onready var shelter_upgrade_buttons: Array[Button] = [
	$ShelterLayer/AltarPanel/UpgradeButton1,
	$ShelterLayer/AltarPanel/UpgradeButton2,
	$ShelterLayer/AltarPanel/UpgradeButton3,
	$ShelterLayer/AltarPanel/UpgradeButton4,
	$ShelterLayer/AltarPanel/UpgradeButton5,
	$ShelterLayer/AltarPanel/UpgradeButton6
]

@onready var pause_summary_label: Label = $PauseLayer/PausePanel/PauseSummaryLabel
@onready var pause_warning_label: Label = $PauseLayer/PausePanel/PauseWarningLabel

var current_draft_choices: Array = []
var current_draft_mode := ""
var current_seal_draft_index := 0
var selected_seal_passive_ids: Array[String] = []
var current_reward_choices: Array[String] = []
var current_run_abilities: Array[String] = []
var current_room_definition: Dictionary = {}
var current_run_modifiers: Dictionary = {}
var last_shelter_notice := ""
var run_controller = RunControllerScript.new()
var reward_controller = RewardControllerScript.new()
var meta_progress = MetaProgressScript.new()
var main_font_asset: Font
var title_font_asset: Font


func _ready() -> void:
	meta_progress.load_or_create()
	deck_manager.round_won.connect(_on_round_finished)
	deck_manager.round_lost.connect(_on_round_finished)
	deck_manager.consonance_leveled.connect(_on_consonance_leveled)
	map_layer.room_selected.connect(_on_map_room_selected)
	get_viewport().size_changed.connect(_update_layout)
	_connect_scene_buttons()
	_load_font_assets()
	_apply_loaded_fonts_to_tree(self)
	_update_layout()
	_update_shelter_ui()
	_show_main_menu()


func _connect_scene_buttons() -> void:
	_connect_button(menu_layer.get_node_or_null("MenuPanel/StartButton") as Button, _on_start_button_pressed)
	_connect_button(menu_layer.get_node_or_null("MenuPanel/ExitButton") as Button, _on_exit_button_pressed)
	_connect_button(hud_menu_button, _on_hud_menu_button_pressed)
	_connect_button(hud_finish_room_button, _on_finish_room_button_pressed)
	_connect_button(shelter_layer.get_node_or_null("HeaderPanel/TitleMenuButton") as Button, _on_title_menu_button_pressed)
	_connect_button(shelter_layer.get_node_or_null("TowerPanel/TowerButton") as Button, _on_tower_button_pressed)
	_connect_button(shelter_layer.get_node_or_null("CabinetPanel/InventoryButton") as Button, _on_inventory_button_pressed)
	_connect_button(end_retry_button, _on_retry_button_pressed)
	_connect_button(end_menu_button, _on_menu_button_pressed)
	_connect_button(pause_layer.get_node_or_null("PausePanel/ResumeButton") as Button, _on_resume_button_pressed)
	_connect_button(pause_layer.get_node_or_null("PausePanel/ShelterButton") as Button, _on_pause_shelter_button_pressed)
	_connect_button(pause_layer.get_node_or_null("PausePanel/QuitButton") as Button, _on_pause_quit_button_pressed)

	for i in range(shelter_upgrade_buttons.size()):
		_connect_button(shelter_upgrade_buttons[i], _on_upgrade_button_pressed.bind(i))

	for i in range(draft_buttons.size()):
		_connect_button(draft_buttons[i], _on_draft_button_pressed.bind(i))

	for i in range(reward_buttons.size()):
		_connect_button(reward_buttons[i], _on_reward_button_pressed.bind(i))


func _connect_button(button: Button, callback: Callable) -> void:
	if button == null:
		return
	if not button.pressed.is_connected(callback):
		button.pressed.connect(callback)


func _process(_delta: float) -> void:
	_update_finish_room_button()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return

	if pause_layer.visible:
		_resume_from_pause()
		get_viewport().set_input_as_handled()
		return

	if draft_layer.visible or reward_layer.visible or end_layer.visible or shelter_layer.visible or menu_layer.visible or map_layer.visible:
		return

	if deck_manager.round_active:
		_show_pause_menu()
		get_viewport().set_input_as_handled()


func _show_main_menu() -> void:
	AudioDirector.play_music("menu")
	_apply_layer_background(menu_layer, "menu")
	_apply_main_menu_assets()
	deck_manager.set_round_paused(false)
	gameplay_background.visible = false
	board_backdrop.visible = false
	resource_backdrop.visible = false
	piles.visible = false
	hud_layer.visible = false
	menu_layer.visible = true
	shelter_layer.visible = false
	draft_layer.visible = false
	reward_layer.visible = false
	end_layer.visible = false
	pause_layer.visible = false
	map_layer.visible = false
	_update_finish_room_button()


func _show_shelter(info_text: String = "") -> void:
	AudioDirector.play_music("shelter")
	_apply_layer_background(shelter_layer, "shelter")
	deck_manager.set_round_paused(false)
	gameplay_background.visible = false
	board_backdrop.visible = false
	resource_backdrop.visible = false
	piles.visible = false
	hud_layer.visible = false
	menu_layer.visible = false
	shelter_layer.visible = true
	draft_layer.visible = false
	reward_layer.visible = false
	end_layer.visible = false
	pause_layer.visible = false
	map_layer.visible = false
	_update_finish_room_button()

	if info_text != "":
		last_shelter_notice = info_text

	_update_shelter_ui(last_shelter_notice)


func _show_draft() -> void:
	AudioDirector.play_sfx("button")
	current_draft_mode = "seal_passive"
	current_seal_draft_index = 0
	selected_seal_passive_ids.clear()
	_prepare_draft_layer(false)
	_show_next_seal_passive_draft()


func _prepare_draft_layer(keep_gameplay_visible: bool = false) -> void:
	_apply_layer_background(draft_layer, "shelter")
	if not keep_gameplay_visible:
		gameplay_background.visible = false
		board_backdrop.visible = false
		resource_backdrop.visible = false
		piles.visible = false
		hud_layer.visible = false
	menu_layer.visible = false
	shelter_layer.visible = false
	end_layer.visible = false
	reward_layer.visible = false
	pause_layer.visible = false
	draft_layer.visible = true
	map_layer.visible = false
	_update_finish_room_button()


func _show_next_seal_passive_draft() -> void:
	var slot_id := String(RunState.SLOT_ORDER[current_seal_draft_index])
	current_draft_choices = RunState.build_seal_passive_choices(slot_id)
	draft_title_label.text = "Выбери пассивку: %s (%d/3)" % [
		RunState.get_slot_label(slot_id),
		current_seal_draft_index + 1
	]
	for i in range(draft_buttons.size()):
		var button: Button = draft_buttons[i]
		if i >= current_draft_choices.size():
			button.visible = false
			continue

		button.visible = true
		var passive: Dictionary = current_draft_choices[i]
		button.text = "%s %s\n%s\n%s" % [
			passive.get("icon", "✦"),
			passive.get("title", "Пассивка"),
			RunState.get_slot_label(slot_id),
			passive.get("description", "")
		]


func _show_level_ability_draft(level: int) -> void:
	current_draft_mode = "level_ability"
	_prepare_draft_layer(true)
	current_draft_choices = _build_level_ability_choices()
	draft_title_label.text = "Созвучие: уровень %d. Выбери способность" % level

	for i in range(draft_buttons.size()):
		var button: Button = draft_buttons[i]
		if i >= current_draft_choices.size():
			button.visible = false
			continue

		button.visible = true
		var ability: Dictionary = current_draft_choices[i]
		var slot_id := String(ability.get("slot", "sight"))
		button.text = "%s\n%s | %s | %s\n%s" % [
			RunState.get_slot_label(slot_id),
			ability.get("title", "Способность"),
			ability.get("rarity", "Common"),
			_format_ability_cost_text(ability),
			ability.get("description", "")
		]


func _build_level_ability_choices() -> Array:
	var choices: Array = []
	for ability_id_variant in RunState.ABILITY_DEFS.keys():
		var ability_id := String(ability_id_variant)
		if deck_manager.run_state.learned_ability_ids.has(ability_id):
			continue
		var data: Dictionary = deck_manager.run_state.get_resolved_ability(ability_id)
		data["ability_id"] = ability_id
		choices.append(data)
	if choices.is_empty():
		for ability_id_variant in RunState.ABILITY_DEFS.keys():
			var ability_id := String(ability_id_variant)
			var data: Dictionary = deck_manager.run_state.get_resolved_ability(ability_id)
			data["ability_id"] = ability_id
			choices.append(data)
	choices.shuffle()
	return choices.slice(0, min(3, choices.size()))


func _start_game() -> void:
	current_run_modifiers = meta_progress.get_run_modifiers()
	run_controller = RunControllerScript.new()
	run_controller.start_run(current_run_modifiers)
	meta_progress.register_run_started()

	current_run_abilities.clear()

	last_shelter_notice = ""
	current_room_definition.clear()
	deck_manager.initialize_run(current_run_abilities, current_run_modifiers, selected_seal_passive_ids)
	_show_map_screen("Башня открыла несколько путей. Выбери первый зал.")


func _show_map_screen(info_text: String = "") -> void:
	AudioDirector.play_music("map")
	_apply_layer_background(map_layer, "map")
	deck_manager.set_round_paused(false)
	gameplay_background.visible = false
	board_backdrop.visible = false
	resource_backdrop.visible = false
	piles.visible = false
	hud_layer.visible = false
	menu_layer.visible = false
	shelter_layer.visible = false
	draft_layer.visible = false
	reward_layer.visible = false
	end_layer.visible = false
	pause_layer.visible = false
	map_layer.visible = true
	map_layer.set_map_state(run_controller.get_map_state(), deck_manager.run_state, info_text)
	_apply_loaded_fonts_to_tree(map_layer)
	_update_finish_room_button()


func _show_reward_screen(summary: Dictionary) -> void:
	AudioDirector.play_music("reward")
	AudioDirector.play_sfx("reward")
	_apply_layer_background(reward_layer, "reward")
	reward_layer.visible = true
	hud_layer.visible = true
	draft_layer.visible = false
	menu_layer.visible = false
	shelter_layer.visible = false
	end_layer.visible = false
	pause_layer.visible = false
	map_layer.visible = false
	_update_finish_room_button()

	current_reward_choices = run_controller.generate_reward_choices(current_room_definition, deck_manager.run_state)
	reward_title_label.text = run_controller.get_reward_screen_title(current_room_definition)
	reward_subtitle_label.text = "%s\n%s\nСозвучие %d / %d, Туман %d / %d\nОсколки за зал: +%d | Всего в походе: %d" % [
		summary.get("room_title", "Комната"),
		current_room_definition.get("biome_name", ""),
		summary.get("consonance", 0),
		summary.get("target_consonance", 0),
		summary.get("fog", 0),
		summary.get("fog_limit", 0),
		summary.get("memory_room_reward", 0),
		deck_manager.run_state.memory_shards
	]

	for i in range(reward_buttons.size()):
		var button: Button = reward_buttons[i]
		if i >= current_reward_choices.size():
			button.visible = false
			continue

		button.visible = true
		var reward_id := current_reward_choices[i]
		var reward_data: Dictionary = run_controller.get_reward(reward_id)
		button.text = reward_controller.format_reward_text(reward_id, reward_data)


func _show_end_screen(summary: Dictionary) -> void:
	AudioDirector.play_music("end")
	_apply_layer_background(end_layer, "end")
	end_layer.visible = true
	hud_layer.visible = true
	draft_layer.visible = false
	reward_layer.visible = false
	menu_layer.visible = false
	shelter_layer.visible = false
	pause_layer.visible = false
	map_layer.visible = false
	_update_finish_room_button()

	var result: String = String(summary.get("result", "loss"))
	match result:
		"room_complete":
			end_title_label.text = "Ритуал завершён"
		"perfect_clear":
			end_title_label.text = "Идеальный расклад"
		"run_complete":
			end_title_label.text = "Путь завершён"
		"fog_fail":
			end_title_label.text = "Туман поглотил зал"
		_:
			end_title_label.text = "Ритуал сорван"

	end_retry_button.text = "Новый подъём"
	end_menu_button.text = "В убежище"

	var extra_lines: Array[String] = []
	var room_memory_reward := int(summary.get("memory_room_reward", 0))
	var consolation := int(summary.get("memory_consolation", 0))
	var run_bonus := int(summary.get("memory_run_bonus", 0))
	var memory_banked := int(summary.get("memory_banked", 0))

	if room_memory_reward > 0:
		extra_lines.append("Осколки за зал: +%d" % room_memory_reward)
	if consolation > 0:
		extra_lines.append("Утешительная Память: +%d" % consolation)
	if run_bonus > 0:
		extra_lines.append("Бонус за путь: +%d" % run_bonus)
	if memory_banked > 0:
		extra_lines.append("В убежище возвращено Памяти: +%d" % memory_banked)
	if not deck_manager.run_state.active_boon_ids.is_empty():
		extra_lines.append("Благословения в пути: %d" % deck_manager.run_state.active_boon_ids.size())
	if not deck_manager.run_state.relic_ids.is_empty():
		extra_lines.append("Реликвии пути: %d" % deck_manager.run_state.relic_ids.size())

	var summary_text := "%s\n%s\nСозвучие: %d / %d\nТуман: %d / %d\nСчёт: %d\nБлагодать: %d\nХоды: %d\nВремя: %s" % [
		summary.get("room_title", "Комната"),
		current_room_definition.get("biome_name", ""),
		summary.get("consonance", 0),
		summary.get("target_consonance", 0),
		summary.get("fog", 0),
		summary.get("fog_limit", 0),
		summary.get("score", 0),
		summary.get("gold", 0),
		summary.get("moves", 0),
		summary.get("time_text", "00:00")
	]
	if not extra_lines.is_empty():
		for line in extra_lines:
			summary_text += "\n" + line

	end_summary_label.text = summary_text


func _show_pause_menu() -> void:
	if not deck_manager.round_active:
		return

	AudioDirector.play_sfx("button")
	deck_manager.set_round_paused(true)
	pause_layer.visible = true
	_update_pause_ui()


func _resume_from_pause() -> void:
	pause_layer.visible = false
	deck_manager.set_round_paused(false)
	_update_finish_room_button()


func _update_pause_ui() -> void:
	var penalty_data := _calculate_abandon_penalty()
	var difficulty := String(current_room_definition.get("difficulty", "easy"))
	pause_summary_label.text = "%s\nСложность: %s\nОсколки пути: %d\nСозвучие: %d / %d\nТуман: %d / %d" % [
		current_room_definition.get("title", "Комната"),
		difficulty,
		deck_manager.run_state.memory_shards,
		deck_manager.room_controller.current_consonance,
		deck_manager.room_controller.target_consonance,
		deck_manager.room_controller.current_fog,
		deck_manager.room_controller.fog_limit
	]

	if penalty_data.get("percent", 0) <= 0:
		pause_warning_label.text = "Досрочный выход из этой комнаты безопасен. Штрафов по Памяти не будет."
	else:
		pause_warning_label.text = "%s\nЕсли уйти сейчас, пропадёт %d%% текущих осколков пути: %d." % [
			penalty_data.get("warning", "Досрочный выход ослабит добычу."),
			penalty_data.get("percent", 0),
			penalty_data.get("lost_shards", 0)
		]


func _update_shelter_ui(info_text: String = "") -> void:
	shelter_memory_label.text = "Память: %d" % meta_progress.memory
	shelter_progress_label.text = "Забеги: %d\nЗалы очищены: %d" % [meta_progress.total_runs, meta_progress.total_room_clears]

	var upgrade_ids: Array[String] = ["starting_charge", "fog_ward", "gold_cache", "memory_loom", "seal_study", "legend_path"]
	for i in range(shelter_upgrade_buttons.size()):
		var button: Button = shelter_upgrade_buttons[i]
		if i >= upgrade_ids.size():
			button.visible = false
			continue

		var upgrade_id: String = upgrade_ids[i]
		var data: Dictionary = MetaProgressScript.UPGRADE_DEFS.get(upgrade_id, {})
		var level := int(meta_progress.upgrades.get(upgrade_id, 0))
		var cost := meta_progress.get_upgrade_cost(upgrade_id)
		button.visible = true
		button.text = "%s\nУровень %d | Цена %d Памяти\n%s" % [
			data.get("title", "Улучшение"),
			level,
			cost,
			data.get("description", "")
		]
		button.disabled = not meta_progress.can_purchase(upgrade_id)

	if info_text == "":
		shelter_info_label.text = "Убежище теперь держит каркас мета-прогрессии: Память, Ритм, Мастерство и Пути уже заведены как постоянные ветви. Реликвии пока не копятся между забегами, но run-система уже умеет их выдавать."
	else:
		shelter_info_label.text = info_text


func _apply_room_clear_memory(summary: Dictionary) -> Dictionary:
	var enriched_summary := summary.duplicate(true)
	var reward := int(current_room_definition.get("memory_reward", 0)) + int(current_run_modifiers.get("room_memory_bonus", 0))
	if String(summary.get("result", "")) == "perfect_clear":
		reward += int(current_room_definition.get("perfect_memory_bonus", 0))

	if reward > 0:
		deck_manager.run_state.add_memory_shards(reward)
		meta_progress.register_room_clear()

	enriched_summary["memory_room_reward"] = reward
	enriched_summary["memory_shards_total"] = deck_manager.run_state.memory_shards
	return enriched_summary


func _calculate_consolation_memory(summary: Dictionary) -> int:
	var target: float = max(1.0, float(summary.get("target_consonance", 1)))
	var ratio: float = clamp(float(summary.get("consonance", 0)) / target, 0.0, 1.0)
	if ratio < 0.2:
		return 0

	var base_reward := int(current_room_definition.get("memory_reward", 0))
	return max(1, int(round(base_reward * ratio * 0.5)))


func _calculate_abandon_penalty() -> Dictionary:
	var percent := int(current_room_definition.get("abandon_penalty_percent", 0))
	var current_shards: int = deck_manager.run_state.memory_shards
	var lost_shards := 0
	if percent > 0 and current_shards > 0:
		lost_shards = max(1, int(ceil(float(current_shards) * float(percent) / 100.0)))

	return {
		"percent": percent,
		"lost_shards": min(lost_shards, current_shards),
		"warning": String(current_room_definition.get("abandon_warning", ""))
	}


func _bank_run_memory(shard_loss: int = 0) -> int:
	var available_shards: int = deck_manager.run_state.memory_shards
	var banked: int = max(0, available_shards - max(0, shard_loss))
	if banked > 0:
		meta_progress.add_memory(banked)
	else:
		meta_progress.save()
	deck_manager.run_state.memory_shards = 0
	return banked


func _exit_game() -> void:
	get_tree().quit()


func _on_start_button_pressed() -> void:
	AudioDirector.play_sfx("button")
	_show_shelter()


func _on_exit_button_pressed() -> void:
	AudioDirector.play_sfx("button")
	_exit_game()


func _on_title_menu_button_pressed() -> void:
	AudioDirector.play_sfx("button")
	_show_main_menu()


func _on_tower_button_pressed() -> void:
	AudioDirector.play_sfx("button")
	_show_draft()


func _on_inventory_button_pressed() -> void:
	AudioDirector.play_sfx("button")
	_update_shelter_ui("Шкаф реликвий остаётся вне меты, но run-каркас уже поддерживает выдачу реликвий в легендарных палатах. Следующий шаг здесь — постоянный каталог трофеев и визуальный инвентарь.")


func _on_upgrade_button_pressed(index: int) -> void:
	AudioDirector.play_sfx("button")
	var upgrade_ids: Array[String] = ["starting_charge", "fog_ward", "gold_cache", "memory_loom", "seal_study", "legend_path"]
	if index < 0 or index >= upgrade_ids.size():
		return

	var upgrade_id: String = upgrade_ids[index]
	if not meta_progress.purchase_upgrade(upgrade_id):
		_update_shelter_ui("Памяти пока не хватает. Сначала вернись из башни с новыми осколками.")
		return

	var data: Dictionary = MetaProgressScript.UPGRADE_DEFS.get(upgrade_id, {})
	_update_shelter_ui("Алтарь принял Память. Улучшение \"%s\" усилено." % data.get("title", "Улучшение"))


func _on_draft_button_pressed(index: int) -> void:
	if index >= current_draft_choices.size():
		return

	AudioDirector.play_sfx("button")
	match current_draft_mode:
		"seal_passive":
			var passive: Dictionary = current_draft_choices[index]
			selected_seal_passive_ids.append(String(passive.get("passive_id", "")))
			current_seal_draft_index += 1
			if current_seal_draft_index < RunState.SLOT_ORDER.size():
				_show_next_seal_passive_draft()
				return
			_start_game()
		"level_ability":
			var ability: Dictionary = current_draft_choices[index]
			var ability_id := String(ability.get("ability_id", ""))
			if ability_id != "":
				deck_manager.run_state.learn_ability(ability_id)
				deck_manager.update_ui("Созвучие открыло новую способность: %s." % ability.get("title", ability_id))
			draft_layer.visible = false
			deck_manager.set_round_paused(false)
			_update_finish_room_button()


func _on_reward_button_pressed(index: int) -> void:
	if index >= current_reward_choices.size():
		return

	AudioDirector.play_sfx("button")
	run_controller.apply_reward(current_reward_choices[index], deck_manager.run_state)
	reward_layer.visible = false
	current_reward_choices.clear()
	_show_map_screen("Дар принят. Выбери следующий зал на карте башни.")


func _format_ability_cost_text(data: Dictionary) -> String:
	var cost := int(data.get("cost", 1))
	var base_cost := int(data.get("base_cost", cost))
	var cost_discount := int(data.get("cost_discount", 0))
	var raw_cost_discount := int(data.get("raw_cost_discount", 0))
	if cost_discount > 0:
		return "%d→%d зар." % [base_cost, cost]
	if raw_cost_discount > 0:
		return "%d зар. мин." % cost
	return "%d зар." % cost


func _on_consonance_leveled(level: int) -> void:
	if not deck_manager.round_active:
		return
	deck_manager.set_round_paused(true)
	_show_level_ability_draft(level)


func _on_retry_button_pressed() -> void:
	AudioDirector.play_sfx("button")
	_show_draft()


func _on_menu_button_pressed() -> void:
	AudioDirector.play_sfx("button")
	_show_shelter(last_shelter_notice)


func _on_hud_menu_button_pressed() -> void:
	_show_pause_menu()


func _on_finish_room_button_pressed() -> void:
	AudioDirector.play_sfx("button")
	deck_manager.finish_completed_room_now()
	_update_finish_room_button()


func _on_resume_button_pressed() -> void:
	AudioDirector.play_sfx("button")
	_resume_from_pause()


func _on_pause_shelter_button_pressed() -> void:
	AudioDirector.play_sfx("button")
	var penalty_data := _calculate_abandon_penalty()
	var banked := _bank_run_memory(int(penalty_data.get("lost_shards", 0)))
	var notice: String
	if int(penalty_data.get("percent", 0)) <= 0:
		notice = "Поход прерван без штрафа. В убежище возвращено Памяти: %d." % banked
	else:
		notice = "Поход прерван досрочно. Потеряно осколков: %d. В убежище возвращено Памяти: %d." % [
			penalty_data.get("lost_shards", 0),
			banked
		]

	current_room_definition.clear()
	_show_shelter(notice)


func _on_pause_quit_button_pressed() -> void:
	AudioDirector.play_sfx("button")
	_exit_game()


func _on_map_room_selected(node_id: String) -> void:
	var room_definition: Dictionary = run_controller.take_selected_room_definition(deck_manager.run_state, node_id)
	if room_definition.is_empty():
		return

	current_room_definition = room_definition
	_apply_gameplay_background(_get_room_background_key(current_room_definition))
	board_backdrop.visible = true
	resource_backdrop.visible = true
	piles.visible = true
	hud_layer.visible = true
	menu_layer.visible = false
	shelter_layer.visible = false
	draft_layer.visible = false
	reward_layer.visible = false
	end_layer.visible = false
	pause_layer.visible = false
	map_layer.visible = false
	if ui_manager != null:
		ui_manager.refresh_layout()
	AudioDirector.play_sfx("map_select")
	AudioDirector.play_room_music(String(current_room_definition.get("biome_id", "")))
	deck_manager.start_next_room(current_room_definition)
	_update_finish_room_button()


func _on_round_finished(summary: Dictionary) -> void:
	var result: String = String(summary.get("result", "loss"))
	if result == "room_complete" or result == "perfect_clear":
		AudioDirector.play_sfx("room_complete")
		var success_summary := _apply_room_clear_memory(summary)
		run_controller.complete_current_room()
		if not run_controller.is_run_complete():
			_show_reward_screen(success_summary)
			return

		var final_summary := success_summary.duplicate(true)
		final_summary["result"] = "run_complete"
		deck_manager.run_state.add_memory_shards(RUN_COMPLETE_MEMORY_BONUS)
		final_summary["memory_run_bonus"] = RUN_COMPLETE_MEMORY_BONUS
		final_summary["memory_banked"] = _bank_run_memory()
		last_shelter_notice = "Подъём завершён. В убежище возвращено Памяти: %d." % int(final_summary.get("memory_banked", 0))
		_show_end_screen(final_summary)
		return

	var failure_summary := summary.duplicate(true)
	AudioDirector.play_sfx("room_fail")
	var consolation := _calculate_consolation_memory(summary)
	if consolation > 0:
		deck_manager.run_state.add_memory_shards(consolation)
	failure_summary["memory_consolation"] = consolation
	failure_summary["memory_banked"] = _bank_run_memory()
	last_shelter_notice = "Поход окончен. В убежище удалось вернуть Памяти: %d." % int(failure_summary.get("memory_banked", 0))
	_show_end_screen(failure_summary)


func _update_finish_room_button() -> void:
	if hud_finish_room_button == null:
		return

	var can_finish_now: bool = (
		hud_layer.visible
		and not pause_layer.visible
		and not reward_layer.visible
		and not end_layer.visible
		and not draft_layer.visible
		and not shelter_layer.visible
		and not menu_layer.visible
		and not map_layer.visible
		and deck_manager.round_active
		and deck_manager.room_controller.completed
		and not deck_manager.run_state.has_won
	)
	hud_finish_room_button.visible = can_finish_now


func _apply_layer_background(layer: CanvasLayer, background_key: String) -> void:
	var texture: Texture2D = VisualCatalogScript.get_background(background_key)
	var texture_rect := layer.get_node_or_null("AssetBackground") as TextureRect
	if texture_rect == null:
		texture_rect = TextureRect.new()
		texture_rect.name = "AssetBackground"
		texture_rect.anchor_right = 1.0
		texture_rect.anchor_bottom = 1.0
		texture_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		layer.add_child(texture_rect)
		layer.move_child(texture_rect, min(1, layer.get_child_count() - 1))

	var color_background := _find_first_color_rect(layer)
	if texture == null:
		texture_rect.visible = false
		if color_background != null:
			color_background.visible = true
		return

	texture_rect.texture = texture
	texture_rect.visible = true
	if color_background != null:
		color_background.visible = false


func _apply_main_menu_assets() -> void:
	var menu_panel := menu_layer.get_node_or_null("MenuPanel") as Control
	if menu_panel == null:
		return

	var panel_texture: Texture2D = VisualCatalogScript.get_ui_texture("menu_panel")
	var panel_texture_rect := menu_panel.get_node_or_null("AssetPanelBackground") as TextureRect
	if panel_texture_rect == null:
		panel_texture_rect = TextureRect.new()
		panel_texture_rect.name = "AssetPanelBackground"
		panel_texture_rect.anchor_right = 1.0
		panel_texture_rect.anchor_bottom = 1.0
		panel_texture_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel_texture_rect.stretch_mode = TextureRect.STRETCH_SCALE
		menu_panel.add_child(panel_texture_rect)
		menu_panel.move_child(panel_texture_rect, 0)

	panel_texture_rect.texture = panel_texture
	panel_texture_rect.visible = panel_texture != null
	if panel_texture != null:
		menu_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	else:
		menu_panel.remove_theme_stylebox_override("panel")

	var title_label := menu_panel.get_node_or_null("TitleLabel") as Label
	var subtitle_label := menu_panel.get_node_or_null("SubtitleLabel") as Label
	_apply_menu_logo_asset(menu_panel, title_label)
	if title_label != null:
		title_label.visible = VisualCatalogScript.get_ui_texture("menu_logo") == null
	if subtitle_label != null:
		subtitle_label.visible = true

	_apply_menu_button_asset(menu_panel.get_node_or_null("StartButton") as Button)
	_apply_menu_button_asset(menu_panel.get_node_or_null("ExitButton") as Button)


func _apply_menu_logo_asset(menu_panel: Control, title_label: Label) -> void:
	var logo_texture: Texture2D = VisualCatalogScript.get_ui_texture("menu_logo")
	var logo_rect := menu_panel.get_node_or_null("AssetMenuLogo") as TextureRect
	if logo_rect == null:
		logo_rect = TextureRect.new()
		logo_rect.name = "AssetMenuLogo"
		logo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		menu_panel.add_child(logo_rect)

	if title_label != null:
		logo_rect.position = title_label.position
		logo_rect.size = title_label.size

	logo_rect.texture = logo_texture
	logo_rect.visible = logo_texture != null


func _apply_menu_button_asset(button: Button) -> void:
	if button == null:
		return

	var normal_texture: Texture2D = VisualCatalogScript.get_ui_texture("menu_button_normal")
	if normal_texture == null:
		return

	var hover_texture: Texture2D = VisualCatalogScript.get_ui_texture("menu_button_hover")
	var pressed_texture: Texture2D = VisualCatalogScript.get_ui_texture("menu_button_pressed")
	var disabled_texture: Texture2D = VisualCatalogScript.get_ui_texture("menu_button_disabled")
	button.custom_minimum_size = MENU_BUTTON_SIZE
	button.size = MENU_BUTTON_SIZE
	button.add_theme_stylebox_override("normal", _make_texture_stylebox(normal_texture, true))
	button.add_theme_stylebox_override("hover", _make_texture_stylebox(hover_texture if hover_texture != null else normal_texture, true))
	button.add_theme_stylebox_override("pressed", _make_texture_stylebox(pressed_texture if pressed_texture != null else normal_texture, true))
	button.add_theme_stylebox_override("disabled", _make_texture_stylebox(disabled_texture if disabled_texture != null else normal_texture, true))
	button.add_theme_color_override("font_color", Color(0.96, 0.92, 0.82, 1.0))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.86, 1.0))
	button.add_theme_color_override("font_pressed_color", Color(0.88, 0.82, 0.70, 1.0))


func _make_texture_stylebox(texture: Texture2D, crop_visible_region: bool = false) -> StyleBoxTexture:
	var stylebox := StyleBoxTexture.new()
	stylebox.texture = texture
	if crop_visible_region:
		var visible_region := _get_visible_texture_region(texture)
		if visible_region.size.x > 0.0 and visible_region.size.y > 0.0:
			stylebox.region_rect = visible_region
	return stylebox


func _get_visible_texture_region(texture: Texture2D) -> Rect2:
	var image := texture.get_image()
	if image == null:
		return Rect2()

	var width := image.get_width()
	var height := image.get_height()
	var min_x := width
	var min_y := height
	var max_x := -1
	var max_y := -1

	for y in range(height):
		for x in range(width):
			if image.get_pixel(x, y).a <= 0.02:
				continue
			min_x = min(min_x, x)
			min_y = min(min_y, y)
			max_x = max(max_x, x)
			max_y = max(max_y, y)

	if max_x < min_x or max_y < min_y:
		return Rect2()

	return Rect2(
		Vector2(float(min_x), float(min_y)),
		Vector2(float(max_x - min_x + 1), float(max_y - min_y + 1))
	)


func _load_font_assets() -> void:
	main_font_asset = VisualCatalogScript.get_font("main")
	title_font_asset = VisualCatalogScript.get_font("title")


func _apply_loaded_fonts_to_tree(root: Node) -> void:
	if main_font_asset == null and title_font_asset == null:
		return

	if root is Control:
		_apply_loaded_font_to_control(root as Control)

	for child in root.get_children():
		_apply_loaded_fonts_to_tree(child)


func _apply_loaded_font_to_control(control: Control) -> void:
	var selected_font := main_font_asset
	if _uses_title_font(control) and title_font_asset != null:
		selected_font = title_font_asset

	if selected_font != null:
		control.add_theme_font_override("font", selected_font)


func _uses_title_font(control: Control) -> bool:
	var node_name := String(control.name).to_lower()
	if node_name.contains("subtitle") or node_name.contains("description"):
		return false
	return node_name.contains("title") or node_name.contains("roomlabel")


func _apply_gameplay_background(background_key: String) -> void:
	var texture: Texture2D = VisualCatalogScript.get_background(background_key)
	if texture == null:
		gameplay_background.visible = false
		return

	gameplay_background.texture = texture
	gameplay_background.centered = true
	gameplay_background.visible = true
	_resize_gameplay_background()


func _resize_gameplay_background() -> void:
	if gameplay_background == null or gameplay_background.texture == null:
		return

	var viewport_size := get_viewport_rect().size
	var texture_size := gameplay_background.texture.get_size()
	if texture_size.x <= 0.0 or texture_size.y <= 0.0:
		return

	gameplay_background.position = viewport_size * 0.5
	var scale_factor: float = max(viewport_size.x / texture_size.x, viewport_size.y / texture_size.y)
	gameplay_background.scale = Vector2.ONE * scale_factor


func _find_first_color_rect(root: Node) -> ColorRect:
	for child in root.get_children():
		if child is ColorRect:
			return child as ColorRect
	return null


func _get_room_background_key(room_definition: Dictionary) -> String:
	match String(room_definition.get("biome_id", "")):
		"archive":
			return "archive"
		"throne":
			return "throne"
		_:
			return "garden"


func _update_layout() -> void:
	_resize_gameplay_background()
	if ui_manager != null:
		ui_manager.refresh_layout()
