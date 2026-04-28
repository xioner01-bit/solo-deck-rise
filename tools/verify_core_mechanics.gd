extends SceneTree

const RunStateScript = preload("res://RunState.gd")
const CardScript = preload("res://Card.gd")


func _init() -> void:
	var failures: Array[String] = []
	_verify_combo_xp(failures)
	_verify_path_synergies(failures)
	_verify_charge_preservation(failures)
	_verify_corrupted_card_state(failures)

	if failures.is_empty():
		print("Core mechanics verification passed.")
		quit(0)
		return

	for failure in failures:
		push_error(failure)
	quit(1)


func _verify_combo_xp(failures: Array[String]) -> void:
	var run_state = RunStateScript.new()
	run_state.reset_for_new_round([], {}, [])
	run_state.register_foundation_combo_step()
	var result: Dictionary = run_state.register_consonance_gain(10)
	if not is_equal_approx(run_state.combo_multiplier, 1.1):
		failures.append("Combo multiplier should be 1.1 after one foundation step.")
	if int(result.get("xp_gained", 0)) != 11:
		failures.append("10 consonance XP at x1.1 combo should grant 11 run XP.")
	run_state.reset_combo_multiplier()
	if not is_equal_approx(run_state.combo_multiplier, 1.0):
		failures.append("Combo multiplier should reset to 1.0.")


func _verify_path_synergies(failures: Array[String]) -> void:
	var run_state = RunStateScript.new()
	run_state.reset_for_new_round([], {}, ["sight_memory", "order_foundation", "will_depth"])

	var reveal_synergy: Dictionary = run_state.get_reveal_synergy("hearts")
	if int(reveal_synergy.get("fog_limit_bonus", 0)) != 2:
		failures.append("Sight + Hearts reveal synergy should grant +2 fog limit.")

	var gold_before: int = run_state.gold
	var foundation_result: Dictionary = run_state.register_foundation_card("diamonds")
	if int(foundation_result.get("order_diamond_bonus", 0)) <= 0:
		failures.append("Order + Diamonds foundation synergy should grant grace bonus.")
	if run_state.gold <= gold_before:
		failures.append("Diamond foundation move should increase grace.")


func _verify_charge_preservation(failures: Array[String]) -> void:
	var run_state = RunStateScript.new()
	run_state.reset_for_new_round([], {}, [])
	run_state.ability_charges = 5
	run_state.register_foundation_card("clubs")
	if run_state.ability_charges != 5:
		failures.append("Foundation progress must not overwrite existing charges.")


func _verify_corrupted_card_state(failures: Array[String]) -> void:
	var card := CardScript.new()
	card.setup("spades", 1)
	card.set_corrupted(true)
	if not card.is_corrupted:
		failures.append("Card should store corrupted state.")
	card.set_corrupted(false)
	if card.is_corrupted:
		failures.append("Card corruption should be clearable.")
	card.free()
