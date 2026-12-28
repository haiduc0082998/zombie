class_name Zombie
extends CharacterBody3D
## Zombie cơ bản: đi lang thang, phát hiện người chơi và thành viên cộng đồng, đuổi theo, phá vật cản.

enum State { WANDER, CHASE, SEARCH, DEAD }

const GROUP := "zombies"
const PERCEPTION_INTERVAL := 0.2
## Hướng đi được tính lại theo nhịp này thay vì mỗi khung vật lý, để nhiều zombie vẫn nhẹ máy.
const STEER_INTERVAL := 0.1
## Chỉ tìm đường lại khi mục tiêu dời quá khoảng này.
const REPATH_DISTANCE := 0.4
const PREY_EYE_HEIGHT := 1.6
const PREY_CHEST_HEIGHT := 1.1
## Con mồi khác phải gần hơn chừng này mét thì mới đổi mục tiêu.
const TARGET_STICKINESS := 2.0
const WORLD_MASK := 1
## Thời gian tay bổ xuống và ghì lại sau khi đánh.
const STRIKE_SECONDS := 0.3
## Khoảng cách khi đang ghì tay người chơi để cắn.
const GRAB_DISTANCE := 0.85
const SHOVE_SPEED := 4.5
const SHOVE_SECONDS := 1.3
## Đường vòng dài hơn đường thẳng chừng này thì con biết phá tường sẽ đập xuyên qua.
const DETOUR_RATIO := 2.0
const DETOUR_EXTRA := 4.0
const SMASH_LOOKAHEAD := 12.0
## Con đang lang thang ở xa hơn chừng này chỉ tính một trong FAR_STRIDE bước vật lý.
const FAR_DISTANCE := 26.0
const FAR_STRIDE := 3
const GROAN_REACH := 28.0

## Trời tối và thời tiết đổi các hệ số này, xem WorldClock.
static var sight_scale := 1.0
static var hearing_scale := 1.0
static var speed_scale := 1.0

@export var max_health := 100.0
@export var wander_speed := 0.8
@export var chase_speed := 3.0
@export var turn_speed := 6.0
@export var eye_height := 1.6
@export var chest_height := 1.1

@export_group("Ngoại hình")
@export var skin_color := Color(0.45, 0.55, 0.38)
@export var shirt_color := Color(0.36, 0.3, 0.3)
@export var pants_color := Color(0.2, 0.22, 0.27)
## Bò sát đất thay vì đi.
@export var is_crawling := false

@export_group("Đồ rơi")
@export var drops: Array[ItemData] = []
## Số lượng, cùng thứ tự với `drops`.
@export var drop_counts: PackedInt32Array = []
## Món hiếm, rơi thêm theo tỉ lệ.
@export var rare_drop: ItemData
@export_range(0.0, 1.0) var rare_chance := 0.0

@export_group("Phát hiện")
@export var sight_range := 14.0
@export var sight_angle_degrees := 110.0
## Trong khoảng này thì phát hiện cả khi người chơi ở sau lưng.
@export var close_range := 1.5
## Thời gian quanh quẩn ở chỗ cuối cùng thấy hoặc nghe trước khi bỏ cuộc.
@export var search_seconds := 6.0
@export var wander_radius := 4.0
## Khi thấy người chơi thì hét, gọi zombie trong bán kính này. 0 = không hét.
@export var scream_radius := 0.0
@export var scream_cooldown := 12.0

## Không rên, không gầm: chỉ biết khi nó đã tới sát.
@export var is_silent := false
## Tỉ lệ thời gian bị choáng thật sự phải chịu.
@export_range(0.0, 1.0) var daze_ratio := 1.0

@export_group("Tấn công")
@export var player_damage := 12.0
@export var obstacle_damage := 20.0
## Sức phá tường, kể cả gạch. 0 = không biết phá tường.
@export var wall_damage := 0.0
@export var attack_range := 1.2
@export var attack_windup := 0.45
@export var attack_cooldown := 0.8
## Tỉ lệ đòn đánh là chộp tay người chơi để cắn thay vì vồ. 0 = không cắn.
@export_range(0.0, 1.0) var bite_chance := 0.35
@export var bite_damage := 15.0

var state := State.WANDER

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _health := 0.0
var _home: Vector3
var _player: Player
## Con mồi đang đuổi: người chơi, Survivor hoặc Raider.
var _target: Node3D
var _perception_left := randf() * PERCEPTION_INTERVAL
var _wait_left := 0.0
var _windup_left := 0.0
var _cooldown_left := 0.0
var _attack_target: Node3D
var _attack_point := Vector3.ZERO
var _is_smashing := false
var _walk_phase := 0.0
var _model_rest: Vector3
var _model_rest_pitch := 0.0
var _strike_left := 0.0
var _is_bite := false
var _is_grabbing := false
var _shoved_left := 0.0
var _shove_velocity := Vector3.ZERO
## Tay vung chính của đòn này: -1 trái, 1 phải; đổi bên sau mỗi đòn.
var _strike_side := 1.0
var _scream_left := 0.0
var _dazed_left := 0.0
var _groan_left := randf_range(1.0, 14.0)
var _steer_left := 0.0
var _is_far := false
var _skipped_seconds := 0.0
## Bù quãng đường cho các bước bị bỏ, vì move_and_slide() luôn tính theo một bước.
var _stride := 1.0
var _steer_direction := Vector3.ZERO

@onready var _agent: NavigationAgent3D = $Agent
@onready var _model: Node3D = $Model
@onready var _arm_left: Node3D = $Model/ArmLeft
@onready var _arm_right: Node3D = $Model/ArmRight
@onready var _leg_left: Node3D = $Model/LegLeft
@onready var _leg_right: Node3D = $Model/LegRight


func _ready() -> void:
	add_to_group(GROUP)
	_health = max_health
	_home = global_position
	_model_rest = _model.position
	_model_rest_pitch = _model.rotation.x
	_agent.target_position = global_position
	_wait_left = randf_range(1.0, 4.0)
	_player = get_tree().get_first_node_in_group("player")
	$Damageable.damaged.connect(_on_damaged)
	CharacterLook.apply(_model, [scene_file_path], skin_color, shirt_color, pants_color, true)


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	_stride = 1.0
	if _is_far and state == State.WANDER:
		_skipped_seconds += delta
		if (Engine.get_physics_frames() + get_instance_id()) % FAR_STRIDE != 0:
			return
		_stride = _skipped_seconds / delta
		delta = _skipped_seconds
	_skipped_seconds = 0.0
	if not is_instance_valid(_target) or not _target.is_inside_tree():
		_target = null
	# Cửa, tường đang bị đánh có thể vừa bị cất đi cùng ô của nó.
	if not is_instance_valid(_attack_target) or not _attack_target.is_inside_tree():
		_attack_target = null
	if _is_grabbing or _shoved_left > 0.0:
		_struggle(delta)
		return
	if _dazed_left > 0.0:
		_dazed_left -= delta
		_windup_left = 0.0
		_move(Vector3.ZERO, delta)
		_animate(delta)
		# Lảo đảo tại chỗ.
		_model.rotation.z += sin(_dazed_left * 7.0) * 0.06
		return
	_cooldown_left -= delta
	_scream_left -= delta
	if not is_silent:
		_groan(delta)
	_perception_left -= delta
	if _perception_left <= 0.0:
		_perception_left = PERCEPTION_INTERVAL
		_perceive()

	var direction := Vector3.ZERO
	if _windup_left > 0.0:
		_windup_left -= delta
		if is_instance_valid(_attack_target):
			var aim := _attack_point if _attack_target is BreakableWalls else _attack_target.global_position
			_turn_toward(aim - global_position, delta)
		if _windup_left <= 0.0:
			_land_attack()
	elif state == State.CHASE and _can_reach(_target, attack_range):
		_start_attack(_target)
		_turn_toward(_target.global_position - global_position, delta)
	else:
		_steer_left -= delta
		if _steer_left <= 0.0:
			_steer_left = STEER_INTERVAL
			_steer_direction = _next_direction(STEER_INTERVAL)
		direction = _steer_direction
	_move(direction, delta)
	_animate(delta)


# Đang ghì người chơi thì áp sát; vừa bị gạt ra thì loạng choạng lùi lại.
func _struggle(delta: float) -> void:
	var push := Vector3.ZERO
	if _is_grabbing:
		if not is_instance_valid(_player) or _player.grapple.attacker != self:
			release_grab()
			return
		var to_player := _player.global_position - global_position
		to_player.y = 0.0
		_turn_toward(to_player, delta)
		push = to_player.normalized() * clampf((to_player.length() - GRAB_DISTANCE) * 8.0, -2.0, 2.0)
	else:
		_shoved_left -= delta
		_shove_velocity = _shove_velocity.move_toward(Vector3.ZERO, 7.0 * delta)
		push = _shove_velocity
	velocity = Vector3(push.x, 0.0 if is_on_floor() else velocity.y - _gravity * delta, push.z)
	move_and_slide()
	_animate(delta)


## Cắn xong hoặc bị buộc phải buông.
func release_grab() -> void:
	_is_grabbing = false
	_cooldown_left = attack_cooldown


## Bị người chơi gạt ra.
func shove_away(from: Vector3) -> void:
	release_grab()
	_shoved_left = SHOVE_SECONDS
	var away := global_position - from
	away.y = 0.0
	_shove_velocity = away.normalized() * SHOVE_SPEED


## Gọi qua group "zombies" khi có tiếng động.
func hear_noise(origin: Vector3, radius: float) -> void:
	# Đang đập tường thì tiếng ồn là do chính nó.
	if not _is_smashing and state in [State.WANDER, State.SEARCH] and global_position.distance_to(origin) <= radius * hearing_scale:
		_investigate(origin)


## Bị bầy kéo đi: tìm tới chỗ này dù không thấy, không nghe gì.
func join_horde(point: Vector3) -> void:
	if not _is_smashing and state in [State.WANDER, State.SEARCH]:
		_investigate(point)


## Lóa mắt hoặc sặc khói: đứng lảo đảo và quên con mồi.
func daze(seconds: float) -> void:
	if state == State.DEAD or _is_grabbing:
		return
	_dazed_left = maxf(_dazed_left, seconds * daze_ratio)
	_target = null
	_attack_target = null
	if state == State.CHASE:
		_investigate(global_position)


func is_dazed() -> bool:
	return _dazed_left > 0.0


## Dùng khi lưu game: con có sẵn trên bản đồ đã bị hạ thì không hiện lại.
func save_state() -> Variant:
	return SaveGame.GONE if state == State.DEAD else null


func load_state(_state: Variant) -> void:
	pass


## Con mồi đang bị đuổi; null nếu không đuổi ai.
func prey() -> Node3D:
	return _target if state == State.CHASE and is_instance_valid(_target) else null


func _perceive() -> void:
	_is_far = (is_instance_valid(_player)
			and global_position.distance_squared_to(_player.global_position) > FAR_DISTANCE * FAR_DISTANCE)
	var seen := _find_prey()
	if seen:
		_target = seen
		state = State.CHASE
		_go_to(_target.global_position)
		_scream()
	elif state == State.CHASE:
		_investigate(_target.global_position if _target else _agent.target_position)


## Con mồi gần nhất đang nhìn thấy: người chơi, thành viên cộng đồng hoặc kẻ cướp. null nếu không có.
func _find_prey() -> Node3D:
	var candidates: Array[Node3D] = []
	if is_instance_valid(_player):
		candidates.append(_player)
	candidates.append_array(get_tree().get_nodes_in_group(Community.MEMBERS))
	candidates.append_array(get_tree().get_nodes_in_group(Raider.GROUP))
	var best: Node3D = null
	var best_distance := INF
	for candidate in candidates:
		var distance := global_position.distance_to(candidate.global_position)
		if state == State.CHASE and candidate == _target:
			distance -= TARGET_STICKINESS
		if distance < best_distance and _sees(candidate):
			best = candidate
			best_distance = distance
	return best


func _is_prey(body: Node3D) -> bool:
	if body is Player:
		return not (body as Player).stats.is_dead
	if body is Raider:
		return (body as Raider).state != Raider.State.DEAD
	return body is Survivor and (body as Survivor).is_member()


func _sees(body: Node3D) -> bool:
	if not _is_prey(body):
		return false
	var to_body := body.global_position - global_position
	var distance := to_body.length()
	# Người cầm đèn pin sáng thì bóng tối hay sương không che được.
	var is_lit := body is Player and (body as Player).flashlight.visible
	if distance > sight_range * (1.0 if is_lit else sight_scale):
		return false
	# Khi đã đuổi thì không mất dấu chỉ vì con mồi vòng sang bên.
	if state != State.CHASE and distance > close_range:
		to_body.y = 0.0
		if (-global_basis.z).angle_to(to_body) > deg_to_rad(sight_angle_degrees / 2.0):
			return false
	return _is_clear(body, eye_height, PREY_EYE_HEIGHT)


func _is_clear(body: Node3D, own_height: float, body_height: float) -> bool:
	var from := global_position + Vector3.UP * own_height
	var to := body.global_position + Vector3.UP * body_height
	return get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(from, to, WORLD_MASK)).is_empty()


func _can_reach(body: Node3D, reach: float) -> bool:
	return (_is_prey(body) and global_position.distance_to(body.global_position) <= reach
			and _is_clear(body, chest_height, PREY_CHEST_HEIGHT))


func _groan(delta: float) -> void:
	_groan_left -= delta
	if _groan_left > 0.0:
		return
	_groan_left = randf_range(3.0, 6.5) if state == State.CHASE else randf_range(8.0, 20.0)
	Sfx.play_at(self, "groan_%d" % (get_instance_id() % 3), global_position + Vector3.UP * eye_height, 0.0, 0.12, GROAN_REACH)


func _scream() -> void:
	if scream_radius <= 0.0 or _scream_left > 0.0:
		return
	_scream_left = scream_cooldown
	Sfx.play_at(self, "scream", global_position + Vector3.UP * eye_height, 4.0, 0.06, 70.0)
	get_tree().call_group(GROUP, "hear_noise", _target.global_position, scream_radius)
	_player.notified.emit("Có con vừa hét gọi bầy!")


func _investigate(point: Vector3) -> void:
	state = State.SEARCH
	_wait_left = search_seconds
	_go_to(point)


func _go_to(point: Vector3) -> void:
	if _agent.target_position.distance_to(point) > REPATH_DISTANCE:
		_agent.target_position = point
		_steer_left = 0.0


## Hướng đi tới điểm kế tiếp trên đường; Vector3.ZERO nếu đứng yên.
func _next_direction(delta: float) -> Vector3:
	if NavigationServer3D.map_get_iteration_id(_agent.get_navigation_map()) == 0:
		return Vector3.ZERO
	var through := _smash_direction() if wall_damage > 0.0 and state != State.WANDER else Vector3.ZERO
	_is_smashing = through != Vector3.ZERO
	if _is_smashing:
		return through
	if _agent.is_navigation_finished():
		_wait_left -= delta
		if _wait_left <= 0.0:
			_pick_wander_point()
		return Vector3.ZERO
	var direction := _agent.get_next_path_position() - global_position
	direction.y = 0.0
	return direction.normalized()


## Hướng thẳng tới đích nếu chỉ có tường phá được chắn giữa và đi vòng quá xa; Vector3.ZERO nếu nên đi vòng.
func _smash_direction() -> Vector3:
	var goal := _agent.target_position
	var straight := goal - global_position
	if absf(straight.y) > 1.5:
		return Vector3.ZERO
	straight.y = 0.0
	var distance := straight.length()
	if distance < 1.0 or distance > SMASH_LOOKAHEAD:
		return Vector3.ZERO
	var path := _agent.get_current_navigation_path()
	var length := 0.0
	var from := global_position
	for i in range(_agent.get_current_navigation_path_index(), path.size()):
		length += from.distance_to(path[i])
		from = path[i]
	var is_reachable := not path.is_empty() and path[-1].distance_to(goal) < 1.0
	if is_reachable and length < distance * DETOUR_RATIO + DETOUR_EXTRA:
		return Vector3.ZERO
	var eye := global_position + Vector3.UP * chest_height
	var hit := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(eye, eye + straight, WORLD_MASK))
	# Đã đập thủng thì tia không trúng gì nữa: cứ đi thẳng qua lỗ.
	if hit and not hit.collider is BreakableWalls:
		return Vector3.ZERO
	return straight / distance


func _pick_wander_point() -> void:
	if state == State.SEARCH:
		state = State.WANDER
		_home = global_position
	_wait_left = randf_range(2.0, 6.0)
	var offset := Vector2.from_angle(randf() * TAU) * randf_range(1.0, wander_radius)
	_go_to(_home + Vector3(offset.x, 0.0, offset.y))


func _move(direction: Vector3, delta: float) -> void:
	if direction == Vector3.ZERO and is_on_floor():
		velocity = Vector3.ZERO
		return
	var speed := wander_speed if state == State.WANDER else chase_speed * speed_scale
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	velocity.y = 0.0 if is_on_floor() else velocity.y - _gravity * delta
	if direction != Vector3.ZERO:
		_turn_toward(direction, delta)
	velocity *= _stride
	move_and_slide()
	velocity /= _stride
	if direction != Vector3.ZERO and state != State.WANDER:
		_attack_blocking_obstacle(direction)


func _turn_toward(direction: Vector3, delta: float) -> void:
	var angle := atan2(-direction.x, -direction.z)
	rotation.y = lerp_angle(rotation.y, angle, 1.0 - exp(-turn_speed * delta))


## Đang đi mà bị vật phá được (như cửa) chắn ngay trước mặt thì đập nó.
func _attack_blocking_obstacle(direction: Vector3) -> void:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var body := hit.get_collider() as Node3D
		if body is Zombie or hit.get_normal().dot(direction) > -0.6:
			continue
		if body is BreakableWalls:
			# Đâm thẳng vào tường nghĩa là đường đi tưởng ở đó không có gì; sượt qua thì bỏ qua.
			if not _is_smashing and (wall_damage <= 0.0 or hit.get_normal().dot(direction) > -0.9):
				continue
			_attack_point = (body as BreakableWalls).best_target(hit.get_position(), global_position.y)
		if Damageable.find_on(body):
			_start_attack(body)
			return


func _start_attack(target: Node3D) -> void:
	if _cooldown_left > 0.0:
		return
	_attack_target = target
	Sfx.play_at(self, "attack", global_position + Vector3.UP * eye_height, -2.0, 0.12, GROAN_REACH)
	_windup_left = attack_windup
	_is_bite = target is Player and randf() < bite_chance
	_strike_side = -_strike_side
	_cooldown_left = attack_windup + attack_cooldown


func _land_attack() -> void:
	if (_is_bite and is_instance_valid(_attack_target) and _can_reach(_attack_target, attack_range + 0.3)
			and _player.grapple.try_start(self)):
		_is_grabbing = true
		return
	_strike_left = STRIKE_SECONDS
	if not is_instance_valid(_attack_target):
		return
	if _attack_target is Player or _attack_target is Survivor or _attack_target is Raider:
		if _can_reach(_attack_target, attack_range + 0.3):
			if _attack_target is Player:
				(_attack_target as Player).receive_hit(player_damage)
			elif _attack_target is Raider:
				(_attack_target as Raider).take_damage(player_damage, self)
			else:
				(_attack_target as Survivor).take_damage(player_damage)
	else:
		var damageable := Damageable.find_on(_attack_target)
		if damageable and _attack_target is BreakableWalls:
			damageable.apply_damage_at(_attack_point, obstacle_damage, self, wall_damage, true)
		elif damageable:
			damageable.apply_damage(obstacle_damage, self)


func _on_damaged(amount: float, by: Node3D) -> void:
	if state == State.DEAD:
		return
	_health -= amount
	if _health <= 0.0:
		_die()
	elif state != State.CHASE and by:
		_investigate(by.global_position)


func _die() -> void:
	state = State.DEAD
	Sfx.play_at(self, "zombie_death", global_position + Vector3.UP, 0.0, 0.1, GROAN_REACH)
	get_tree().call_group("missions", "on_zombie_died", global_position)
	for i in drops.size():
		var item := drops[i].make_instance()
		if item is WeaponData:
			item.set_found_rounds(item.magazine_size / 2)
		Pickup.spawn(get_parent(), item, drop_counts[i], global_position + global_basis.x * (0.5 - 0.45 * i))
	if rare_drop and randf() < rare_chance:
		Pickup.spawn(get_parent(), rare_drop.make_instance(), 1, global_position + global_basis.z * 0.5)
	remove_from_group(GROUP)
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	var tween := create_tween()
	tween.tween_property(_model, "rotation:x", _model.rotation.x if is_crawling else PI / 2.0, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(_model, "position:y", 0.15, 0.45)
	tween.tween_interval(20.0)
	tween.tween_callback(queue_free)


func _animate(delta: float) -> void:
	_strike_left -= delta
	var speed := Vector2(velocity.x, velocity.z).length()
	_walk_phase += speed * delta * 3.5
	var is_running := state != State.WANDER and speed > 0.5
	var stride := minf(speed * 0.4, 1.0)
	var step := sin(_walk_phase)
	var swing := step * minf(speed * 0.3, 0.85 if is_running else 0.5)
	_leg_left.rotation.x = swing
	_leg_right.rotation.x = -swing

	# Chạy thì chúi người theo tốc độ; ngửa ra lấy đà rồi chồm tới khi vồ.
	var lean := minf(speed * 0.07, 0.32) if is_running else 0.0
	var offset := Vector3(0.0, -absf(step) * (0.07 if is_running else 0.04) * stride, 0.0)
	var twist := step * 0.12 * stride
	var weight := 1.0 - exp(-12.0 * delta)
	if _windup_left > 0.0:
		var windup := 1.0 - _windup_left / attack_windup
		lean = -0.15 * windup
		twist = -0.35 * _strike_side * windup
	elif _strike_left > 0.0:
		lean = 0.12
		twist = 0.4 * _strike_side
		offset = Vector3(0.0, -0.06, 0.0)
		weight = 1.0 - exp(-28.0 * delta)
	if _is_grabbing:
		# Rướn đầu cắn, giật qua giật lại.
		var gnaw := Time.get_ticks_msec() / 1000.0 * 11.0
		lean = 0.1 + sin(gnaw) * 0.05
		twist = sin(gnaw * 0.7) * 0.14
	elif _shoved_left > 0.0:
		lean = -0.4 * minf(_shoved_left / SHOVE_SECONDS * 1.6, 1.0)
		twist = 0.3 * _strike_side
	if is_crawling:
		lean *= 0.3
		twist = 0.0
	_model.position = _model.position.lerp(_model_rest + offset, weight)
	_model.rotation = _model.rotation.lerp(
			Vector3(_model_rest_pitch - lean, twist, cos(_walk_phase) * 0.07 * stride), weight)

	# Tay: buông khi lang thang, với tới trước khi đuổi, giơ cao lấy đà rồi bổ xuống.
	var left := 0.15 - swing * 0.5
	var right := 0.15 + swing * 0.5
	if _windup_left > 0.0:
		# Tay chính giơ cao hơn, tay kia với ra để túm.
		left = PI * (0.88 if _strike_side < 0.0 else 0.6)
		right = PI * (0.88 if _strike_side > 0.0 else 0.6)
	elif _strike_left > 0.0:
		left = PI * (0.16 if _strike_side < 0.0 else 0.36)
		right = PI * (0.16 if _strike_side > 0.0 else 0.36)
	elif _shoved_left > 0.0:
		# Hai tay văng lên khi mất thăng bằng.
		left = PI * 0.62
		right = PI * 0.5
	elif state != State.WANDER:
		left = PI * 0.42 - swing * 0.45
		right = PI * 0.42 + swing * 0.45
	if is_crawling:
		left = PI * 0.95 - swing * 0.5
		right = PI * 0.95 + swing * 0.5
		if _windup_left > 0.0:
			left = PI * 1.15
			right = PI * 1.15
		elif _strike_left > 0.0:
			left = PI * 0.7
			right = PI * 0.7
	_arm_left.rotation.x = lerpf(_arm_left.rotation.x, left, weight)
	_arm_right.rotation.x = lerpf(_arm_right.rotation.x, right, weight)
