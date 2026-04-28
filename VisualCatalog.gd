extends RefCounted
class_name VisualCatalog

const BACKGROUND_PATHS := {
	"menu": "res://assets/art/backgrounds/menu.png",
	"shelter": "res://assets/art/backgrounds/shelter.png",
	"map": "res://assets/art/backgrounds/map.png",
	"garden": "res://assets/art/backgrounds/biome_garden.png",
	"archive": "res://assets/art/backgrounds/biome_archive.png",
	"throne": "res://assets/art/backgrounds/biome_throne.png",
	"reward": "res://assets/art/backgrounds/reward.png",
	"end": "res://assets/art/backgrounds/end.png"
}

const UI_TEXTURE_PATHS := {
	"panel": "res://assets/art/ui/panel.png",
	"button": "res://assets/art/ui/button.png",
	"menu_panel": "res://assets/art/ui/menu_panel.png",
	"menu_logo": "res://assets/art/ui/menu_logo.png",
	"menu_button_normal": "res://assets/art/ui/menu_button_normal.png",
	"menu_button_hover": "res://assets/art/ui/menu_button_hover.png",
	"menu_button_pressed": "res://assets/art/ui/menu_button_pressed.png",
	"menu_button_disabled": "res://assets/art/ui/menu_button_disabled.png",
	"progress_consonance": "res://assets/art/ui/progress_consonance.png",
	"progress_fog": "res://assets/art/ui/progress_fog.png"
}

const ICON_PATHS := {
	"consonance": "res://assets/art/icons/consonance.png",
	"fog": "res://assets/art/icons/fog.png",
	"memory": "res://assets/art/icons/memory.png",
	"grace": "res://assets/art/icons/grace.png",
	"charge": "res://assets/art/icons/charge.png",
	"sight": "res://assets/art/icons/seal_sight.png",
	"order": "res://assets/art/icons/seal_order.png",
	"will": "res://assets/art/icons/seal_will.png",
	"room_open": "res://assets/art/icons/room_open.png",
	"room_locked": "res://assets/art/icons/room_locked.png"
}

const FONT_PATHS := {
	"main": [
		"res://assets/fonts/main.ttf",
		"res://assets/fonts/main.otf"
	],
	"title": [
		"res://assets/fonts/title.ttf",
		"res://assets/fonts/title.otf"
	]
}


static func get_texture(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


static func get_background(key: String) -> Texture2D:
	return get_texture(String(BACKGROUND_PATHS.get(key, "")))


static func get_ui_texture(key: String) -> Texture2D:
	return get_texture(String(UI_TEXTURE_PATHS.get(key, "")))


static func get_icon(key: String) -> Texture2D:
	return get_texture(String(ICON_PATHS.get(key, "")))


static func get_font(key: String) -> Font:
	for path_variant in Array(FONT_PATHS.get(key, [])):
		var path := String(path_variant)
		if ResourceLoader.exists(path):
			return load(path) as Font
	return null
