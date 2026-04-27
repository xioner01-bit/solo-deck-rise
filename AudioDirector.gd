extends Node
class_name AudioDirectorNode

const MUSIC_BUS := "Music"
const SFX_BUS := "SFX"

const MUSIC_PATHS := {
	"menu": "res://assets/music/menu.ogg",
	"shelter": "res://assets/music/shelter.ogg",
	"map": "res://assets/music/map.ogg",
	"garden": "res://assets/music/biome_garden.ogg",
	"archive": "res://assets/music/biome_archive.ogg",
	"throne": "res://assets/music/biome_throne.ogg",
	"reward": "res://assets/music/reward.ogg",
	"end": "res://assets/music/end.ogg"
}

const SFX_PATHS := {
	"button": "res://assets/sfx/button.wav",
	"card_move": "res://assets/sfx/card_move.wav",
	"card_draw": "res://assets/sfx/card_draw.wav",
	"card_reveal": "res://assets/sfx/card_reveal.wav",
	"foundation": "res://assets/sfx/foundation.wav",
	"ability": "res://assets/sfx/ability.wav",
	"room_goal": "res://assets/sfx/room_goal.wav",
	"room_complete": "res://assets/sfx/room_complete.wav",
	"room_fail": "res://assets/sfx/room_fail.wav",
	"reward": "res://assets/sfx/reward.wav",
	"map_select": "res://assets/sfx/map_select.wav"
}

var music_volume_db := -10.0
var sfx_volume_db := -4.0
var current_music_key := ""
var music_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []


func _ready() -> void:
	_ensure_audio_buses()
	music_player = AudioStreamPlayer.new()
	music_player.bus = MUSIC_BUS
	music_player.volume_db = music_volume_db
	add_child(music_player)

	for i in range(8):
		var player := AudioStreamPlayer.new()
		player.bus = SFX_BUS
		player.volume_db = sfx_volume_db
		sfx_players.append(player)
		add_child(player)


func play_music(key: String) -> void:
	if key == current_music_key and music_player != null and music_player.playing:
		return

	var stream := _load_audio_stream(String(MUSIC_PATHS.get(key, "")))
	if stream == null:
		current_music_key = ""
		if music_player != null:
			music_player.stop()
		return

	current_music_key = key
	music_player.stream = stream
	music_player.volume_db = music_volume_db
	music_player.play()


func stop_music() -> void:
	current_music_key = ""
	if music_player != null:
		music_player.stop()


func play_sfx(key: String) -> void:
	var stream := _load_audio_stream(String(SFX_PATHS.get(key, "")))
	if stream == null:
		return

	for player in sfx_players:
		if not player.playing:
			player.stream = stream
			player.volume_db = sfx_volume_db
			player.play()
			return

	var fallback_player := sfx_players[0]
	fallback_player.stream = stream
	fallback_player.volume_db = sfx_volume_db
	fallback_player.play()


func play_room_music(biome_id: String) -> void:
	match biome_id:
		"archive":
			play_music("archive")
		"throne":
			play_music("throne")
		_:
			play_music("garden")


func set_music_volume_db(value: float) -> void:
	music_volume_db = value
	if music_player != null:
		music_player.volume_db = music_volume_db


func set_sfx_volume_db(value: float) -> void:
	sfx_volume_db = value
	for player in sfx_players:
		player.volume_db = sfx_volume_db


func _load_audio_stream(path: String) -> AudioStream:
	if path == "" or not ResourceLoader.exists(path):
		return null
	return load(path) as AudioStream


func _ensure_audio_buses() -> void:
	if AudioServer.get_bus_index(MUSIC_BUS) == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.get_bus_count() - 1, MUSIC_BUS)
	if AudioServer.get_bus_index(SFX_BUS) == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.get_bus_count() - 1, SFX_BUS)
