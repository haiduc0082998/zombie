class_name WorldClock
extends Node3D
## Ngày đêm và thời tiết: đổi mặt trời, bầu trời, sương, mưa; ban đêm và trời xấu làm zombie khó nhìn, khó nghe hơn.
## City tạo node này lúc vào game. Giờ trong game: 6 giờ sáng tới 18 giờ là ngày.

signal hour_passed(day: int, hour: int)
signal weather_changed(weather: Weather)
signal lightning_struck

enum Weather { CLEAR, FOG, RAIN, STORM }

const GROUP := "world_clock"
const DAWN := 6
const DUSK := 18
const NAMES: Dictionary[Weather, String] = {
	Weather.CLEAR: "Quang đãng", Weather.FOG: "Sương mù", Weather.RAIN: "Mưa", Weather.STORM: "Bão",
}
const SANDSTORM := "Bão cát"
## Tỉ lệ gặp từng loại, theo thứ tự Weather.
const ODDS: Array[float] = [5.0, 2.0, 2.0, 1.0]
## Mỗi loại: mây che, mật độ sương, lượng mưa, hệ số mắt zombie, hệ số tai zombie, độ lạnh thêm khi ở ngoài trời.
const LOOKS: Dictionary[Weather, Array] = {
	Weather.CLEAR: [0.0, 0.006, 0.0, 1.0, 1.0, 0.0],
	Weather.FOG: [0.6, 0.05, 0.0, 0.55, 1.0, 0.2],
	Weather.RAIN: [0.65, 0.014, 0.6, 0.85, 0.65, 0.6],
	Weather.STORM: [0.95, 0.024, 1.0, 0.7, 0.4, 1.0],
}
const BLEND_SECONDS := 6.0
const NIGHT_SIGHT := 0.65
const NIGHT_SPEED := 1.2
const SUN_ENERGY := 1.05
const MOON_ENERGY := 0.3
## Bầu trời đổi màu từng nấc, vì mỗi lần đổi máy phải vẽ lại ảnh phản chiếu của trời.
const SKY_INTERVAL := 0.5
const ROOF_INTERVAL := 0.2
const RAIN_HEIGHT := 7.0
## Trong nhà ban đêm vẫn lạnh, nhưng ít hơn và không bị ướt.
const INDOOR_CHILL := 0.4
const PLAINS_HEAT := 0.5
const INDOOR_HEAT := 0.35
## Mây kín thì bớt nóng chừng này.
const CLOUD_SHADE := 0.7

const NIGHT_TOP := Color(0.05, 0.07, 0.14)
const NIGHT_HORIZON := Color(0.13, 0.16, 0.25)
const NIGHT_AMBIENT := Color(0.58, 0.66, 0.84)
const BLOOD_TOP := Color(0.24, 0.05, 0.08)
const BLOOD_HORIZON := Color(0.52, 0.16, 0.14)
const BLOOD_AMBIENT := Color(0.95, 0.66, 0.68)
const BLOOD_LIGHT := Color(1.0, 0.56, 0.48)
## Trăng máu sáng hơn đêm thường: zombie nhìn rõ như ban ngày, người chơi cũng vậy.
const BLOOD_MOON_ENERGY := 0.5
const MOON_ANGLES := Vector3(-50.0, 40.0, 0.0)
const MOON_DISTANCE := 185.0
const MOON_SIZE := 26.0
const CLOUD := Color(0.5, 0.52, 0.55)
const SAND := Color(0.72, 0.55, 0.34)

@export var day_seconds := 180.0
@export var night_seconds := 120.0
@export var start_hour := 8.0
## Thời tiết giữ nguyên trong chừng này giây rồi mới có thể đổi.
@export var min_weather_seconds := 60.0
@export var max_weather_seconds := 130.0

var day := 1
var hour := 8.0
var weather := Weather.CLEAR

var _cloud := 0.0
var _fog := 0.006
var _rain := 0.0
var _sight := 1.0
var _hearing := 1.0
var _weather_left := 0.0
var _sky_left := 0.0
var _roof_left := 0.0
var _bolt_left := 0.0
var _flash := 0.0
var _is_in_desert := false
var _is_roofed := false
var _desert := Vector2.ZERO
var _sun: DirectionalLight3D
var _environment: Environment
var _sky: ProceduralSkyMaterial
var _base: Dictionary[StringName, Color] = {}
var _drops := CPUParticles3D.new()
var _moon := MeshInstance3D.new()


func _init() -> void:
	name = "WorldClock"


## Gọi trước khi đưa vào cây cảnh.
func setup(sun: DirectionalLight3D, world: WorldEnvironment, desert: Vector2) -> void:
	_sun = sun
	_desert = desert
	# Nhà cao ở sau lưng vẫn phải đổ bóng vào tầng bóng gần nhất, dù mặt trời thấp.
	sun.directional_shadow_pancake_size = 70.0
	# Bản riêng, để chơi lại thì trời không còn màu của lần trước.
	_environment = world.environment.duplicate()
	_environment.sky = _environment.sky.duplicate()
	_environment.sky.radiance_size = Sky.RADIANCE_SIZE_32
	_sky = _environment.sky.sky_material.duplicate()
	_environment.sky.sky_material = _sky
	world.environment = _environment
	for property: StringName in [&"sky_top_color", &"sky_horizon_color", &"ground_horizon_color", &"ground_bottom_color"]:
		_base[property] = _sky.get(property)
	_base[&"ambient"] = _environment.ambient_light_color
	_base[&"fog"] = _environment.fog_light_color
	_base[&"sun"] = sun.light_color


func _ready() -> void:
	add_to_group(GROUP)
	hour = start_hour
	_weather_left = max_weather_seconds
	_build_rain()
	_build_moon()
	_apply()


func _exit_tree() -> void:
	Zombie.sight_scale = 1.0
	Zombie.hearing_scale = 1.0
	Zombie.speed_scale = 1.0


func _process(delta: float) -> void:
	advance(delta)
	_blend(delta)
	_strike_lightning(delta)
	_follow_camera(delta)
	_apply()


func is_night() -> bool:
	return hour < DAWN or hour >= DUSK


## Từ 18 giờ đêm trăng máu tới 6 giờ sáng hôm sau.
func is_blood_moon() -> bool:
	return is_night() and BloodMoon.is_moon_night(BloodMoon.night_of(day, hour))


## Trời đỏ tới mức nào: 0 = không, 1 = đỏ hẳn. Đỏ dần lúc hoàng hôn, nhạt dần lúc rạng sáng.
func redness() -> float:
	var night := day if hour >= 12.0 else day - 1
	return 1.0 - daylight() if BloodMoon.is_moon_night(night) else 0.0


## 1 = ban ngày, 0 = đêm hẳn.
func daylight() -> float:
	return smoothstep(5.0, 7.0, hour) * (1.0 - smoothstep(17.0, 19.0, hour))


func weather_name() -> String:
	return SANDSTORM if weather == Weather.FOG and _is_in_desert else NAMES[weather]


func clock_text() -> String:
	return "Ngày %d   %02d:%02d" % [day, int(hour), int(fmod(hour, 1.0) * 6.0) * 10]


## Độ lạnh ở một chỗ, xem SurvivalStats.chill.
func chill(is_roofed: bool) -> float:
	var night := 1.0 - daylight()
	return night * INDOOR_CHILL if is_roofed else night + LOOKS[weather][5]


## Độ nóng ở một chỗ, xem SurvivalStats.hotness. Nóng nhất giữa trưa sa mạc trời quang.
func hotness(is_roofed: bool) -> float:
	var sun := sin(clampf(inverse_lerp(DAWN, DUSK, hour), 0.0, 1.0) * PI)
	return sun * (1.0 if _is_in_desert else PLAINS_HEAT) * (1.0 - CLOUD_SHADE * _cloud) * (INDOOR_HEAT if is_roofed else 1.0)


## Một giờ trong game dài bao nhiêu giây thật.
func seconds_per_hour() -> float:
	return (night_seconds if is_night() else day_seconds) / 12.0


func is_raining() -> bool:
	return _rain > 0.3


## Người chơi đang ở dưới mái.
func is_roofed() -> bool:
	return _is_roofed


## Có mái hay tán cây che phía trên không.
static func has_roof(node: Node3D, height := 1.7) -> bool:
	var from := node.global_position + Vector3.UP * height
	return not node.get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(from, from + Vector3.UP * 60.0, 1)).is_empty()


func advance(seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		var hours_per_second := 1.0 / seconds_per_hour()
		var before := int(hour)
		# Dừng ở từng đầu giờ để không bỏ sót giờ nào và đổi đúng nhịp ngày, đêm.
		var step := minf(left, (before + 1.0 - hour) / hours_per_second)
		left -= step
		hour += step * hours_per_second
		if hour < before + 1.0 - 0.0001:
			break
		hour = before + 1.0
		if hour >= 24.0:
			hour = 0.0
			day += 1
		hour_passed.emit(day, int(hour))
	_weather_left -= seconds
	if _weather_left <= 0.0:
		var random := RandomNumberGenerator.new()
		random.randomize()
		set_weather(random.rand_weighted(ODDS) as Weather)


func pack() -> Dictionary:
	return {"day": day, "hour": hour, "weather": weather, "weather_left": _weather_left}


func unpack(state: Dictionary) -> void:
	day = state["day"]
	hour = state["hour"]
	weather = state["weather"]
	_weather_left = state["weather_left"]
	settle()


func set_weather(next: Weather) -> void:
	_weather_left = randf_range(min_weather_seconds, max_weather_seconds)
	if next == weather:
		return
	weather = next
	_bolt_left = randf_range(3.0, 8.0)
	weather_changed.emit(weather)


## Chuyển ngay sang trạng thái hiện tại, khỏi chờ trời đổi dần.
func settle() -> void:
	_blend(INF)
	_sky_left = 0.0
	_apply()


func _blend(delta: float) -> void:
	var look := LOOKS[weather]
	var amount := minf(delta / BLEND_SECONDS * 3.0, 1.0)
	_cloud = lerpf(_cloud, look[0], amount)
	_fog = lerpf(_fog, look[1], amount)
	_rain = lerpf(_rain, look[2], amount)
	_sight = lerpf(_sight, look[3], amount)
	_hearing = lerpf(_hearing, look[4], amount)


# Một chớp sáng rồi tắt dần, không nháy liên tục.
func _strike_lightning(delta: float) -> void:
	_flash = move_toward(_flash, 0.0, delta * 2.0)
	if weather != Weather.STORM:
		return
	_bolt_left -= delta
	if _bolt_left <= 0.0:
		_bolt_left = randf_range(5.0, 14.0)
		_flash = 0.8
		lightning_struck.emit()


func _follow_camera(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := camera.global_position
	_drops.global_position = eye + Vector3.UP * RAIN_HEIGHT
	_moon.global_position = eye + Basis.from_euler(MOON_ANGLES * PI / 180.0).z * MOON_DISTANCE
	_roof_left -= delta
	if _roof_left <= 0.0:
		_roof_left = ROOF_INTERVAL
		_is_in_desert = Vector2(eye.x, eye.z).dot(_desert) > 0.0
		_is_roofed = has_roof(camera, 0.0)
		var player: Player = get_tree().get_first_node_in_group("player")
		if player:
			player.stats.chill = chill(_is_roofed)
			player.stats.hotness = hotness(_is_roofed)
	_drops.emitting = _rain > 0.1 and not _is_roofed
	_drops.visible = not _is_roofed


func _apply() -> void:
	var light := daylight()
	var red := redness()
	Zombie.sight_scale = lerpf(lerpf(NIGHT_SIGHT, 1.0, red), 1.0, light) * _sight
	Zombie.hearing_scale = _hearing
	Zombie.speed_scale = lerpf(NIGHT_SPEED, 1.0, light)
	# Cùng một đèn: ban ngày là mặt trời, ban đêm là mặt trăng, đổi vai lúc tối nhất.
	if light > 0.5:
		var passed := inverse_lerp(DAWN, DUSK, hour)
		_sun.rotation_degrees = Vector3(-10.0 - 42.0 * sin(passed * PI), lerpf(-120.0, 30.0, passed), 0.0)
		_sun.light_color = _base[&"sun"]
		_sun.light_energy = (light - 0.5) * 2.0 * SUN_ENERGY * (1.0 - 0.8 * _cloud)
	else:
		_sun.rotation_degrees = MOON_ANGLES
		_sun.light_color = Color(0.78, 0.85, 1.0).lerp(BLOOD_LIGHT, red)
		_sun.light_energy = (0.5 - light) * 2.0 * lerpf(MOON_ENERGY, BLOOD_MOON_ENERGY, red) * (1.0 - 0.7 * _cloud)
	_moon.visible = red > 0.02
	(_moon.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color.a = red * (1.0 - 0.8 * _cloud)
	_environment.ambient_light_color = NIGHT_AMBIENT.lerp(BLOOD_AMBIENT, red).lerp(_base[&"ambient"], light)
	_environment.ambient_light_energy = lerpf(0.45, 0.55, light) + _flash
	_environment.fog_density = _fog
	var horizon := NIGHT_HORIZON.lerp(BLOOD_HORIZON, red)
	var top := NIGHT_TOP.lerp(BLOOD_TOP, red)
	var haze := _tinted(horizon, _base[&"fog"], light)
	if _is_in_desert and weather == Weather.FOG:
		haze = haze.lerp(SAND * lerpf(0.18, 1.0, light), _cloud)
	_environment.fog_light_color = haze
	# Sương dày thì nuốt luôn bầu trời, nếu không nhà xa sẽ in bóng lên nền trời trong.
	_environment.fog_sky_affect = clampf((_fog - 0.006) * 30.0, 0.0, 1.0)
	_sky_left -= get_process_delta_time()
	if _sky_left <= 0.0:
		_sky_left = SKY_INTERVAL
		_sky.sky_top_color = _tinted(top, _base[&"sky_top_color"], light)
		_sky.sky_horizon_color = _tinted(horizon, _base[&"sky_horizon_color"], light)
		_sky.ground_horizon_color = _tinted(horizon, _base[&"ground_horizon_color"], light)
		_sky.ground_bottom_color = _tinted(top, _base[&"ground_bottom_color"], light)


func _tinted(night: Color, by_day: Color, light: float) -> Color:
	return night.lerp(by_day.lerp(CLOUD, _cloud), light)


# Mặt trăng đỏ to, chỉ hiện trong đêm trăng máu; nhà cửa vẫn che được nó.
func _build_moon() -> void:
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.3, 0.2, 1.0))
	fade.set_color(1, Color(0.8, 0.05, 0.03, 0.0))
	fade.add_point(0.5, Color(0.85, 0.13, 0.08, 1.0))
	fade.add_point(0.54, Color(0.8, 0.08, 0.05, 0.35))
	var texture := GradientTexture2D.new()
	texture.gradient = fade
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 256
	texture.height = 256
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.disable_fog = true
	material.albedo_texture = texture
	var quad := QuadMesh.new()
	quad.size = Vector2(MOON_SIZE, MOON_SIZE) * 2.0
	quad.material = material
	_moon.mesh = quad
	_moon.visible = false
	_moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_moon)


func _build_rain() -> void:
	var streak := QuadMesh.new()
	streak.size = Vector2(0.012, 0.5)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	material.albedo_color = Color(0.7, 0.78, 0.88, 0.35)
	streak.material = material
	_drops.mesh = streak
	_drops.amount = 320
	_drops.lifetime = 0.6
	_drops.emitting = false
	_drops.local_coords = false
	_drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_drops.emission_box_extents = Vector3(9.0, 1.0, 9.0)
	_drops.direction = Vector3.DOWN
	_drops.spread = 2.0
	_drops.gravity = Vector3.ZERO
	_drops.initial_velocity_min = 15.0
	_drops.initial_velocity_max = 18.0
	add_child(_drops)
