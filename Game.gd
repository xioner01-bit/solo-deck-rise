extends Node2D

const DESIGN_WIDTH := 1080.0
const BOARD_TOP_MARGIN := 24.0
const PILE_TOP_HALF_HEIGHT := 80.0
const RUN_COMPLETE_MEMORY_BONUS := 8
const RunControllerScript = preload("res://RunController.gd")
const RewardControllerScript = preload("res://RewardController.gd")
const MetaProgressScript = preload("res://MetaProgress.gd")
const VisualCatalogScript = preload("res://VisualCatalog.gd")

@onready var piles: Node2D = $Piles
@onready var hud_layer: CanvasLayer = $HudLayer
@onready var menu_layer: CanvasLayer = $MenuLayer
@onready var shelter_layer: CanvasLayer = $ShelterLayer
@onready var draft_layer: CanvasLayer = $DraftLayer
@onready var reward_layer: CanvasLayer = $RewardLayer
@onready var end_layer: CanvasLayer = $EndLayer
@onready var pause_layer: CanvasLayer = $PauseLayer
@onready var map_layer = $MapLayer
@onready var deck_manager: DeckManager = $DeckManager
@onready var gameplay_background: Sprite2D = $GameplayBackground

@onready var hud_menu_button: Button = $HudLayer/TopPanel/MenuButton
@onready var hud_finish_room_button: Button = $HudLayer/TopPanel/FinishRoomButton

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
var current_reward_choices: Array[String] = []
var current_run_abilities: Array[String] = []
var current_room_definition: Dictionary = {}
var current_run_modifiers: Dictionary = {}
var last_shelter_notice := ""
var run_controller = RunControllerScript.new()
var reward_controller = RewardControllerScript.new()
var meta_progress = MetaProgressScript.new()


func _ready() -> void:
	meta_progress.load_or_create()
	deck_manager.round_won.connect(_on_round_finished)
	deck_manager.round_lost.connect(_on_round_finished)
	map_layer.room_selected.connect(_on_map_room_selected)
	hud_finish_room_button.pressed.connect(_on_finish_room_button_pressed)
	get_viewport().size_changed.connect(_update_layout)
	_update_layout()
	_update_shelter_ui()
	_show_main_menu()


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
	deck_manager.set_round_paused(false)
	gameplay_background.visible = false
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
	_apply_layer_background(draft_layer, "shelter")
	gameplay_background.visible = false
	menu_layer.visible = false
	shelter_layer.visible = false
	end_layer.visible = false
	reward_layer.visible = false
	pause_layer.visible = false
	draft_layer.visible = true
	map_layer.visible = false
	_update_finish_room_button()
	current_draft_choices = RunState.build_starting_loadouts()
	draft_title_label.text = "Выбери три Печати Хранителя"

	for i in range(draft_buttons.size()):
		var button: Button = draft_buttons[i]
		if i >= current_draft_choices.size():
			button.visible = false
			continue

		button.visible = true
		var loadout: Dictionary = current_draft_choices[i]
		var lines: Array[String] = [
			String(loadout.get("title", "Путь")),
			String(loadout.get("subtitle", ""))
		]
		for ability_id_variant in Array(loadout.get("abilities", [])):
			var ability_id := String(ability_id_variant)
			var data: Dictionary = RunState.ABILITY_DEFS.get(ability_id, {})
			var slot_id := String(data.get("slot", "sight"))
			lines.append("%s: %s" % [RunState.get_slot_short_label(slot_id), data.get("title", ability_id)])
		button.text = "\n".join(lines)


func _start_game(selected_choice_index: int) -> void:
	current_run_modifiers = meta_progress.get_run_modifiers()
	run_controller = RunControllerScript.new()
	run_controller.start_run(current_run_modifiers)
	meta_progress.register_run_started()

	var selected_choice: Dictionary = current_draft_choices[selected_choice_index]
	current_run_abilities.clear()
	for ability_id_variant in Array(selected_choice.get("abilities", [])):
		current_run_abilities.append(String(ability_id_variant))

	last_shelter_notice = ""
	current_room_definition.clear()
	deck_manager.initialize_run(current_run_abilities, current_run_modifiers)
	_show_map_screen("Башня открыла несколько путей. Выбери первый зал.")


func _show_map_screen(info_text: String = "") -> void:
	AudioDirector.play_music("map")
	_apply_layer_background(map_layer, "map")
	deck_manager.set_round_paused(false)
	gameplay_background.visible = false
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
		shelter_info_label.text = "Убежище теперь держит каркас мета-прогрессии: Память, Ритм, Мастерство и Печати уже заведены как постоянные ветви. Реликвии пока не копятся между забегами, но run-система уже умеет их выдавать."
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
	var current_shards := deck_manager.run_state.memory_shards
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
	_start_game(index)


func _on_reward_button_pressed(index: int) -> void:
	if index >= current_reward_choices.size():
		return

	AudioDirector.play_sfx("button")
	run_controller.apply_reward(current_reward_choices[index], deck_manager.run_state)
	reward_layer.visible = false
	current_reward_choices.clear()
	_show_map_screen("Дар принят. Выбери следующий зал на карте башни.")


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
	piles.visible = true
	hud_layer.visible = true
	menu_layer.visible = false
	shelter_layer.visible = false
	draft_layer.visible = false
	reward_layer.visible = false
	end_layer.visible = false
	pause_layer.visible = false
	map_layer.visible = false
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
	var viewport_size := get_viewport_rect().size
	_resize_gameplay_background()
	piles.position.x = max(0.0, (viewport_size.x - DESIGN_WIDTH) / 2.0)
	var top_panel := hud_layer.get_node_or_null("TopPanel") as Control
	if top_panel != null:
		var topmost_pile_y := INF
		for pile in piles.get_children():
			if pile is Node2D:
				topmost_pile_y = min(topmost_pile_y, (pile as Node2D).position.y)

		var current_board_top := topmost_pile_y - PILE_TOP_HALF_HEIGHT
		var desired_board_top := top_panel.offset_bottom + BOARD_TOP_MARGIN
		piles.position.y = max(0.0, desired_board_top - current_board_top)
	else:
		piles.position.y = 32.0
