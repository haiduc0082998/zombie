class_name StalkerZombie
extends Zombie
## Gần như trong suốt và không kêu. Lộ hình khi tới sát, khi trúng đòn hoặc khi bị đèn pin rọi vào.

const REVEAL_DISTANCE := 4.0
const HIT_REVEAL_SECONDS := 3.0
const LIGHT_DISTANCE := 18.0
const LIGHT_ANGLE := 0.42

static var _ghost: StandardMaterial3D

var _reveal_left := 0.0
var _is_hidden := false


func is_hidden() -> bool:
	return _is_hidden


func _physics_process(delta: float) -> void:
	super(delta)
	_reveal_left -= delta
	_set_hidden(state != State.DEAD and _reveal_left <= 0.0 and not _is_exposed())


func _on_damaged(amount: float, by: Node3D) -> void:
	_reveal_left = HIT_REVEAL_SECONDS
	super(amount, by)


func _die() -> void:
	super()
	_set_hidden(false)


func _is_exposed() -> bool:
	if not is_instance_valid(_player):
		return false
	var to := global_position + Vector3.UP - _player.eye_position()
	var distance := to.length()
	if distance < REVEAL_DISTANCE:
		return true
	return (_player.flashlight.visible and distance < LIGHT_DISTANCE
			and (-_player.flashlight.global_basis.z).angle_to(to) < LIGHT_ANGLE)


func _set_hidden(value: bool) -> void:
	if value == _is_hidden:
		return
	_is_hidden = value
	if _ghost == null:
		_ghost = StandardMaterial3D.new()
		_ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ghost.albedo_color = Color(0.6, 0.7, 0.8, 0.1)
		_ghost.roughness = 0.2
	_body.mesh.material_override = _ghost if value else ZombieBody.material(is_blood)
	_body.mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if value else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
