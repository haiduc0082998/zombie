class_name Raider
extends CharacterBody3D
## Kẻ cướp: người sống sót thù địch, giữ địa bàn, bắn người chơi và zombie. Chết thì rơi vũ khí.
## Đánh theo nhóm: một tên cầm chân, tên khác vòng sườn; thay đạn hay bị thương thì nấp, mất dấu thì bắn áp chế và ném lựu đạn.

enum State { PATROL, COMBAT, SEARCH, DEAD }
## Việc đang làm trong lúc COMBAT.
enum Tactic { FIGHT, FLANK, COVER }

const GROUP := "raiders"
const WORLD_MASK := 1
const PERCEPTION_INTERVAL := 0.2
const EYE_HEIGHT := 1.6
const CHEST_HEIGHT := 1.1
## Người chơi ở xa hơn thì đứng im cho nhẹ máy.
const SLEEP_DISTANCE := 75.0
const ALERT_RADIUS := 25.0
const ZOMBIE_RANGE := 12.0
const MELEE_REACH := 1.7
const FLASH_SECONDS := 0.05
const MAX_SHOT_DAMAGE := 18.0
## Tìm chỗ nấp trong các vòng bán kính này quanh mình.
const COVER_RINGS: Array[float] = [3.0, 5.5, 8.0]
const COVER_SIDES := 8
const COVER_SECONDS := 3.5
## Vừa nấp xong thì phải đánh một lúc rồi mới nấp tiếp.
const COVER_REST := 7.0
const HURT_RATIO := 0.45
const BANDAGE_SECONDS := 2.5
const BANDAGE_HEALTH := 35.0
const FLANK_ANGLE := 1.25
const FLANK_SECONDS := 6.0
const SUPPRESS_SHOTS := 3
const SUPPRESS_INTERVAL := 0.28
const PROBE_RADIUS := 5.0
const PROBE_SECONDS := 1.4
const GRENADE := "res://resources/items/grenade_frag.tres"
const GRENADE_MIN := 7.0
const GRENADE_MAX := 18.0
## Ném sau khi người chơi nấp được chừng này giây.
const GRENADE_DELAY := 1.6
## Quả lựu đạn còn lăn thêm, nên nhắm ngắn lại.
const GRENADE_SHORT := 0.78

@export var weapon: WeaponData
@export var ammo_dropped := 12
@export var max_health := 110.0
@export var shirt_color := Color(0.32, 0.27, 0.2)

@export_group("Di chuyển")
@export var walk_speed := 1.3
@export var run_speed := 3.4
@export var patrol_radius := 4.0
## Người cầm súng cố giữ khoảng cách này.
@export var preferred_distance := 10.0

@export_group("Chiến đấu")
@export var sight_range := 24.0
@export var sight_angle_degrees := 130.0
@export_range(0.0, 1.0) var accuracy := 0.6
## Súng trong tay kẻ cướp gây sát thương lên người chơi bằng tỉ lệ này.
@export var damage_scale := 0.4
@export var reaction_seconds := 0.8
@export var melee_damage := 20.0
@export var search_seconds := 8.0
@export_range(0.0, 1.0) var grenade_chance := 0.3

var state := State.PATROL
var tactic := Tactic.FIGHT
var has_grenade := false

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _health := 0.0
var _home: Vector3
var _player: Player
var _target: Node3D
var _perception_left := randf() * PERCEPTION_INTERVAL
var _wait_left := randf_range(1.0, 4.0)
var _fire_left := 0.0
var _burst_left := 3
var _rounds := 0
var _flash_left := 0.0
var _walk_phase := 0.0
var _recoil := 0.0
var _sees_target := false
var _dazed_left := 0.0
var _last_seen := Vector3.ZERO
var _last_velocity := Vector3.ZERO
var _lost_seconds := 0.0
var _was_player := false
var _cover_left := 0.0
var _cover_rest := 0.0
var _has_bandage := true
var _bandage_left := 0.0
var _flank_left := 0.0
var _flank_side := 0.0
var _suppress_left := 0
var _search_left := 0.0
var _search_center := Vector3.ZERO
var _gaze := Vector3.ZERO

@onready var _agent: NavigationAgent3D = $Agent
@onready var _model: Node3D = $Model
@onready var _gun: MeshInstance3D = $Model/ArmRight/Gun
@onready var _flash: Node3D = $Model/ArmRight/Flash


func _ready() -> void:
	add_to_group(GROUP)
	_health = max_health
	_home = global_position
	_agent.target_position = global_position
	_player = get_tree().get_first_node_in_group("player")
	$Damageable.damaged.connect(_on_damaged)
	weapon = weapon.make_instance()
	_rounds = weapon.magazine_size
	has_grenade = randf() < grenade_chance
	_gun.mesh = weapon.mesh
	CharacterLook.apply(_model, [scene_file_path], Color(0.72, 0.54, 0.42), shirt_color, Color(0.12, 0.12, 0.13))


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	if (state == State.PATROL and is_instance_valid(_player)
			and global_position.distance_to(_player.global_position) > SLEEP_DISTANCE):
		return
	if not is_instance_valid(_target) or not _target.is_inside_tree():
		_target = null
	if _dazed_left > 0.0:
		_dazed_left -= delta
		_animate(delta)
		_model.rotation.z = sin(_dazed_left * 7.0) * 0.06 if _dazed_left > 0.0 else 0.0
		return
	_perception_left -= delta
	if _perception_left <= 0.0:
		_perception_left = PERCEPTION_INTERVAL
		_perceive()
	_fire_left -= delta
	if state == State.COMBAT and _sees_target and _target:
		_turn_toward(_target.global_position - global_position, delta)
		_attack()
	elif state == State.COMBAT and tactic == Tactic.COVER:
		_hide(delta)
	elif state == State.SEARCH:
		_lost_seconds += delta
		if _suppress_left > 0:
			_suppress(delta)
		elif has_grenade and _was_player and _lost_seconds > GRENADE_DELAY:
			_throw_grenade()
	_cover_left -= delta
	_cover_rest -= delta
	_flank_left -= delta
	_move(delta)
	_animate(delta)


## Nghe tiếng động, hoặc đồng bọn báo động.
func hear_noise(origin: Vector3, radius: float) -> void:
	if state in [State.PATROL, State.SEARCH] and global_position.distance_to(origin) <= radius:
		_investigate(origin)


## Lóa mắt hoặc sặc khói: không thấy, không bắn được.
func daze(seconds: float) -> void:
	if state == State.DEAD:
		return
	_dazed_left = maxf(_dazed_left, seconds)
	velocity = Vector3.ZERO
	_sees_target = false


func save_state() -> Variant:
	return SaveGame.GONE if state == State.DEAD else null


func load_state(_state: Variant) -> void:
	pass


func take_damage(amount: float, by: Node3D) -> void:
	($Damageable as Damageable).apply_damage(amount, by)


# --- Phát hiện ---

func _perceive() -> void:
	var seen := _find_target()
	_sees_target = seen != null
	if seen:
		if state != State.COMBAT or seen != _target:
			_fire_left = reaction_seconds
		if state != State.COMBAT:
			_take_role(seen)
			if seen is Player:
				_player.notified.emit("Kẻ cướp phát hiện ra bạn!")
			get_tree().call_group(GROUP, "hear_noise", seen.global_position, ALERT_RADIUS)
		_target = seen
		_last_seen = seen.global_position
		_last_velocity = (seen as CharacterBody3D).velocity * Vector3(1, 0, 1)
		_was_player = seen is Player
		_lost_seconds = 0.0
		state = State.COMBAT
		if tactic == Tactic.COVER and _cover_left <= 0.0:
			tactic = Tactic.FIGHT
		if tactic != Tactic.COVER:
			_choose_position()
	elif state == State.COMBAT and not _is_busy_unseen():
		tactic = Tactic.FIGHT
		if _target == null:
			_investigate(global_position)
			return
		_suppress_left = 0 if weapon.is_melee else SUPPRESS_SHOTS
		_fire_left = SUPPRESS_INTERVAL
		_investigate(_last_seen + _last_velocity.limit_length(3.0))


## Không thấy mục tiêu nhưng là do cố ý: đang nấp hoặc đang vòng sườn.
func _is_busy_unseen() -> bool:
	if _target == null:
		return false
	return (tactic == Tactic.COVER and _cover_left > 0.0) or (tactic == Tactic.FLANK and _flank_left > 0.0 and not _agent.is_navigation_finished())


## Tên vào trận đầu tiên cầm chân; những tên sau lần lượt vòng trái, vòng phải.
func _take_role(prey: Node3D) -> void:
	tactic = Tactic.FIGHT
	if weapon.is_melee:
		return
	var comrades := 0
	for other: Raider in get_tree().get_nodes_in_group(GROUP):
		if (other != self and other.state == State.COMBAT and other._target == prey
				and global_position.distance_to(other.global_position) <= ALERT_RADIUS):
			comrades += 1
	if comrades % 3 == 0:
		return
	tactic = Tactic.FLANK
	_flank_side = 1.0 if comrades % 3 == 1 else -1.0
	_flank_left = FLANK_SECONDS
	var away := global_position - prey.global_position
	away.y = 0.0
	var spot := prey.global_position + away.normalized().rotated(Vector3.UP, FLANK_ANGLE * _flank_side) * preferred_distance
	var place := _on_map(spot)
	if place.distance_to(spot) > 3.0:
		tactic = Tactic.FIGHT
		return
	_agent.target_position = place


func _find_target() -> Node3D:
	var best: Node3D = null
	var best_distance := INF
	if is_instance_valid(_player) and _player.stats.is_target() and _sees(_player, sight_range):
		best = _player
		best_distance = global_position.distance_to(_player.global_position)
	for zombie: Node3D in get_tree().get_nodes_in_group("zombies"):
		var distance := global_position.distance_to(zombie.global_position)
		if distance < best_distance and distance < ZOMBIE_RANGE and _sees(zombie, ZOMBIE_RANGE):
			best = zombie
			best_distance = distance
	return best


func _sees(body: Node3D, reach: float) -> bool:
	var to := body.global_position - global_position
	if to.length() > reach:
		return false
	if state != State.COMBAT and to.length() > 2.0:
		to.y = 0.0
		if (-global_basis.z).angle_to(to) > deg_to_rad(sight_angle_degrees / 2.0):
			return false
	return _is_clear(body)


func _is_clear(body: Node3D) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			global_position + Vector3.UP * EYE_HEIGHT, body.global_position + Vector3.UP * CHEST_HEIGHT, WORLD_MASK)).is_empty()


func _investigate(point: Vector3) -> void:
	state = State.SEARCH
	_search_left = search_seconds
	_search_center = point
	_wait_left = PROBE_SECONDS
	_gaze = Vector3.ZERO
	_agent.target_position = point


## Ngó quanh rồi đi xem thêm vài chỗ gần nơi mất dấu; hết giờ thì về địa bàn.
func _look_around(delta: float) -> void:
	_search_left -= delta
	if _search_left <= 0.0:
		_pick_patrol_point()
		return
	if _gaze == Vector3.ZERO:
		_gaze = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	_turn_toward(_gaze, delta * 0.4)
	_wait_left -= delta
	if _wait_left > 0.0:
		return
	_wait_left = PROBE_SECONDS
	_gaze = Vector3.ZERO
	var offset := Vector2.from_angle(randf() * TAU) * randf_range(2.0, PROBE_RADIUS)
	_agent.target_position = _on_map(_search_center + Vector3(offset.x, 0.0, offset.y))


# --- Chiến đấu ---

func _choose_position() -> void:
	if tactic == Tactic.FLANK:
		if _flank_left > 0.0 and not _agent.is_navigation_finished():
			return
		tactic = Tactic.FIGHT
	var to := _target.global_position - global_position
	var distance := to.length()
	if weapon.is_melee:
		_agent.target_position = _target.global_position
	elif distance > preferred_distance * 1.3:
		_agent.target_position = _target.global_position
	elif distance < preferred_distance * 0.4:
		_agent.target_position = _on_map(global_position - to.normalized() * 4.0)
	elif _agent.is_navigation_finished() or distance < preferred_distance * 1.3 and _agent.target_position.distance_to(_target.global_position) < 1.0:
		# Dạt sang bên cho khó bắn trúng.
		var side := to.normalized().cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
		_agent.target_position = _on_map(global_position + side * randf_range(1.5, 3.5))


## Chạy tới chỗ khuất gần nhất. Trả về false nếu quanh đây trống trải hoặc vừa mới nấp.
func take_cover() -> bool:
	if weapon.is_melee or _cover_rest > 0.0 or _target == null:
		return false
	var spot := _find_cover(_target.global_position + Vector3.UP * EYE_HEIGHT)
	if not spot.is_finite():
		return false
	tactic = Tactic.COVER
	_cover_left = COVER_SECONDS
	_cover_rest = COVER_SECONDS + COVER_REST
	_bandage_left = 0.0
	_agent.target_position = spot
	return true


## Vector3.INF nếu không có chỗ nào khuất tầm mắt `threat`.
func _find_cover(threat: Vector3) -> Vector3:
	var best := Vector3.INF
	var best_cost := INF
	var space := get_world_3d().direct_space_state
	for ring in COVER_RINGS:
		for i in COVER_SIDES:
			var sample := global_position + Vector3.FORWARD.rotated(Vector3.UP, i * TAU / COVER_SIDES + ring) * ring
			var spot := _on_map(sample)
			if spot.distance_to(sample) > 1.5 or spot.distance_to(threat) < 5.0:
				continue
			var cost := ring + absf(spot.distance_to(threat) - preferred_distance) * 0.3
			if cost >= best_cost:
				continue
			if not space.intersect_ray(PhysicsRayQueryParameters3D.create(threat, spot + Vector3.UP * CHEST_HEIGHT, WORLD_MASK)).is_empty():
				best = spot
				best_cost = cost
	return best


# Đang khuất: băng bó một lần nếu bị thương, rồi ngoi ra chỗ thấy mục tiêu lần cuối.
func _hide(delta: float) -> void:
	if not _agent.is_navigation_finished():
		return
	_turn_toward(_last_seen - global_position, delta)
	if _bandage_left > 0.0:
		_bandage_left -= delta
		if _bandage_left <= 0.0:
			_health = minf(_health + BANDAGE_HEALTH, max_health)
	elif _has_bandage and _health < max_health * HURT_RATIO:
		_has_bandage = false
		_bandage_left = BANDAGE_SECONDS
		_cover_left = maxf(_cover_left, BANDAGE_SECONDS + 0.3)


# Bắn cầm chừng vào chỗ mục tiêu vừa khuất. Không trúng ai, chỉ để ghìm đầu và cho biết hắn ở đâu.
func _suppress(delta: float) -> void:
	_turn_toward(_last_seen - global_position, delta)
	if _fire_left > 0.0:
		return
	if _rounds <= 0:
		_suppress_left = 0
		return
	_suppress_left -= 1
	_fire_left = SUPPRESS_INTERVAL
	_fire_effects(_last_seen + Vector3(randf_range(-0.7, 0.7), randf_range(0.5, 1.5), randf_range(-0.7, 0.7)))


# Người chơi nấp kỹ thì ném lựu đạn vào, mỗi tên một quả; có báo để kịp chạy.
func _throw_grenade() -> void:
	var to := _last_seen - global_position
	var distance := to.length()
	if distance < GRENADE_MIN or distance > GRENADE_MAX:
		return
	var eye := global_position + Vector3.UP * EYE_HEIGHT
	# Bay vồng: phải trống từ trên đầu mình tới điểm cao nhất.
	var top := eye + to / 2.0 + Vector3.UP * 2.0
	if not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, top, WORLD_MASK)).is_empty():
		return
	for other: Raider in get_tree().get_nodes_in_group(GROUP):
		if other != self and other.global_position.distance_to(_last_seen) < GRENADE_MIN:
			return
	has_grenade = false
	var grenade := ThrownGrenade.throw_from(self, Transform3D(Basis.looking_at(to.normalized()), eye), load(GRENADE), get_parent())
	to *= GRENADE_SHORT
	var seconds := distance * GRENADE_SHORT / 11.0
	grenade.linear_velocity = to / seconds + Vector3.UP * (_gravity * seconds / 2.0 - EYE_HEIGHT / seconds - to.y / seconds)
	_player.notified.emit("Kẻ cướp ném lựu đạn, chạy đi!")


func _on_map(point: Vector3) -> Vector3:
	return NavigationServer3D.map_get_closest_point(_agent.get_navigation_map(), point)


func _attack() -> void:
	if _fire_left > 0.0:
		return
	if weapon.is_melee:
		if global_position.distance_to(_target.global_position) <= MELEE_REACH:
			_fire_left = weapon.fire_interval + 0.3
			_recoil = 1.0
			_hurt(_target, melee_damage)
		return
	if _rounds <= 0:
		_rounds = weapon.magazine_size
		_fire_left = weapon.reload_time + 0.8
		take_cover()
		return
	_shoot()
	_burst_left -= 1
	_fire_left = maxf(weapon.fire_interval, 0.16)
	if _burst_left <= 0:
		_burst_left = randi_range(2, 4) if weapon.automatic else randi_range(1, 2)
		_fire_left = randf_range(0.9, 1.6)


func _shoot() -> void:
	var is_hit := randf() <= hit_chance(_target) and _is_clear(_target)
	var aim := _target.global_position + Vector3.UP * CHEST_HEIGHT
	_fire_effects(aim if is_hit else aim + Vector3(randf_range(-0.9, 0.9), randf_range(-0.3, 0.9), randf_range(-0.9, 0.9)))
	if not is_hit:
		return
	_hurt(_target, minf(weapon.damage * weapon.pellets * 0.6 if weapon.pellets > 1 else weapon.damage, 45.0))


func _fire_effects(at: Vector3) -> void:
	_rounds -= 1
	_recoil = 1.0
	_flash_left = FLASH_SECONDS
	Sfx.play_at(self, Sfx.shot_id(weapon), global_position + Vector3.UP * 1.4, 4.0, 0.05, 110.0)
	get_tree().call_group("zombies", "hear_noise", global_position, weapon.noise_radius)
	if get_parent() is Node3D:
		Effects.tracer(get_parent(), _flash.global_position, at)


## Càng xa và mục tiêu chạy càng nhanh thì càng khó trúng.
func hit_chance(target: Node3D) -> float:
	var distance := global_position.distance_to(target.global_position)
	var speed := (target as CharacterBody3D).velocity.length()
	return accuracy * clampf(1.15 - distance / 32.0, 0.15, 1.0) * (0.55 if speed > 4.0 else 1.0)


func _hurt(target: Node3D, amount: float) -> void:
	if target is Player:
		var damage := amount if weapon.is_melee else minf(amount * damage_scale, MAX_SHOT_DAMAGE)
		(target as Player).receive_hit(damage)
	else:
		Damageable.find_on(target).apply_damage(amount, self)


func _on_damaged(amount: float, by: Node3D) -> void:
	if state == State.DEAD:
		return
	_health -= amount
	if _health <= 0.0:
		_die()
	elif state != State.COMBAT and by:
		_investigate(by.global_position)
		get_tree().call_group(GROUP, "hear_noise", by.global_position, ALERT_RADIUS)
	elif state == State.COMBAT and by == _target and (_health < max_health * HURT_RATIO or randf() < 0.35):
		take_cover()


func _die() -> void:
	state = State.DEAD
	remove_from_group(GROUP)
	_flash.hide()
	_gun.hide()
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	weapon.rounds_loaded = _rounds
	Pickup.spawn(get_parent(), weapon, 1, global_position + global_basis.x * 0.5)
	if weapon.ammo and ammo_dropped > 0:
		Pickup.spawn(get_parent(), weapon.ammo, ammo_dropped, global_position - global_basis.x * 0.4)
	var tween := create_tween()
	tween.tween_property(_model, "rotation:x", PI / 2.0, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(_model, "position:y", 0.15, 0.45)
	tween.tween_interval(30.0)
	tween.tween_callback(queue_free)


# --- Đi lại ---

func _move(delta: float) -> void:
	var direction := Vector3.ZERO
	if NavigationServer3D.map_get_iteration_id(_agent.get_navigation_map()) > 0:
		if not _agent.is_navigation_finished():
			direction = _agent.get_next_path_position() - global_position
			direction.y = 0.0
			direction = direction.normalized()
		elif state == State.SEARCH:
			_look_around(delta)
		elif state == State.PATROL:
			_wait_left -= delta
			if _wait_left <= 0.0:
				_pick_patrol_point()
	if state == State.SEARCH and _suppress_left > 0:
		direction = Vector3.ZERO
	var speed := walk_speed if state == State.PATROL else run_speed
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	velocity.y = 0.0 if is_on_floor() else velocity.y - _gravity * delta
	if direction != Vector3.ZERO and not (state == State.COMBAT and _sees_target):
		_turn_toward(direction, delta)
	if direction != Vector3.ZERO or not is_on_floor():
		move_and_slide()
		Interactable.open_door_in_way(self)


func _pick_patrol_point() -> void:
	state = State.PATROL
	_wait_left = randf_range(2.0, 7.0)
	var offset := Vector2.from_angle(randf() * TAU) * randf_range(0.5, patrol_radius)
	_agent.target_position = _on_map(_home + Vector3(offset.x, 0.0, offset.y))


func _turn_toward(direction: Vector3, delta: float) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 1.0 - exp(-8.0 * delta))


func _animate(delta: float) -> void:
	_flash.visible = _flash_left > 0.0
	_flash_left -= delta
	_recoil = move_toward(_recoil, 0.0, delta * 5.0)
	var speed := Vector2(velocity.x, velocity.z).length()
	_walk_phase += speed * delta * 3.0
	var swing := sin(_walk_phase) * minf(speed * 0.3, 0.8)
	var weight := 1.0 - exp(-12.0 * delta)
	_model.position.y = -absf(sin(_walk_phase)) * 0.04 * minf(speed * 0.4, 1.0)
	$Model/LegLeft.rotation.x = swing
	$Model/LegRight.rotation.x = -swing
	# Giơ súng ngang vai khi đánh nhau, hạ xuống khi đi tuần.
	var ready := state == State.COMBAT
	var right := PI / 2.0 if ready else 0.75
	if weapon.is_melee:
		right = PI * 0.8 - _recoil * 1.6 if ready else swing
	else:
		right += _recoil * 0.15
	$Model/ArmRight.rotation.x = lerpf($Model/ArmRight.rotation.x, right, weight)
	var holds_gun := not weapon.is_melee
	$Model/ArmLeft.rotation.x = lerpf($Model/ArmLeft.rotation.x, right * 0.95 if holds_gun else -swing, weight)
	$Model/ArmLeft.rotation.y = lerpf($Model/ArmLeft.rotation.y, -0.55 if holds_gun else 0.0, weight)
