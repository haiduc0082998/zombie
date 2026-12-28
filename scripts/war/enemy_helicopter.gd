class_name EnemyHelicopter
extends WarMachine
## Trực thăng địch: bay vòng quanh người chơi, xả súng máy và rốc két, hết giờ thì bỏ đi. Vào nhà là tránh được.
## Nó chỉ biết chỗ thấy người chơi lần cuối; trúng đạn nặng thì tăng tốc đổi hướng bay.
## Bản boss (is_boss) do zombie lái, canh căn cứ quân sự, không bao giờ bỏ đi và biết bổ nhào xả rốc két.

const HEIGHT := 20.0
const CLEARANCE := 9.0
const ORBIT_RADIUS := 27.0
const SPEED := 16.0
const LEAVE_DISTANCE := 230.0
const BURST_SHOTS := 12
const SHOT_INTERVAL := 0.09
const FALL_SPEED := 13.0
## Mất dấu lâu thì lượn sang chỗ khác tìm, đoán lệch chừng này mét.
const HUNT_SECONDS := 10.0
const HUNT_ERROR := 18.0
const FORGET_SECONDS := 18.0
const EVADE_DAMAGE := 60.0
const EVADE_SECONDS := 2.5
const EVADE_SPEED := 1.5
## Boss: lâu lâu bay thẳng qua đầu người chơi thay vì lượn vòng.
const DIVE_SECONDS := 5.0
const DIVE_REST := 13.0
const DIVE_OVERSHOOT := 32.0

## Bỏ đi sau chừng này giây (chỉ với trực thăng thường).
var stay_seconds := 70.0
## Boss: canh quanh chỗ này, không đuổi xa hơn `leash`.
var home := Vector3.ZERO
var leash := 110.0

var _side := 1.0 if randf() < 0.5 else -1.0
var _evade_left := 0.0
var _dive_left := 0.0
var _dive_rest := DIVE_REST
var _dive_goal := Vector3.ZERO
var _velocity := Vector3.ZERO
var _shots_left := 0
var _burst_left := 5.0
var _shot_left := 0.0
var _rocket_left := 9.0
var _rockets := 0
var _is_falling := false
var _look_left := 0.0
var _floor_height := 0.0
var _model: Node3D
var _rotor: Node3D
var _tail_rotor: Node3D


func _init() -> void:
	display_name = "Trực thăng địch"
	max_health = 900.0
	armor = 100.0
	soft_ratio = 0.4
	sight_range = 85.0
	girth = 2.0
	hull_size = Vector3(2.4, 2.4, 8.0)
	hull_center = Vector3(0, 1.4, 0.8)
	loot = [["mcx", 1], ["ammo_300blk", 120], ["at4", 1], ["grenade_frag", 4], ["medkit", 2], ["military_pack", 1], ["energy_drink", 2]]


## Bản do zombie lái ở căn cứ.
func make_boss(at: Vector3) -> void:
	is_boss = true
	home = at
	display_name = "Trực thăng chiến đấu (zombie lái)"
	max_health = 2200.0
	sight_range = 60.0
	loot = [["m82", 1], ["ammo_50bmg", 30], ["at4", 2], ["grenade_flash", 4], ["medkit", 3], ["assault_rig", 1], ["tactical_gloves", 1], ["energy_drink", 4]]


func _build() -> void:
	_model = Node3D.new()
	add_child(_model)
	_add_part(_model, "heli_body", Vector3.ZERO)
	_rotor = _add_part(_model, "heli_rotor", Vector3(0, 2.95, 0.2))
	_tail_rotor = _add_part(_model, "heli_tail_rotor", Vector3(0.2, 2.5, 6.6))
	if is_boss:
		_add_zombie_crew(_model, Vector3(0, 0.35, -2.0))
	_sound = Sfx.loop_on(self, "helicopter", 6.0, 150.0)
	_sound.unit_size = 14.0
	_sound.play()


func eye() -> Vector3:
	return global_position + Vector3.UP * 0.6 - global_basis.z * 3.0


func _act(delta: float) -> void:
	_rotor.rotation.y = fmod(_rotor.rotation.y + delta * 24.0, TAU)
	_tail_rotor.rotation.x = fmod(_tail_rotor.rotation.x + delta * 30.0, TAU)
	if _is_falling:
		return
	stay_seconds -= delta
	_evade_left -= delta
	_hunt()
	var center := _center()
	if not is_boss:
		is_awake = _sees
		if stay_seconds <= 0.0 or _player.stats.is_dead:
			_leave(delta)
			return
	else:
		_update_leash()
	var goal := _dive_goal if _is_diving(delta) else _orbit_goal(center)
	_fly_to(goal, delta, (_player.global_position if _sees else last_seen) if is_awake else goal)
	if _sees and is_awake:
		_attack(delta)
	else:
		_shots_left = 0


func _center() -> Vector3:
	return home if is_boss and not is_awake else last_seen


## Điểm kế tiếp trên vòng lượn, tính từ hướng đang đứng nên đổi chiều được ngay.
func _orbit_goal(center: Vector3) -> Vector3:
	var out := global_position - center
	var angle := atan2(out.z, out.x) + _side * 0.6
	return center + Vector3(cos(angle), 0.0, sin(angle)) * ORBIT_RADIUS


# Trực thăng thường được gọi tới nên biết khu vực; mất dấu lâu thì đoán lại, lệch vài chục mét.
func _hunt() -> void:
	if is_boss or _lost_seconds < HUNT_SECONDS:
		return
	var is_first := last_seen == Vector3.ZERO
	last_seen = _player.global_position
	if not is_first:
		last_seen += Vector3(randf_range(-HUNT_ERROR, HUNT_ERROR), 0.0, randf_range(-HUNT_ERROR, HUNT_ERROR))
	_lost_seconds = 0.0


func _is_diving(delta: float) -> bool:
	if not is_boss:
		return false
	_dive_left -= delta
	_dive_rest -= delta
	if _dive_left <= 0.0 and _dive_rest <= 0.0 and _sees and is_awake:
		var to := _player.global_position - global_position
		to.y = 0.0
		_dive_goal = _player.global_position + to.normalized() * DIVE_OVERSHOOT
		_dive_left = DIVE_SECONDS
		_dive_rest = DIVE_REST
		_burst_left = 0.0
		_rocket_left = minf(_rocket_left, 1.0)
	return _dive_left > 0.0 and Vector2(global_position.x - _dive_goal.x, global_position.z - _dive_goal.z).length() > 4.0


func _on_damaged(amount: float, by: Node3D) -> void:
	super(amount, by)
	if amount >= EVADE_DAMAGE and _evade_left <= 0.0:
		_evade_left = EVADE_SECONDS
		_side = -_side
		_dive_left = 0.0


func _update_leash() -> void:
	if _sees:
		is_awake = true
	if is_awake and (_lost_seconds > FORGET_SECONDS or _player.global_position.distance_to(home) > leash):
		is_awake = false


func _leave(delta: float) -> void:
	is_awake = false
	var away := global_position - _player.global_position
	away.y = 0.0
	_fly_to(global_position + away.normalized() * 60.0, delta, global_position + away)
	if away.length() > LEAVE_DISTANCE:
		queue_free()


func _fly_to(goal: Vector3, delta: float, look: Vector3) -> void:
	_look_left -= delta
	if _look_left <= 0.0:
		_look_left = 0.2
		_floor_height = maxf(_height_at(global_position), _height_at(global_position + _velocity * 1.4))
	goal.y = maxf(HEIGHT, _floor_height + CLEARANCE)
	var wanted := (goal - global_position).limit_length(SPEED * (EVADE_SPEED if _evade_left > 0.0 else 1.0))
	_velocity = _velocity.lerp(wanted, 1.0 - exp(-1.4 * delta))
	global_position += _velocity * delta
	var to := look - global_position
	if Vector2(to.x, to.z).length() > 1.0:
		rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-2.0 * delta))
	# Chúi mũi và nghiêng theo hướng bay.
	var local := global_basis.inverse() * _velocity
	_model.rotation = _model.rotation.lerp(Vector3(local.z * 0.015, 0.0, -local.x * 0.02), 1.0 - exp(-3.0 * delta))


# Nóc nhà cao nhất dưới một điểm.
func _height_at(point: Vector3) -> float:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			Vector3(point.x, 120.0, point.z), Vector3(point.x, -1.0, point.z), WORLD_MASK))
	return hit.position.y if hit else 0.0


func _attack(delta: float) -> void:
	_burst_left -= delta
	_shot_left -= delta
	_rocket_left -= delta
	if _burst_left <= 0.0:
		_burst_left = randf_range(3.0, 4.5) if is_boss else randf_range(4.0, 6.0)
		_shots_left = BURST_SHOTS
	if _shots_left > 0 and _shot_left <= 0.0:
		_shot_left = SHOT_INTERVAL
		_shots_left -= 1
		if _shots_left % 3 == 0:
			Sfx.play_at(self, "shot_rifle", eye(), 6.0, 0.05, 160.0)
		_fire_bullet(eye(), 5.0, 0.3)
	if _rocket_left <= 0.0:
		_rockets = 2 if _rockets <= 0 else _rockets
		_launch_rocket()
		_rockets -= 1
		_rocket_left = 0.5 if _rockets > 0 else (randf_range(8.0, 11.0) if is_boss else randf_range(12.0, 16.0))


# Nhắm vào chỗ người chơi đang đứng, nên chạy ngang là tránh được.
func _launch_rocket() -> void:
	var from := global_transform * Vector3(1.7 if _rockets % 2 else -1.7, 1.05, -0.3)
	var goal := _player.global_position + Vector3(randf_range(-2.5, 2.5), 0.2, randf_range(-2.5, 2.5))
	Sfx.play_at(self, "rocket_launch", from, 4.0, 0.08, 160.0)
	var rocket := Rocket.launch(get_parent(), from, goal - from, self)
	rocket.speed = 32.0
	rocket.radius = 4.0
	rocket.damage = 170.0
	rocket.wall_damage = 400.0


# Mất lái, xoay tròn rơi xuống rồi nổ.
func _on_destroyed() -> void:
	_is_falling = true
	Effects.explosion(get_parent(), global_position + hull_center, 3.0)
	Sfx.play_at(self, "explosion", global_position, 6.0, 0.08, 200.0)
	Effects.plume(self, Color(0.12, 0.11, 0.1, 0.7), 0.6, 1.4, 1.6, 24, 1.0).position = hull_center
	var bottom := _height_at(global_position)
	var seconds := maxf((global_position.y - bottom) / FALL_SPEED, 0.2)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, "global_position:y", bottom, seconds).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(self, "rotation:y", rotation.y + TAU * seconds * 0.6, seconds)
	tween.tween_callback(become_wreck)
