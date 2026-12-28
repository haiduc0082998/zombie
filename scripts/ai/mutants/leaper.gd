class_name LeaperZombie
extends Zombie
## Thu mình lấy đà rồi nhảy vồ từ xa, qua được cả hàng rào. Nhảy hụt thì khựng lại một nhịp.

const MIN_RANGE := 3.5
const MAX_RANGE := 9.0
const CROUCH_SECONDS := 0.45
const JUMP_SPEED := 6.4
const REST_SECONDS := 4.0
const HIT_REACH := 1.4
const HIT_RATIO := 1.6
const PUSH := 5.0
const RECOVER_SECONDS := 0.5
## Kẹt trên không thì chừng này giây là thôi.
const MAX_AIR_SECONDS := 2.5

var _crouch_left := 0.0
var _air_seconds := 0.0
var _is_leaping := false
var _has_hit := false
var _leap := Vector3.ZERO
var _rest_left := 0.2


func is_leaping() -> bool:
	return _is_leaping


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	if _is_leaping:
		_fly(delta)
		return
	if _crouch_left > 0.0:
		_crouch(delta)
		return
	super(delta)
	_rest_left -= delta
	if (_rest_left > 0.0 or state != State.CHASE or _windup_left > 0.0 or _is_grabbing or _shoved_left > 0.0
			or is_dazed() or not is_on_floor() or not is_instance_valid(_target) or not _target.is_inside_tree()):
		return
	var distance := global_position.distance_to(_target.global_position)
	if distance >= MIN_RANGE and distance <= MAX_RANGE and _sees(_target):
		_crouch_left = CROUCH_SECONDS
		_body.play("Crouch_Idle", 1.5)
		Sfx.play_at(self, "attack", global_position + Vector3.UP, 2.0, 0.05, GROAN_REACH)


func daze(seconds: float) -> void:
	super(seconds)
	_crouch_left = 0.0


func _crouch(delta: float) -> void:
	_crouch_left -= delta
	if not is_instance_valid(_target) or not _target.is_inside_tree():
		_crouch_left = 0.0
		return
	_turn_toward(_target.global_position - global_position, delta)
	_move(Vector3.ZERO, delta)
	_body.advance(delta)
	if _crouch_left <= 0.0:
		# Bay đúng tới chỗ con mồi đang đứng: chạy sang bên là tránh được.
		var to := _target.global_position - global_position
		to.y = 0.0
		_leap = to / (2.0 * JUMP_SPEED / _gravity)
		velocity = _leap + Vector3.UP * JUMP_SPEED
		_is_leaping = true
		_body.play("Jump", 0.85, 0.2)
		_has_hit = false
		_air_seconds = 0.0


func _fly(delta: float) -> void:
	_air_seconds += delta
	velocity = Vector3(_leap.x, velocity.y - _gravity * delta, _leap.z)
	move_and_slide()
	_body.advance(delta)
	if not _has_hit and is_instance_valid(_target) and _target.is_inside_tree() and _can_reach(_target, HIT_REACH):
		_has_hit = true
		_hurt_prey(_target, player_damage * HIT_RATIO)
		_body.play("Attack_Double_Shove", 1.4, 0.25)
		if _target is Player:
			(_target as Player).velocity += _leap.normalized() * PUSH
		_leap = Vector3.ZERO
	if (is_on_floor() and _air_seconds > 0.1) or _air_seconds > MAX_AIR_SECONDS:
		_is_leaping = false
		_rest_left = REST_SECONDS
		_cooldown_left = RECOVER_SECONDS
