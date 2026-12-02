extends SceneTree

const RunStateScript = preload("res://RunState.gd")

const IMPLEMENTATION_FUNCTIONS := {
	"peek_hidden": "_use_peek_hidden",
	"rewind": "_use_rewind",
	"golden_rush": "_use_golden_rush",
	"double_bottom": "_use_double_bottom",
	"shuffle_hidden": "_use_shuffle_hidden",
	"magnetic_storm": "_use_magnetic_storm",
	"shadow_pocket": "_apply_shadow_pocket",
	"royal_decree": "_apply_royal_decree",
	"mimicry": "_apply_mimicry",
	"sacrifice": "_apply_sacrifice",
	"echo_luck": "_use_echo_luck",
	"sight_through_time": "_use_sight_through_time"
}

const KNOWN_EFFECT_KEYS := [
	"ability_cost_discount",
	"consonance_xp_percent",
	"draw_fog_bonus",
	"fog_limit_bonus",
	"foundation_charge_bonus",
	"foundation_consonance_bonus",
	"foundation_gold_bonus",
	"memory_reward_bonus",
	"max_consonance_level_bonus",
	"recycle_fog_bonus",
	"reveal_consonance_bonus",
	"reward_grace_bonus",
	"start_room_single_draw",
	"tableau_consonance_bonus",
	"target_consonance_bonus"
]


func _init() -> void:
	var failures: Array[String] = []
	var deck_manager_source := _read_text("res://DeckManager.gd")

	_verify_slots(failures)
	_verify_abilities(deck_manager_source, failures)
	_verify_seal_passives(failures)
	_verify_starting_loadouts(failures)
	_verify_cost_resolution(failures)
	_verify_effect_catalog(RunStateScript.BOON_DEFS, "boon", failures)
	_verify_effect_catalog(RunStateScript.RELIC_DEFS, "relic", failures)

	if failures.is_empty():
		print("Ability verification passed: %d abilities, %d path passives, %d boons, %d relics." % [
			RunStateScript.ABILITY_DEFS.size(),
			RunStateScript.SEAL_PASSIVE_DEFS.size(),
			RunStateScript.BOON_DEFS.size(),
			RunStateScript.RELIC_DEFS.size()
		])
		quit(0)
		return

	for failure in failures:
		push_error(failure)
	quit(1)


func _verify_slots(failures: Array[String]) -> void:
	for slot_id_variant in RunStateScript.SLOT_ORDER:
		var slot_id := String(slot_id_variant)
		if not RunStateScript.SLOT_DEFS.has(slot_id):
			failures.append("Slot '%s' is listed in SLOT_ORDER but missing from SLOT_DEFS." % slot_id)


func _verify_abilities(deck_manager_source: String, failures: Array[String]) -> void:
	for ability_id_variant in RunStateScript.ABILITY_DEFS.keys():
		var ability_id := String(ability_id_variant)
		var data: Dictionary = RunStateScript.ABILITY_DEFS[ability_id]
		var slot_id := String(data.get("slot", ""))
		if String(data.get("title", "")) == "":
			failures.append("Ability '%s' has no title." % ability_id)
		if not RunStateScript.SLOT_ORDER.has(slot_id):
			failures.append("Ability '%s' uses unknown slot '%s'." % [ability_id, slot_id])
		if int(data.get("cost", 0)) < 1:
			failures.append("Ability '%s' has invalid cost '%s'." % [ability_id, data.get("cost", null)])
		if String(data.get("description", "")) == "":
			failures.append("Ability '%s' has no description." % ability_id)
		if not IMPLEMENTATION_FUNCTIONS.has(ability_id):
			failures.append("Ability '%s' is missing from IMPLEMENTATION_FUNCTIONS." % ability_id)
			continue
		if not deck_manager_source.contains(String(IMPLEMENTATION_FUNCTIONS[ability_id])):
			failures.append("Ability '%s' has no implementation function '%s' in DeckManager.gd." % [
				ability_id,
				IMPLEMENTATION_FUNCTIONS[ability_id]
			])

	for ability_id_variant in IMPLEMENTATION_FUNCTIONS.keys():
		var ability_id := String(ability_id_variant)
		if not RunStateScript.ABILITY_DEFS.has(ability_id):
			failures.append("IMPLEMENTATION_FUNCTIONS references unknown ability '%s'." % ability_id)


func _verify_seal_passives(failures: Array[String]) -> void:
	var counts_by_slot: Dictionary = {}
	for passive_id_variant in RunStateScript.SEAL_PASSIVE_DEFS.keys():
		var passive_id := String(passive_id_variant)
		var data: Dictionary = RunStateScript.SEAL_PASSIVE_DEFS[passive_id]
		var slot_id := String(data.get("slot", ""))
		if not RunStateScript.SLOT_ORDER.has(slot_id):
			failures.append("Path passive '%s' uses unknown slot '%s'." % [passive_id, slot_id])
		if String(data.get("title", "")) == "":
			failures.append("Path passive '%s' has no title." % passive_id)
		if String(data.get("description", "")) == "":
			failures.append("Path passive '%s' has no description." % passive_id)
		counts_by_slot[slot_id] = int(counts_by_slot.get(slot_id, 0)) + 1
		var effect_data: Dictionary = data.get("effect", {})
		for key_variant in effect_data.keys():
			var key := String(key_variant)
			if not KNOWN_EFFECT_KEYS.has(key):
				failures.append("Path passive '%s' uses unknown effect key '%s'." % [passive_id, key])

	for slot_id_variant in RunStateScript.SLOT_ORDER:
		var slot_id := String(slot_id_variant)
		if int(counts_by_slot.get(slot_id, 0)) < 2:
			failures.append("Slot '%s' should have at least 2 starting path passive choices." % slot_id)


func _verify_starting_loadouts(failures: Array[String]) -> void:
	for loadout_variant in RunStateScript.STARTING_LOADOUTS:
		var loadout: Dictionary = loadout_variant
		var seen_slots: Array[String] = []
		for ability_id_variant in Array(loadout.get("abilities", [])):
			var ability_id := String(ability_id_variant)
			if not RunStateScript.ABILITY_DEFS.has(ability_id):
				failures.append("Loadout '%s' references unknown ability '%s'." % [loadout.get("title", ""), ability_id])
				continue
			var slot_id := String(RunStateScript.ABILITY_DEFS[ability_id].get("slot", ""))
			if seen_slots.has(slot_id):
				failures.append("Loadout '%s' has duplicate slot '%s'." % [loadout.get("title", ""), slot_id])
			seen_slots.append(slot_id)
		for slot_id_variant in RunStateScript.SLOT_ORDER:
			var slot_id := String(slot_id_variant)
			if not seen_slots.has(slot_id):
				failures.append("Loadout '%s' is missing slot '%s'." % [loadout.get("title", ""), slot_id])


func _verify_cost_resolution(failures: Array[String]) -> void:
	var run_state = RunStateScript.new()
	run_state.reset_for_new_round([], {"ability_cost_discount": 1})
	for ability_id_variant in RunStateScript.ABILITY_DEFS.keys():
		var ability_id := String(ability_id_variant)
		var base_cost := int(RunStateScript.ABILITY_DEFS[ability_id].get("cost", 1))
		var data: Dictionary = run_state.get_resolved_ability(ability_id)
		var expected_cost: int = max(1, base_cost - 1)
		if int(data.get("cost", 0)) != expected_cost:
			failures.append("Ability '%s' expected discounted cost %d, got %d." % [
				ability_id,
				expected_cost,
				int(data.get("cost", 0))
			])
		if int(data.get("base_cost", 0)) != base_cost:
			failures.append("Ability '%s' did not report base_cost %d." % [ability_id, base_cost])
// ADD 100 HUEV V JOPU

func _verify_effect_catalog(catalog: Dictionary, catalog_name: String, failures: Array[String]) -> void:
	for item_id_variant in catalog.keys():
		var item_id := String(item_id_variant)
		var data: Dictionary = catalog[item_id]
		if String(data.get("title", "")) == "":
			failures.append("%s '%s' has no title." % [catalog_name, item_id])
		var effect_data: Dictionary = data.get("effect", {})
		for key_variant in effect_data.keys():
			var key := String(key_variant)
			if not KNOWN_EFFECT_KEYS.has(key):
				failures.append("%s '%s' uses unknown effect key '%s'." % [catalog_name, item_id, key])


func _read_text(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	return file.get_as_text()
