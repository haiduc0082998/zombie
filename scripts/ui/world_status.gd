class_name WorldStatus
extends Control
## Ngày giờ và thời tiết dưới bản đồ nhỏ, bản tin radio ở phía trên. Chỉ hiện khi có WorldClock.

const REFRESH_INTERVAL := 0.25
const RADIO_SECONDS := 9.0

var player: Player

var _clock: WorldClock
var _missions: Missions
var _refresh_left := 0.0
var _radio_tween: Tween

@onready var _time: Label = $Time
@onready var _mission: Label = $Mission
@onready var _radio: Label = $Radio


func _ready() -> void:
	_time.text = ""
	_radio.text = ""
	_mission.text = ""


func _process(delta: float) -> void:
	_refresh_left -= delta
	if _refresh_left > 0.0:
		return
	_refresh_left = REFRESH_INTERVAL
	if _clock == null:
		_clock = get_tree().get_first_node_in_group(WorldClock.GROUP)
		var events: WorldEvents = get_tree().get_first_node_in_group(WorldEvents.GROUP)
		_missions = get_tree().get_first_node_in_group(Missions.GROUP)
		if _clock == null or events == null or _missions == null:
			_clock = null
			return
		_missions.announced.connect(show_radio)
		events.announced.connect(show_radio)
	_time.text = "%s\n%s\n%s" % [_clock.clock_text(), _clock.weather_name(), _moon_text()]
	_mission.text = _missions.summary(player) if player else ""
	_time.modulate = Color(1.0, 0.4, 0.35) if _clock.is_blood_moon() else Color(0.65, 0.75, 1.0) if _clock.is_night() else Color.WHITE


func _moon_text() -> String:
	if _clock.is_blood_moon():
		return "TRĂNG MÁU"
	var nights := BloodMoon.nights_left(_clock.day, _clock.hour)
	return "Trăng máu: %s" % ("đêm nay" if nights == 0 else "%d đêm nữa" % nights)


func show_radio(text: String) -> void:
	_radio.text = text
	Sfx.play(self, "radio", -3.0)
	if _radio_tween:
		_radio_tween.kill()
	_radio_tween = create_tween()
	_radio_tween.tween_interval(RADIO_SECONDS)
	_radio_tween.tween_callback(_radio.set_text.bind(""))
