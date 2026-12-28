class_name GunnerZombie
extends Zombie
## Còn nhớ cách bóp cò: đứng lại giơ súng, bắn một loạt rồi lại tiến tới. Bắn dở và chậm, nấp là tránh được.

const MIN_RANGE := 3.0
const MAX_RANGE := 20.0
## Thấy con mồi trong khoảng này thì đứng lại giữa hai loạt bắn, không lao vào.
const HOLD_RANGE := 9.0
const AIM_SECONDS := 0.9
const BURST := 3
const SHOT_INTERVAL := 0.22
const REST_SECONDS := 2.2
const ACCURACY := 0.5
## So với đòn đánh tay.
const SHOT_RATIO := 0.6
const NOISE := 35.0
const FLASH_SECONDS := 0.05

@export var weapon: WeaponData

var _is_aiming := false
var _shots_left := 0
var _shot_left := 0.0
var _rest_left := 1.0
var _flash_left := 0.0

var _aim_amount := 0.0
var _grip := Node3D.new()

@onready var _gun: MeshInstance3D = $Model/Gun
@onready var _flash: Node3D = $Model/Gun/Flash


func _ready() -> void:
	super()
	_gun.mesh = weapon.mesh
	_gun.reparent(_body)
	_body.attach(_grip, "hand.R")
	_hold_gun()


func is_aiming() -> bool:
	return _is_aiming


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	_flash_left -= delta
	_flash.visible = _flash_left > 0.0
	if _is_aiming:
		_aim(delta)
		return
	super(delta)
	_rest_left -= delta
	if _rest_left <= 0.0 and _windup_left <= 0.0 and not _is_grabbing and _shoved_left <= 0.0 and _has_shot():
		_is_aiming = true
		_shots_left = BURST
		_shot_left = AIM_SECONDS


func _has_shot() -> bool:
	if state != State.CHASE or is_dazed() or not is_instance_valid(_target) or not _target.is_inside_tree():
		return false
	var distance := global_position.distance_to(_target.global_position)
	return distance >= MIN_RANGE and distance <= MAX_RANGE and _sees(_target)


func _next_direction(delta: float) -> Vector3:
	if _has_shot() and global_position.distance_to(_target.global_position) < HOLD_RANGE:
		return Vector3.ZERO
	return super(delta)


func _aim(delta: float) -> void:
	# Con mồi nấp, áp sát, hoặc bị lóa mắt thì thôi bắn.
	if _shots_left <= 0 or not _has_shot():
		_is_aiming = false
		_rest_left = REST_SECONDS
		return
	_turn_toward(_target.global_position - global_position, delta)
	_move(Vector3.ZERO, delta)
	_animate(delta)
	_shot_left -= delta
	if _shot_left <= 0.0:
		_shot_left = SHOT_INTERVAL
		_shots_left -= 1
		_shoot()


func _shoot() -> void:
	_flash_left = FLASH_SECONDS
	var muzzle := _flash.global_position
	Sfx.play_at(self, Sfx.shot_id(weapon), muzzle, 3.0, 0.05, 110.0)
	get_tree().call_group(GROUP, "hear_noise", global_position, NOISE)
	var distance := global_position.distance_to(_target.global_position)
	var speed := (_target as CharacterBody3D).velocity.length()
	var chance := ACCURACY * clampf(1.2 - distance / 25.0, 0.2, 1.0) * (0.55 if speed > 4.0 else 1.0)
	var chest := _target.global_position + Vector3.UP * PREY_CHEST_HEIGHT
	var is_hit := randf() <= chance
	if not is_hit:
		chest += Vector3(randf_range(-0.8, 0.8), randf_range(-0.2, 0.9), randf_range(-0.8, 0.8))
	Effects.tracer(_world(), muzzle, chest)
	if is_hit:
		_hurt_prey(_target, _shot_damage())


## Mạnh theo giai đoạn cùng với đòn tay.
func _shot_damage() -> float:
	return player_damage * SHOT_RATIO


func _animate(delta: float) -> void:
	super(delta)
	_aim_amount = move_toward(_aim_amount, 1.0 if _is_aiming else 0.0, delta * 4.0)
	_body.set_aim(_aim_amount)
	_hold_gun()


# Súng nằm trong tay phải; nòng chúc xuống khi đi, ngang ra trước khi ngắm, không xoay lắc theo cổ tay.
func _hold_gun() -> void:
	_gun.global_position = _grip.global_position
	_gun.rotation = Vector3(lerpf(-0.75, 0.0, _aim_amount), PI, 0.0)
	_gun.position += _gun.basis * Vector3(0.0, 0.03, -0.04)


func _die() -> void:
	super()
	_flash.hide()
	_gun.hide()
