class_name LowHealthView
extends ColorRect
## Máu dưới 25%: cảnh mờ, nhạt màu, máu loang từ mép vào và tiếng tim đập, càng ít máu càng nặng.
## Nằm dưới mọi phần khác của HUD nên chữ và thanh máu vẫn rõ.

const THRESHOLD := 25.0
## Máu từ mức này trở xuống thì nặng nhất.
const WORST := 5.0
const MIN_STRENGTH := 0.4
const FADE_SPEED := 1.5
## Máu loang chậm hơn cảnh mờ để thấy nó bò vào.
const SPREAD_SPEED := 0.3
const SLOW_BEAT := 1.05
const FAST_BEAT := 0.6

static var _noise: NoiseTexture2D

var strength := 0.0
var spread := 0.0

var _stats: SurvivalStats
var _beat_left := 0.0
var _beat := 0.0
var _shader := ShaderMaterial.new()


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	_shader.shader = load("res://shaders/low_health.gdshader")
	material = _shader
	_shader.set_shader_parameter("noise", blood_noise())


## Ảnh nhiễu tạo hình vệt máu, dùng chung với HurtFlashView.
static func blood_noise() -> NoiseTexture2D:
	if _noise:
		return _noise
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.012
	noise.fractal_octaves = 4
	_noise = NoiseTexture2D.new()
	_noise.width = 256
	_noise.height = 256
	_noise.seamless = true
	_noise.noise = noise
	return _noise


func bind(stats: SurvivalStats) -> void:
	_stats = stats


static func strength_for(health: float) -> float:
	if health >= THRESHOLD or health <= 0.0:
		return 0.0
	return clampf(remap(health, THRESHOLD, WORST, MIN_STRENGTH, 1.0), MIN_STRENGTH, 1.0)


func _process(delta: float) -> void:
	if _stats == null:
		return
	var wanted := 0.0 if _stats.is_dead else strength_for(_stats.health)
	strength = move_toward(strength, wanted, FADE_SPEED * delta)
	spread = move_toward(spread, wanted, SPREAD_SPEED * delta)
	visible = strength > 0.0
	if not visible:
		_beat_left = 0.0
		spread = 0.0
		return
	_beat = maxf(_beat - delta * 2.5, 0.0)
	_beat_left -= delta
	if _beat_left <= 0.0 and wanted > 0.0:
		_beat_left = lerpf(SLOW_BEAT, FAST_BEAT, wanted)
		_beat = 1.0
		Sfx.play(self, "heartbeat", lerpf(-10.0, -2.0, wanted))
	_shader.set_shader_parameter("strength", strength)
	_shader.set_shader_parameter("spread", spread)
	_shader.set_shader_parameter("beat", _beat)
