class_name HazardView
extends Control
## Màn hình lúc đứng trong khói độc hoặc lửa, tách khỏi máu văng của HurtFlashView.
## Dâng lên khi còn ở trong vùng, tan dần khi ra ngoài.

## Vùng khói lửa báo mỗi HazardZone.TICK giây, giữ lâu hơn một chút để không chập chờn.
const HOLD := 0.35
const RISE_SPEED := 2.0
const GAS_FADE_SPEED := 0.6
const BURN_FADE_SPEED := 1.6

var gas_level := 0.0
var burn_level := 0.0

var _gas_hold := 0.0
var _burn_hold := 0.0
var _gas := _overlay("res://shaders/gas_view.gdshader")
var _burn := _overlay("res://shaders/burn_view.gdshader")


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_gas)
	add_child(_burn)


## Gọi liên tục khi còn đứng trong khói độc.
func choke() -> void:
	_gas_hold = HOLD


## Gọi liên tục khi còn đứng trong lửa.
func scorch() -> void:
	_burn_hold = HOLD


func _process(delta: float) -> void:
	gas_level = _step(gas_level, _gas_hold, GAS_FADE_SPEED, delta)
	burn_level = _step(burn_level, _burn_hold, BURN_FADE_SPEED, delta)
	_gas_hold -= delta
	_burn_hold -= delta
	_show(_gas, gas_level)
	_show(_burn, burn_level)


static func _step(level: float, hold: float, fade_speed: float, delta: float) -> float:
	return move_toward(level, 1.0, RISE_SPEED * delta) if hold > 0.0 else move_toward(level, 0.0, fade_speed * delta)


static func _show(overlay: ColorRect, level: float) -> void:
	overlay.visible = level > 0.0
	(overlay.material as ShaderMaterial).set_shader_parameter("level", level)


static func _overlay(shader_path: String) -> ColorRect:
	var shader := ShaderMaterial.new()
	shader.shader = load(shader_path)
	shader.set_shader_parameter("noise", LowHealthView.blood_noise())
	var rect := ColorRect.new()
	rect.material = shader
	rect.visible = false
	rect.mouse_filter = MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(PRESET_FULL_RECT)
	return rect
