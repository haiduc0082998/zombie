class_name Zombie
extends CharacterBody3D
## Zombie cơ bản: đi lang thang, phát hiện người chơi và thành viên cộng đồng, đuổi theo, phá vật cản.
## Đi săn theo bầy: báo cho con đứng gần, tỏa ra vây nhiều phía, chặn đầu con mồi đang chạy, mất dấu thì lùng quanh.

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
## Càng xa người chơi thì càng tính thưa bước vật lý, xem _choose_stride().
const MID_DISTANCE := 14.0
const FAR_DISTANCE := 26.0
const MID_STRIDE := 2
const FAR_STRIDE := 3
## Con khuất sau lưng người chơi thì động tác chỉ cập nhật một trong chừng này lần.
const HIDDEN_ANIMATION_STRIDE := 6
const GROAN_REACH := 28.0
## Con vừa thấy mồi thì những con trong khoảng này cũng biết.
const PACK_ALERT := 7.0
## Những con đuổi cùng một mồi trong khoảng này chia nhau hướng vây.
const PACK_RADIUS := 14.0
const FLANK_WIDTH := 3.5
## Vào gần hơn thì thôi vòng, lao thẳng vào.
const FLANK_END := 3.0
## Đoán trước chỗ con mồi chạy tới, tối đa chừng này giây.
const LEAD_SECONDS := 0.8
const CROWD_DISTANCE := 1.3
## Lùng quanh chỗ mất dấu: bán kính, và thời gian đứng ngó ở mỗi chỗ.
const PROBE_RADIUS := 4.0
const PROBE_SECONDS := 1.3
## Đi chừng này giây mà không nhích nổi STUCK_DISTANCE thì lách sang bên.
const STUCK_SECONDS := 1.5
const STUCK_DISTANCE := 0.35
const SIDESTEP_SECONDS := 0.5
## Zombie của đêm trăng máu, xem BloodMoon.
const BLOOD_SPEED := 1.12
const BLOOD_DAMAGE := 1.2
const BLOOD_SIGHT := 1.4

## Trời tối và thời tiết đổi các hệ số này, xem WorldClock.
## Mã gian lận: mọi zombie đứng im.
static var is_frozen := false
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
## Con của đêm trăng máu: mắt đỏ, hung hãn, trời sáng thì tan biến. Đặt bằng make_blood().
var is_blood := false
## Chỉ săn đúng người này, dù người đó không phải con mồi thường; xem MayaStory.
var quarry: Node3D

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
var _model_rest: Vector3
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
var _step_stride := 1
var _animation_stride := 1
var _animation_seconds := 0.0
var _animation_skips := 0
var _skipped_seconds := 0.0
## Bù quãng đường cho các bước bị bỏ, vì move_and_slide() luôn tính theo một bước.
var _stride := 1.0
var _steer_direction := Vector3.ZERO
## Vận tốc con mồi lúc còn thấy, để đoán nó chạy đi đâu.
var _prey_velocity := Vector3.ZERO
## Hướng vây trong bầy: -1 vòng trái, 0 đi thẳng, 1 vòng phải.
var _lane := 0.0
var _crowd: Array[Zombie] = []
var _search_center := Vector3.ZERO
var _search_left := 0.0
var _has_arrived := false
var _gaze := Vector3.ZERO
var _progress_point := Vector3.ZERO
var _progress_seconds := 0.0
var _sidestep_left := 0.0
var _sidestep := Vector3.ZERO

@onready var _agent: NavigationAgent3D = $Agent
@onready var _model: Node3D = $Model
var _body: ZombieBody


func _ready() -> void:
	add_to_group(GROUP)
	_health = max_health
	_home = global_position
	_model_rest = _model.position
	_agent.target_position = global_position
	_wait_left = randf_range(1.0, 4.0)
	_player = get_tree().get_first_node_in_group("player")
	$Damageable.damaged.connect(_on_damaged)
	_build_look()


## Gọi trước khi đưa vào cây cảnh.
func make_blood() -> void:
	is_blood = true
	chase_speed *= BLOOD_SPEED
	player_damage *= BLOOD_DAMAGE
	sight_range *= BLOOD_SIGHT


## Tan thành khói đỏ khi trời sáng, không để lại xác hay đồ.
func vanish() -> void:
	if state == State.DEAD:
		return
	if _is_grabbing:
		release_grab()
	Effects.puff(_world(), global_position + Vector3.UP, Color(0.55, 0.03, 0.03, 0.8), 0.9)
	queue_free()


## Trả về false nếu đã chết hoặc còn đầy máu.
func heal(amount: float) -> bool:
	if state == State.DEAD or _health >= max_health:
		return false
	_health = minf(_health + amount, max_health)
	return true


## Node3D gần nhất phía trên, để gắn hiệu ứng: con do ZombieSpawner thả nằm dưới một Node thường.
func _world() -> Node3D:
	var node := get_parent()
	while node and not node is Node3D:
		node = node.get_parent()
	return node as Node3D


## Loại dùng mô hình riêng thì ghi đè hàm này, _animate() và _fall().
func _build_look() -> void:
	_body = ZombieBody.create(scene_file_path.get_file().get_basename(), is_blood)
	_model.add_child(_body)


func _physics_process(delta: float) -> void:
	if state == State.DEAD or is_frozen:
		return
	_stride = 1.0
	if _step_stride > 1:
		_skipped_seconds += delta
		if (Engine.get_physics_frames() + get_instance_id()) % _step_stride != 0:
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
			# Tính thưa nhịp thì quá giờ một chút; cộng cả phần đó để không chờ lâu hơn thật.
			var elapsed := STEER_INTERVAL - _steer_left
			_steer_left = STEER_INTERVAL
			_steer_direction = _next_direction(elapsed)
		direction = _steer_direction
		# Đứng ngó quanh lúc lùng; tầm nhìn quay theo nên có thể thấy con mồi thật.
		if direction == Vector3.ZERO and state == State.SEARCH and _gaze != Vector3.ZERO:
			_turn_toward(_gaze, delta * 0.5)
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


## Vồ về phía một điểm, chỉ là động tác.
func lunge_at(point: Vector3) -> void:
	var to := point - global_position
	rotation.y = atan2(-to.x, -to.z)
	_play_attack()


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
	var seen := _find_prey()
	if seen:
		var is_new := state != State.CHASE
		_target = seen
		state = State.CHASE
		_prey_velocity = _velocity_of(seen)
		if is_new and not is_silent:
			_alert_pack()
		_join_pack()
		_go_to(_chase_point())
		_scream()
	elif state == State.CHASE:
		_investigate(_open_point(_target.global_position, _target.global_position + _prey_velocity) if _target else _agent.target_position)
	elif state == State.SEARCH:
		_join_pack()
	_choose_stride()


# Con đang ở sát hay đang đánh thì tính đủ bước; con đuổi từ xa vẫn phải mượt hơn con đi lang thang.
func _choose_stride() -> void:
	_step_stride = 1
	_animation_stride = 1
	if not is_instance_valid(_player) or _windup_left > 0.0:
		return
	var distance := global_position.distance_to(_player.global_position)
	if distance > FAR_DISTANCE:
		_step_stride = FAR_STRIDE if state == State.WANDER else MID_STRIDE
	elif distance > MID_DISTANCE and state == State.WANDER:
		_step_stride = MID_STRIDE
	var camera := get_viewport().get_camera_3d()
	if camera and distance > 4.0 and camera.is_position_behind(global_position + Vector3.UP):
		_animation_stride = HIDDEN_ANIMATION_STRIDE


func _velocity_of(body: Node3D) -> Vector3:
	var moving := (body as Player).vehicle.velocity if body is Player and (body as Player).vehicle else (body as CharacterBody3D).velocity
	return Vector3(moving.x, 0.0, moving.z)


## Con đứng gần cũng quay sang tìm, dù chính nó chưa thấy gì.
func _alert_pack() -> void:
	for other: Zombie in get_tree().get_nodes_in_group(GROUP):
		if other != self and not other.is_dazed() and global_position.distance_to(other.global_position) <= PACK_ALERT:
			other.join_horde(_target.global_position)


## Xem quanh mình có ai: chia hướng vây với con cùng đuổi một mồi, nhớ con đứng sát để tránh giẫm lên nhau.
func _join_pack() -> void:
	_crowd.clear()
	var before := 0
	var count := 1
	for other: Zombie in get_tree().get_nodes_in_group(GROUP):
		if other == self:
			continue
		var distance := global_position.distance_to(other.global_position)
		if distance < CROWD_DISTANCE * 1.5:
			_crowd.append(other)
		if state == State.CHASE and distance < PACK_RADIUS and other.state == State.CHASE and other._target == _target:
			count += 1
			if other.get_instance_id() < get_instance_id():
				before += 1
	_lane = (before * 2.0 + 1.0) / count - 1.0


## Chỗ cần tới để bắt con mồi: chặn trước mặt nó, và tỏa sang bên khi đi cả bầy.
func _chase_point() -> Vector3:
	var prey_point := _target.global_position
	var to := prey_point - global_position
	to.y = 0.0
	var distance := to.length()
	if distance < FLANK_END:
		return prey_point
	var goal := prey_point
	if _prey_velocity.length() > 1.0:
		goal = _open_point(prey_point, prey_point + _prey_velocity * minf(distance / maxf(chase_speed, 0.1), LEAD_SECONDS))
	# Con biết phá tường cứ đi thẳng, để còn đập xuyên qua.
	if _lane != 0.0 and wall_damage <= 0.0:
		var side := to.normalized().cross(Vector3.UP)
		goal = _open_point(goal, goal + side * _lane * minf(distance * 0.35, FLANK_WIDTH))
	return goal


## Đi từ `from` về phía `to`, gặp tường thì dừng trước tường.
func _open_point(from: Vector3, to: Vector3) -> Vector3:
	if from.distance_squared_to(to) < 0.01:
		return to
	var lift := Vector3.UP
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from + lift, to + lift, WORLD_MASK))
	if hit.is_empty():
		return to
	var length := maxf(from.distance_to(hit.position - lift) - 0.5, 0.0)
	return from + (to - from).normalized() * length

## Con mồi gần nhất đang nhìn thấy: người chơi, thành viên cộng đồng hoặc kẻ cướp. null nếu không có.
func _find_prey() -> Node3D:
	if is_instance_valid(quarry):
		return quarry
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
	if body == quarry and is_instance_valid(quarry):
		return true
	if body is Player:
		return (body as Player).stats.is_target()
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
	_search_center = point
	_search_left = search_seconds
	_has_arrived = false
	_wait_left = PROBE_SECONDS
	_gaze = Vector3.ZERO
	_go_to(point)


## Tới nơi rồi thì ngó quanh, đi xem vài chỗ gần đó; hết giờ thì bỏ cuộc.
func _search(delta: float, is_there: bool) -> void:
	_has_arrived = _has_arrived or is_there
	if not _has_arrived:
		return
	_search_left -= delta
	if _search_left <= 0.0:
		_pick_wander_point()
		return
	if not is_there:
		return
	if _gaze == Vector3.ZERO:
		_gaze = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	_wait_left -= delta
	if _wait_left > 0.0:
		return
	_wait_left = PROBE_SECONDS
	_gaze = Vector3.ZERO
	var offset := Vector2.from_angle(randf() * TAU) * randf_range(1.5, PROBE_RADIUS)
	# Nghiêng về phía con mồi chạy mất.
	var guess := _search_center + Vector3(offset.x, 0.0, offset.y) + _prey_velocity.limit_length(2.0)
	_go_to(_open_point(_search_center, guess))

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
	var is_there := _agent.is_navigation_finished()
	if state == State.SEARCH:
		_search(delta, is_there)
		if is_there:
			return Vector3.ZERO
	elif is_there:
		_wait_left -= delta
		if _wait_left <= 0.0:
			_pick_wander_point()
		return Vector3.ZERO
	var direction := _agent.get_next_path_position() - global_position
	direction.y = 0.0
	direction = direction.normalized()
	if state == State.WANDER:
		return direction
	return _unstick(_avoid_crowd(direction), delta)


## Lách khỏi con đứng sát bên thay vì dồn thành một cục.
func _avoid_crowd(direction: Vector3) -> Vector3:
	var push := Vector3.ZERO
	for other in _crowd:
		if not is_instance_valid(other) or other.state == State.DEAD:
			continue
		var away := global_position - other.global_position
		away.y = 0.0
		var distance := away.length()
		if distance > 0.01 and distance < CROWD_DISTANCE:
			push += away / distance * (1.0 - distance / CROWD_DISTANCE)
	if push == Vector3.ZERO:
		return direction
	# Chỉ lấy phần đẩy ngang: con phía trước không làm con sau lùi lại.
	var side := direction.cross(Vector3.UP)
	return (direction + side * clampf(push.dot(side) * 1.2, -0.8, 0.8)).normalized()


## Kẹt một chỗ mà không phải đang đập phá gì thì bước chéo sang bên một nhịp.
func _unstick(direction: Vector3, delta: float) -> Vector3:
	if _sidestep_left > 0.0:
		_sidestep_left -= delta
		return _sidestep
	_progress_seconds += delta
	if _cooldown_left > 0.0 or global_position.distance_to(_progress_point) > STUCK_DISTANCE:
		_progress_point = global_position
		_progress_seconds = 0.0
	elif _progress_seconds > STUCK_SECONDS:
		_progress_seconds = 0.0
		_sidestep_left = SIDESTEP_SECONDS
		_sidestep = direction.rotated(Vector3.UP, 1.3 if randf() < 0.5 else -1.3)
	return direction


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
	_play_attack()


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
			_hurt_prey(_attack_target, player_damage)
	else:
		var damageable := Damageable.find_on(_attack_target)
		if damageable and _attack_target is BreakableWalls:
			damageable.apply_damage_at(_attack_point, obstacle_damage, self, wall_damage, true)
		elif damageable:
			damageable.apply_damage(obstacle_damage, self)


func _hurt_prey(prey_body: Node3D, amount: float) -> void:
	if prey_body is Player:
		var player := prey_body as Player
		player.receive_hit(amount)
		if player.vehicle == null:
			player.stats.illness.on_scratched()
	elif prey_body is Raider:
		(prey_body as Raider).take_damage(amount, self)
	elif prey_body is Survivor:
		(prey_body as Survivor).take_damage(amount)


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
	_fall(tween)
	tween.tween_interval(20.0)
	tween.tween_callback(queue_free)


func _fall(tween: Tween) -> void:
	if _body == null:
		return
	_body.set_aim(0.0)
	_body.run_by_itself()
	if is_crawling:
		_body.animator.pause()
		return
	var fall := "Death_Front" if randf() < 0.6 else "Knockdown_Back"
	_body.play(fall, 1.25)
	tween.tween_interval(_body.animator.get_animation(fall).length)


## Đòn vung tay, tay vồ tới xa nhất đúng lúc hết attack_windup. Loại dùng mô hình khác thì ghi đè.
func _play_attack() -> void:
	if _body and not is_crawling:
		_body.play("Attack_Left_Swipe" if _strike_side < 0.0 else "Attack_Right_Swipe", ZombieBody.SWIPE_CONTACT / attack_windup)


func _animate(delta: float) -> void:
	_strike_left -= delta
	_model.position = _model.position.lerp(_model_rest, 1.0 - exp(-12.0 * delta))
	_model.rotation = Vector3.ZERO
	var speed := Vector2(velocity.x, velocity.z).length()
	if _is_grabbing:
		if not _body.is_playing("Attack_Bite"):
			_body.play("Attack_Bite", 1.2)
	elif _shoved_left > 0.0 or _dazed_left > 0.0:
		_body.play("Stagger")
	elif not is_crawling and _body.is_playing("Attack") and (_windup_left > 0.0 or _strike_left > 0.0 or speed < 0.3):
		pass
	else:
		_body.move(speed, is_crawling)
	_animation_seconds += delta
	_animation_skips += 1
	if _animation_skips >= _animation_stride:
		_body.advance(_animation_seconds)
		_animation_seconds = 0.0
		_animation_skips = 0
