class_name Zombie
extends CharacterBody3D
## Zombie cơ bản: đi lang thang, phát hiện người chơi bằng mắt và tai, đuổi theo, phá vật cản.

enum State { WANDER, CHASE, SEARCH, DEAD }

const GROUP := "zombies"
const PERCEPTION_INTERVAL := 0.2
## Hướng đi được tính lại theo nhịp này thay vì mỗi khung vật lý, để nhiều zombie vẫn nhẹ máy.
const STEER_INTERVAL := 0.1
## Chỉ tìm đường lại khi mục tiêu dời quá khoảng này.
const REPATH_DISTANCE := 0.4
const EYE_HEIGHT := 1.6
const CHEST_HEIGHT := 1.1
const WORLD_MASK := 1

@export var max_health := 100.0
@export var wander_speed := 0.8
@export var chase_speed := 3.0
@export var turn_speed := 6.0

@export_group("Phát hiện")
@export var sight_range := 14.0
@export var sight_angle_degrees := 110.0
## Trong khoảng này thì phát hiện cả khi người chơi ở sau lưng.
@export var close_range := 1.5
## Thời gian quanh quẩn ở chỗ cuối cùng thấy hoặc nghe trước khi bỏ cuộc.
@export var search_seconds := 6.0
@export var wander_radius := 4.0

@export_group("Tấn công")
@export var player_damage := 12.0
@export var obstacle_damage := 20.0
@export var attack_range := 1.2
@export var attack_windup := 0.45
@export var attack_cooldown := 0.8

var state := State.WANDER

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _health := 0.0
var _home: Vector3
var _player: Player
var _perception_left := randf() * PERCEPTION_INTERVAL
var _wait_left := 0.0
var _windup_left := 0.0
var _cooldown_left := 0.0
var _attack_target: Node3D
var _walk_phase := 0.0
var _steer_left := 0.0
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
	_agent.target_position = global_position
	_wait_left = randf_range(1.0, 4.0)
	_player = get_tree().get_first_node_in_group("player")
	$Damageable.damaged.connect(_on_damaged)


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	_cooldown_left -= delta
	_perception_left -= delta
	if _perception_left <= 0.0:
		_perception_left = PERCEPTION_INTERVAL
		_perceive()

	var direction := Vector3.ZERO
	if _windup_left > 0.0:
		_windup_left -= delta
		if is_instance_valid(_attack_target):
			_turn_toward(_attack_target.global_position - global_position, delta)
		if _windup_left <= 0.0:
			_land_attack()
	elif state == State.CHASE and _can_reach_player(attack_range):
		_start_attack(_player)
		_turn_toward(_player.global_position - global_position, delta)
	else:
		_steer_left -= delta
		if _steer_left <= 0.0:
			_steer_left = STEER_INTERVAL
			_steer_direction = _next_direction(STEER_INTERVAL)
		direction = _steer_direction
	_move(direction, delta)
	_animate(delta)


## Gọi qua group "zombies" khi có tiếng động.
func hear_noise(origin: Vector3, radius: float) -> void:
	if state in [State.WANDER, State.SEARCH] and global_position.distance_to(origin) <= radius:
		_investigate(origin)


func _perceive() -> void:
	if _sees_player():
		state = State.CHASE
		_go_to(_player.global_position)
	elif state == State.CHASE:
		_investigate(_player.global_position)


func _sees_player() -> bool:
	if not is_instance_valid(_player) or _player.stats.is_dead:
		return false
	var to_player := _player.global_position - global_position
	var distance := to_player.length()
	if distance > sight_range:
		return false
	# Khi đã đuổi thì không mất dấu chỉ vì người chơi vòng sang bên.
	if state != State.CHASE and distance > close_range:
		to_player.y = 0.0
		if (-global_basis.z).angle_to(to_player) > deg_to_rad(sight_angle_degrees / 2.0):
			return false
	return _is_clear(EYE_HEIGHT)


func _is_clear(height: float) -> bool:
	var from := global_position + Vector3.UP * height
	var to := _player.global_position + Vector3.UP * height
	return get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(from, to, WORLD_MASK)).is_empty()


func _can_reach_player(reach: float) -> bool:
	return (is_instance_valid(_player) and not _player.stats.is_dead
			and global_position.distance_to(_player.global_position) <= reach
			and _is_clear(CHEST_HEIGHT))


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
	if _agent.is_navigation_finished():
		_wait_left -= delta
		if _wait_left <= 0.0:
			_pick_wander_point()
		return Vector3.ZERO
	var direction := _agent.get_next_path_position() - global_position
	direction.y = 0.0
	return direction.normalized()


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
	var speed := wander_speed if state == State.WANDER else chase_speed
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	velocity.y = 0.0 if is_on_floor() else velocity.y - _gravity * delta
	if direction != Vector3.ZERO:
		_turn_toward(direction, delta)
	move_and_slide()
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
		if Damageable.find_on(body):
			_start_attack(body)
			return


func _start_attack(target: Node3D) -> void:
	if _cooldown_left > 0.0:
		return
	_attack_target = target
	_windup_left = attack_windup
	_cooldown_left = attack_windup + attack_cooldown


func _land_attack() -> void:
	if not is_instance_valid(_attack_target):
		return
	if _attack_target == _player:
		if _can_reach_player(attack_range + 0.3):
			_player.stats.take_damage(player_damage)
	else:
		var damageable := Damageable.find_on(_attack_target)
		if damageable:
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
	remove_from_group(GROUP)
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	var tween := create_tween()
	tween.tween_property(_model, "rotation:x", PI / 2.0, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(_model, "position:y", 0.15, 0.45)
	tween.tween_interval(20.0)
	tween.tween_callback(queue_free)


func _animate(delta: float) -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	_walk_phase += speed * delta * 3.5
	var swing := sin(_walk_phase) * minf(speed * 0.3, 0.6)
	_leg_left.rotation.x = swing
	_leg_right.rotation.x = -swing

	# Tay giơ ra trước khi săn mồi, vung lên rồi bổ xuống khi đánh.
	var arms := PI * 0.45 if state != State.WANDER else 0.15
	if _windup_left > 0.0:
		arms = PI * 0.8
	var weight := 1.0 - exp(-12.0 * delta)
	_arm_left.rotation.x = lerpf(_arm_left.rotation.x, arms + swing * 0.3, weight)
	_arm_right.rotation.x = lerpf(_arm_right.rotation.x, arms - swing * 0.3, weight)
