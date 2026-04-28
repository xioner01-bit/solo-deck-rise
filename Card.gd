extends Area2D
class_name Card

const CARD_SIZE := Vector2(100, 150)
const BACK_TEXTURE_PATH := "res://cards/card-back1.png"

@export var suit := ""
@export var rank := 0
@export var face_texture: Texture2D
@export var back_texture: Texture2D

static var texture_cache: Dictionary = {}
static var next_uid := 1

var card_uid := 0
var is_face_up := false
var is_corrupted := false
var preview_face_up := false
var color_override := ""

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	if card_uid == 0:
		card_uid = next_uid
		next_uid += 1
	update_visual()


func setup(card_suit: String, card_rank: int) -> void:
	if card_uid == 0:
		card_uid = next_uid
		next_uid += 1
	suit = card_suit
	rank = card_rank
	face_texture = _load_texture(get_texture_path())
	back_texture = _load_texture(BACK_TEXTURE_PATH)
	update_visual()


func get_texture_path() -> String:
	return "res://cards/card-%s-%d.png" % [suit, rank]


func set_face_up(value: bool) -> void:
	is_face_up = value
	if is_inside_tree():
		update_visual()


func set_corrupted(value: bool) -> void:
	is_corrupted = value
	if is_inside_tree():
		update_visual()


func show_preview() -> void:
	preview_face_up = true
	update_visual()


func clear_preview() -> void:
	preview_face_up = false
	update_visual()


func set_rank(new_rank: int) -> void:
	rank = new_rank
	face_texture = _load_texture(get_texture_path())
	update_visual()


func set_color_override(new_color_override: String) -> void:
	color_override = new_color_override
	update_visual()


func update_visual() -> void:
	if sprite == null:
		return

	sprite.texture = face_texture if is_face_up or preview_face_up else back_texture
	match color_override:
		"red":
			sprite.modulate = Color(1.0, 0.82, 0.82, 1.0)
		"black":
			sprite.modulate = Color(0.82, 0.9, 1.0, 1.0)
		_:
			sprite.modulate = Color.WHITE
	if is_corrupted and (is_face_up or preview_face_up):
		sprite.modulate = sprite.modulate.lerp(Color(0.55, 0.2, 0.85, 1.0), 0.38)


func contains_global_point(point: Vector2) -> bool:
	var local_point := to_local(point)
	var rect := Rect2(-CARD_SIZE / 2.0, CARD_SIZE)
	return rect.has_point(local_point)


func is_red() -> bool:
	if color_override == "red":
		return true
	if color_override == "black":
		return false
	return suit == "hearts" or suit == "diamonds"


func is_black() -> bool:
	if color_override == "black":
		return true
	if color_override == "red":
		return false
	return suit == "clubs" or suit == "spades"


func _load_texture(path: String) -> Texture2D:
	if not texture_cache.has(path):
		texture_cache[path] = load(path)
	return texture_cache[path]
