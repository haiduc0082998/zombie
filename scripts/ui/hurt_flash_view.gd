class_name HurtFlashView
extends ColorRect
## Máu văng lên rìa màn hình mỗi lần bị đánh trúng, mỗi cú một hình khác nhau.

const SECONDS := 1.1

var _shader := ShaderMaterial.new()
var _tween: Tween


func _init() -> void:
	visible = false
	_shader.shader = load("res://shaders/hurt_flash.gdshader")
	_shader.set_shader_parameter("noise", LowHealthView.blood_noise())
	material = _shader


func play() -> void:
	if _tween:
		_tween.kill()
	_shader.set_shader_parameter("seed", Vector2(randf(), randf()))
	_set_age(0.0)
	show()
	_tween = create_tween()
	_tween.tween_method(_set_age, 0.0, 1.0, SECONDS)
	_tween.tween_callback(hide)


func _set_age(age: float) -> void:
	_shader.set_shader_parameter("age", age)
