extends SceneTree


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failures: Array[String] = []
	var packed := load("res://Game.tscn") as PackedScene
	if packed == null:
		push_error("Game.tscn could not be loaded.")
		quit(1)
		return

	var scene := packed.instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	var hud := scene.get_node_or_null("HudLayer")
	if hud == null:
		failures.append("HudLayer is missing.")
	else:
		hud.visible = true
		if hud.has_method("refresh_layout"):
			hud.refresh_layout()
		await process_frame
		_verify_hud_layout(hud, failures)
		_verify_pile_layout(scene, hud, failures)
		_verify_board_backdrop(scene, hud, failures)

	await _verify_overlay_scene("res://MainMenu.tscn", "MenuPanel", failures)
	await _verify_overlay_scene("res://ShelterOverlay.tscn", "HeaderPanel", failures)
	await _verify_overlay_scene("res://ShelterOverlay.tscn", "InfoPanel", failures)
	await _verify_overlay_scene("res://DraftOverlay.tscn", "DraftPanel", failures)
	await _verify_overlay_scene("res://RewardOverlay.tscn", "RewardPanel", failures)
	await _verify_overlay_scene("res://PauseOverlay.tscn", "PausePanel", failures)
	await _verify_overlay_scene("res://EndOverlay.tscn", "EndPanel", failures)
	await _verify_overlay_scene("res://MapOverlay.tscn", "MapPanel", failures)

	if failures.is_empty():
		print("Landscape UI verification passed.")
		scene.queue_free()
		quit(0)
		return

	for failure in failures:
		push_error(failure)
	scene.queue_free()
	quit(1)


func _verify_hud_layout(hud: Node, failures: Array[String]) -> void:
	var left_panel := hud.get_node_or_null("Root/SafeArea/MainLayout/LeftPanel") as Control
	var center_panel := hud.get_node_or_null("Root/SafeArea/MainLayout/CenterPanel") as Control
	var right_panel := hud.get_node_or_null("Root/SafeArea/MainLayout/RightPanel") as Control

	if left_panel == null or center_panel == null or right_panel == null:
		failures.append("Landscape panels are missing.")
		return

	if left_panel.size.x < 250.0:
		failures.append("LeftPanel is too narrow: %.1f." % left_panel.size.x)
	if right_panel.size.x < 250.0:
		failures.append("RightPanel is too narrow: %.1f." % right_panel.size.x)
	if center_panel.size.x <= left_panel.size.x:
		failures.append("CenterPanel did not expand enough: %.1f." % center_panel.size.x)


func _verify_pile_layout(scene: Node, hud: Node, failures: Array[String]) -> void:
	var piles := scene.get_node_or_null("Piles") as Node2D
	var center_panel := hud.get_node_or_null("Root/SafeArea/MainLayout/CenterPanel") as Control
	var right_panel := hud.get_node_or_null("Root/SafeArea/MainLayout/RightPanel") as Control
	if piles == null or center_panel == null or right_panel == null:
		return

	var center_rect := center_panel.get_global_rect()
	var right_rect := right_panel.get_global_rect()
	for i in range(7):
		var tableau := piles.get_node_or_null("Tableau_%d" % [i + 1]) as Node2D
		if tableau == null:
			failures.append("Tableau_%d is missing." % [i + 1])
			continue
		if not center_rect.has_point(tableau.position):
			failures.append("Tableau_%d is outside CenterPanel: %s." % [i + 1, tableau.position])

	for pile_name in ["Stock", "Waste", "Foundation_1", "Foundation_2", "Foundation_3", "Foundation_4", "Reserve"]:
		var pile := piles.get_node_or_null(pile_name) as Node2D
		if pile == null:
			failures.append("%s is missing." % pile_name)
			continue
		if not right_rect.has_point(pile.position):
			failures.append("%s is outside RightPanel: %s." % [pile_name, pile.position])


func _verify_board_backdrop(scene: Node, hud: Node, failures: Array[String]) -> void:
	var board_backdrop := scene.get_node_or_null("BoardBackdrop") as ColorRect
	var resource_backdrop := scene.get_node_or_null("ResourceBackdrop") as ColorRect
	var piles := scene.get_node_or_null("Piles") as Node2D
	var center_panel := hud.get_node_or_null("Root/SafeArea/MainLayout/CenterPanel") as Control
	var right_panel := hud.get_node_or_null("Root/SafeArea/MainLayout/RightPanel") as Control
	if board_backdrop == null or resource_backdrop == null or piles == null or center_panel == null or right_panel == null:
		failures.append("Board/resource backdrop, piles, or gameplay panels are missing.")
		return

	var center_rect := center_panel.get_global_rect()
	var backdrop_rect := board_backdrop.get_global_rect()
	if not backdrop_rect.is_equal_approx(center_rect):
		failures.append("BoardBackdrop does not match CenterPanel: %s != %s." % [backdrop_rect, center_rect])
	var right_rect := right_panel.get_global_rect()
	var resource_rect := resource_backdrop.get_global_rect()
	if not resource_rect.is_equal_approx(right_rect):
		failures.append("ResourceBackdrop does not match RightPanel: %s != %s." % [resource_rect, right_rect])
	if board_backdrop.z_index >= piles.z_index or resource_backdrop.z_index >= piles.z_index:
		failures.append("Gameplay backdrops must render behind Piles.")


func _verify_overlay_scene(scene_path: String, panel_path: String, failures: Array[String]) -> void:
	var packed := load(scene_path) as PackedScene
	if packed == null:
		failures.append("%s could not be loaded." % scene_path)
		return

	var overlay := packed.instantiate()
	root.add_child(overlay)
	if overlay is CanvasLayer:
		(overlay as CanvasLayer).visible = true
	await process_frame

	var panel := overlay.get_node_or_null(panel_path) as Control
	if panel == null:
		failures.append("%s is missing panel %s." % [scene_path, panel_path])
		overlay.queue_free()
		return

	var viewport_rect := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	var panel_rect := panel.get_global_rect()
	if not viewport_rect.encloses(panel_rect):
		failures.append("%s/%s is outside landscape viewport: %s in %s." % [
			scene_path,
			panel_path,
			panel_rect,
			viewport_rect
		])

	overlay.queue_free()
