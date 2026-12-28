class_name ViewMotion
extends Node
## Chuyển động của camera và vũ khí trên tay: nhún khi đi, hạ súng khi chạy, khựng khi tiếp đất, tông vai vào cửa,
## chồm theo nhát đánh cận chiến.
## Chỉ đổi vị trí và độ nghiêng của camera, không đổi hướng nhìn nên không làm lệch đường đạn.

const STEPS_PER_METER := 2.2
const WALK_BOB := 0.022
const SPRINT_BOB := 0.045
const LAND_DIP := 0.09
# Lao tới rất ít vì camera chỉ cách mặt cửa khoảng 0,3 m; cảm giác va đập đến từ nghiêng và hạ người.
const RAM_LUNGE := Vector3(0.06, -0.08, -0.02)
## Cẳng tay trái chắn ngang trước ngực khi húc: lúc cất, lúc thủ thế, lúc chạm cửa.
const BRACE_HIDDEN := Vector3(0.05, -0.55, -0.2)
const BRACE_READY := Vector3(0.12, -0.14, -0.27)
const BRACE_IMPACT := Vector3(0.1, -0.1, -0.22)
## Tay đỡ trước miệng zombie khi giằng co, và lúc đẩy ra.
const GRAPPLE_HOLD := Vector3(0.12, -0.12, -0.3)
const GRAPPLE_PUSH := Vector3(0.1, -0.09, -0.42)
## Hạ đầu để chui lọt khung cửa sổ.
const CLIMB_CROUCH := 1.1
const KICK_LEAN := Vector3(-0.05, -0.05, 0.1)
const RAM_ROLL_DEGREES := 7.0
const STRIKE_LUNGE := Vector3(0.0, -0.03, -0.09)
const STRIKE_ROLL_DEGREES := 2.5

const TREMOR := 0.0022

var _phase := 0.0
var _bob := 0.0
var _sprint := 0.0
var _land := 0.0
var _ram := 0.0
var _breath_time := 0.0
var _was_on_floor := true
var _ram_tween: Tween
var _brace := 0.0
var _grapple := 0.0
var _push := 0.0
var _push_tween: Tween
var _shake_time := 0.0
## 1 = ngả ra sau lấy đà, âm = chồm theo cú đạp.
var _kick := 0.0
var _kick_tween: Tween
var _strike := 0.0
var _strike_side := 0.0
var _strike_tween: Tween

@onready var _player: Player = get_parent()
@onready var _camera: Camera3D = $"../Camera"
@onready var _brace_arm: Node3D = $"../Camera/BraceArm"
@onready var _leg: Node3D = $"../KickLeg"
@onready var _shin: Node3D = $"../KickLeg/Shin"
@onready var _rest: Vector3 = _camera.position


func _process(delta: float) -> void:
	var weapon := _player.weapon
	var speed := Vector2(_player.velocity.x, _player.velocity.z).length()
	var on_floor := _player.is_on_floor()
	if on_floor and not _was_on_floor:
		_land = 1.0
	_was_on_floor = on_floor

	var is_sprinting := _player.stats.is_sprinting and speed > 1.0
	var bob := 0.0
	if on_floor and speed > 0.3:
		bob = SPRINT_BOB if is_sprinting else WALK_BOB
	if weapon.is_aiming:
		bob *= 0.15
	var weight := 1.0 - exp(-10.0 * delta)
	_bob = lerpf(_bob, bob, weight)
	_land = lerpf(_land, 0.0, weight)
	var is_bracing := _player.is_charging_door() or _ram > 0.1 or _player.grapple.is_active() or _push > 0.1
	_brace = lerpf(_brace, 1.0 if is_bracing else 0.0, 1.0 - exp(-(18.0 if is_bracing else 7.0) * delta))
	_brace_arm.visible = _brace > 0.02
	_brace_arm.position = BRACE_HIDDEN.lerp(BRACE_READY, _brace).lerp(BRACE_IMPACT, _ram)
	_grapple = lerpf(_grapple, 1.0 if _player.grapple.is_active() else 0.0, 1.0 - exp(-14.0 * delta))
	_shake_time = fmod(_shake_time + delta * 23.0, TAU)
	# Zombie giật qua giật lại cánh tay.
	var shake := Vector3(sin(_shake_time), cos(_shake_time * 2.0) * 0.6, 0.0) * _grapple
	var hold := GRAPPLE_HOLD.lerp(GRAPPLE_PUSH, _push) + shake * 0.012
	_brace_arm.position = _brace_arm.position.lerp(hold, maxf(_grapple, _push))
	_brace_arm.rotation.z = shake.x * 0.05
	var lower_weapon := is_sprinting and not weapon.is_busy()
	_sprint = lerpf(_sprint, 1.0 if lower_weapon else 0.0, weight)
	_phase = fmod(_phase + speed * STEPS_PER_METER * delta, TAU)
	# Càng mệt thì thở càng gấp.
	var tired := 1.0 - _player.stats.stamina / SurvivalStats.MAX_VALUE
	_breath_time = fmod(_breath_time + delta * (1.5 + 4.0 * tired), TAU)

	# Mỗi chu kỳ là hai bước: người nhấp nhô hai lần, lắc sang hai bên một lần.
	var side := cos(_phase) * _bob
	var up := -absf(sin(_phase)) * _bob
	_camera.position = _rest + Vector3(side * 0.6, up - _land * LAND_DIP, 0.0) + RAM_LUNGE * _ram + STRIKE_LUNGE * _strike + KICK_LEAN * _kick + shake * 0.006 + Vector3.DOWN * CLIMB_CROUCH * _player.climber.crouch
	_camera.rotation.z = -side * 0.25 - deg_to_rad(RAM_ROLL_DEGREES) * _ram - deg_to_rad(STRIKE_ROLL_DEGREES) * _strike * _strike_side + deg_to_rad(3.0) * _kick + shake.x * 0.012

	# Tay vung theo bước khi chạy, tay phải và tay trái ngược nhịp.
	var pump := cos(_phase)
	weapon.run_amount = _sprint * (1.0 - _brace)
	weapon.run_swing = pump
	weapon.climb_progress = _player.climber.progress()

	var breath := 0.0 if weapon.is_aiming else sin(_breath_time) * lerpf(0.002, 0.009, tired)
	weapon.sway_position = (Vector3(side * 0.7, up * 0.8 + breath + _land * 0.03, 0.0)
			+ Vector3(-0.03 - pump * 0.025, -0.05 + pump * 0.035, 0.05 - pump * 0.06) * _sprint + Vector3(0.05, -0.16, 0.08) * _brace
			+ Vector3(0.03, -0.05, 0.03) * absf(_kick))
	# Tay run nhẹ khi thiếu ngủ.
	var tremor := _player.stats.tremor() * TREMOR
	weapon.sway_position += Vector3(sin(_shake_time), cos(_shake_time * 2.0), 0.0) * tremor
	weapon.sway_rotation = Vector3(-0.25 + pump * 0.16, 0.55 + pump * 0.1, 0.12) * _sprint


## Chồm người theo nhát đánh cận chiến.
func play_strike(delay: float, side: float) -> void:
	_strike_side = side
	if _strike_tween:
		_strike_tween.kill()
	_strike_tween = create_tween()
	# Ngả nhẹ ra sau lấy đà, chồm tới đúng lúc trúng.
	_strike_tween.tween_property(self, "_strike", -0.35, delay * 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_strike_tween.tween_property(self, "_strike", 1.0, 0.07)
	_strike_tween.tween_property(self, "_strike", 0.0, 0.25).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)


## Co gối lên, duỗi chân đúng lúc `windup` giây, ghì một nhịp rồi hạ xuống.
func play_kick(windup: float) -> void:
	if _kick_tween:
		_kick_tween.kill()
	_leg.visible = true
	_leg.rotation.x = 0.3
	_shin.rotation.x = -0.6
	const STRIKE := 0.08
	var raise := windup - STRIKE
	_kick_tween = create_tween()
	_kick_tween.tween_property(_leg, "rotation:x", deg_to_rad(118.0), raise).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_kick_tween.parallel().tween_property(_shin, "rotation:x", deg_to_rad(-105.0), raise)
	_kick_tween.parallel().tween_property(self, "_kick", 1.0, raise).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_kick_tween.tween_property(_leg, "rotation:x", deg_to_rad(97.0), STRIKE)
	_kick_tween.parallel().tween_property(_shin, "rotation:x", 0.0, STRIKE)
	_kick_tween.parallel().tween_property(self, "_kick", -0.5, STRIKE)
	_kick_tween.tween_interval(0.09)
	_kick_tween.tween_property(_shin, "rotation:x", deg_to_rad(-80.0), 0.14)
	_kick_tween.parallel().tween_property(_leg, "rotation:x", 0.2, 0.24).set_ease(Tween.EASE_IN)
	_kick_tween.parallel().tween_property(self, "_kick", 0.0, 0.24).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	_kick_tween.tween_callback(_leg.hide)


## Đẩy cánh tay ra một nhịp khi gạt zombie.
func play_push() -> void:
	if _push_tween:
		_push_tween.kill()
	_push_tween = create_tween()
	_push_tween.tween_property(self, "_push", 1.0, 0.05)
	_push_tween.tween_property(self, "_push", 0.0, 0.18).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)


## Dồn vai tới trước rồi bật lại.
func play_ram() -> void:
	if _ram_tween:
		_ram_tween.kill()
	_ram_tween = create_tween()
	_ram_tween.tween_property(self, "_ram", 1.0, 0.07).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_ram_tween.tween_property(self, "_ram", 0.0, 0.38).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
