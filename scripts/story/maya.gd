class_name Maya
extends Survivor
## Người hướng dẫn: đi theo người chơi, bắn yểm trợ, tối đầu tiên thì về chỗ dựng trại. Không thuộc cộng đồng và zombie
## bỏ qua cô, cho tới đêm định mệnh do MayaStory điều khiển.

enum Mode { FOLLOW, WAIT, WORK }

const MAYA_GROUP := "maya"
const THINK_SECONDS := 0.4
const NEAR := 2.6
const RUN_DISTANCE := 6.0
## Lạc xa hơn thế này, hoặc kẹt quá lâu, thì hiện ra lại sau lưng người chơi.
const LOST_DISTANCE := 24.0
const LOST_SECONDS := 7.0
## Ô ở xa có thể đã bị cất đi, đứng yên kẻo rơi xuống dưới đất.
const FROZEN_DISTANCE := 58.0
const SHOT_RANGE := 14.0
const CLOSE_THREAT := 7.0
const SHOT_SECONDS := 1.5
const SHOT_DAMAGE := 18.0

var mode := Mode.FOLLOW
## Nơi làm việc khi mode là WORK.
var work_point := Vector3.INF
## Đứng chết lặng, không bắn, không chạy.
var is_doomed := false
var is_fallen := false

var _is_running := false
var _shot_left := 0.0
var _lost_seconds := 0.0
var _enemy: Zombie
var _maya_think_left := 0.0


func _ready() -> void:
	super()
	remove_from_group(GROUP)
	add_to_group(MAYA_GROUP)


func _dress() -> void:
	MayaLook.apply($Model)


func _on_interacted(by: Node3D) -> void:
	var player := by as Player
	if player:
		player.open_talk()


func take_damage(_amount: float) -> void:
	pass


func is_fleeing() -> bool:
	return _is_running


func _physics_process(delta: float) -> void:
	var player: Player = get_tree().get_first_node_in_group("player")
	if player == null or is_fallen or global_position.distance_to(player.global_position) > FROZEN_DISTANCE:
		if player and not is_fallen:
			_rejoin(player, delta)
		return
	_maya_think_left -= delta
	_shot_left -= delta
	if _maya_think_left <= 0.0:
		_maya_think_left = THINK_SECONDS
		_decide(player)
		_rejoin(player, THINK_SECONDS)
	_fight()
	_walk(delta)
	if velocity.length_squared() < 0.05 or _enemy:
		var gaze := (_enemy.global_position if _enemy else player.global_position) - global_position
		if Vector2(gaze.x, gaze.z).length() > 0.3:
			rotation.y = lerp_angle(rotation.y, atan2(-gaze.x, -gaze.z), 1.0 - exp(-6.0 * delta))


func _decide(player: Player) -> void:
	_enemy = null if is_doomed else _find_enemy(player)
	set_job(Job.GUARD if _enemy else Job.REST)
	var goal := global_position
	var reach := NEAR
	if not is_doomed and mode == Mode.WORK and work_point.is_finite():
		goal = work_point
		reach = 1.2
	elif not is_doomed and mode == Mode.FOLLOW and player.vehicle == null:
		goal = player.global_position
	var distance := global_position.distance_to(goal)
	_is_running = distance > RUN_DISTANCE
	_agent.target_position = goal if distance > reach else global_position


func _rejoin(player: Player, delta: float) -> void:
	if is_doomed or mode == Mode.WAIT or player.vehicle:
		return
	var is_working := mode == Mode.WORK and work_point.is_finite()
	var goal := work_point if is_working else player.global_position
	var distance := global_position.distance_to(goal)
	var is_apart := distance > 8.0 or absf(goal.y - global_position.y) > 2.0
	_lost_seconds = _lost_seconds + delta if is_apart else 0.0
	if distance < LOST_DISTANCE and _lost_seconds < LOST_SECONDS:
		return
	if is_working and goal.distance_to(player.global_position) > FROZEN_DISTANCE:
		return
	appear_near(goal if is_working else goal + player.global_basis.z * 2.5, player)


## Hiện ra ở chỗ đi được gần `point`, nếu người chơi không nhìn thấy cả hai đầu. Trả về false nếu chưa được.
func appear_near(point: Vector3, player: Player) -> bool:
	var map := _agent.get_navigation_map()
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		return false
	var spot := NavigationServer3D.map_get_closest_point(map, point)
	if spot.distance_to(point) > 5.0 or absf(spot.y - point.y) > 1.6 or player.can_see(spot + Vector3.UP) or player.can_see(global_position + Vector3.UP):
		return false
	global_position = spot + Vector3.UP * 0.05
	velocity = Vector3.ZERO
	_lost_seconds = 0.0
	_agent.target_position = spot
	return true


# Chỉ bắn con đang đuổi hoặc đã tới gần, để không phá cách chơi lén.
func _find_enemy(player: Player) -> Zombie:
	var best: Zombie = null
	var best_distance := SHOT_RANGE
	for zombie: Zombie in get_tree().get_nodes_in_group(Zombie.GROUP):
		var distance := zombie.global_position.distance_to(global_position)
		if distance >= best_distance or zombie.state == Zombie.State.DEAD:
			continue
		var is_threat := (zombie.state == Zombie.State.CHASE or distance < CLOSE_THREAT
				or zombie.global_position.distance_to(player.global_position) < CLOSE_THREAT)
		if is_threat and _has_clear_shot(zombie):
			best = zombie
			best_distance = distance
	return best


func _has_clear_shot(zombie: Zombie) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			global_position + Vector3.UP * 1.45, zombie.global_position + Vector3.UP * 0.5, WORLD_MASK)).is_empty()


func _fight() -> void:
	if _enemy == null or _shot_left > 0.0:
		return
	if not is_instance_valid(_enemy) or _enemy.state == Zombie.State.DEAD:
		_enemy = null
		return
	_shot_left = SHOT_SECONDS
	var from := global_position + Vector3.UP * 1.4 - global_basis.z * 0.5
	Effects.tracer(get_parent(), from, _enemy.global_position + Vector3.UP * 1.1)
	Sfx.play_at(self, "shot_pistol", from, -5.0, 0.05)
	Damageable.find_on(_enemy).apply_damage(SHOT_DAMAGE, self)


## Bị cắn, gục xuống.
func fall() -> void:
	is_fallen = true
	velocity = Vector3.ZERO
	set_job(Job.REST)
	var tween := create_tween()
	tween.tween_property($Model, "rotation:x", PI / 2.0, 0.8).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property($Model, "position:y", 0.14, 0.8)
