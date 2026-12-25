class_name Ambience
extends Node
## Tiếng nền của thế giới: gió, mưa, côn trùng ban đêm, sấm. Vào nhà thì nhỏ lại. City tạo lúc vào game.

const SILENT_DB := -60.0
const INDOOR_DB := -11.0
const FADE_DB_PER_SECOND := 24.0
const WIND_DB := -20.0
const RAIN_DB := -9.0
const NIGHT_DB := -21.0

var _clock: WorldClock
var _loops: Dictionary[String, AudioStreamPlayer] = {}


func _init() -> void:
	name = "Ambience"


func setup(clock: WorldClock) -> void:
	_clock = clock
	clock.lightning_struck.connect(_on_lightning)


func _ready() -> void:
	for id: String in ["wind", "rain", "night"]:
		var player := AudioStreamPlayer.new()
		player.stream = Sfx.stream(id)
		player.volume_db = SILENT_DB
		add_child(player)
		_loops[id] = player


func _process(delta: float) -> void:
	for id in _loops:
		var player := _loops[id]
		var goal := target_db(id)
		player.volume_db = move_toward(player.volume_db, goal, FADE_DB_PER_SECOND * delta)
		# Tắt hẳn thì khỏi tốn công trộn tiếng.
		if player.playing != (player.volume_db > SILENT_DB):
			player.playing = not player.playing


func target_db(id: String) -> float:
	var base := SILENT_DB
	match id:
		"wind":
			base = WIND_DB + (9.0 if _clock.weather in [WorldClock.Weather.STORM, WorldClock.Weather.FOG] else 0.0)
		"rain":
			if _clock.is_raining():
				base = RAIN_DB + (4.0 if _clock.weather == WorldClock.Weather.STORM else 0.0)
		"night":
			if _clock.is_night() and not _clock.is_raining():
				base = NIGHT_DB
	return base + INDOOR_DB if base > SILENT_DB and _clock.is_roofed() else base


# Ánh chớp tới trước, tiếng sấm tới sau.
func _on_lightning() -> void:
	create_tween().tween_callback(Sfx.play.bind(self, "thunder", -4.0, 0.12)).set_delay(randf_range(0.4, 2.2))
