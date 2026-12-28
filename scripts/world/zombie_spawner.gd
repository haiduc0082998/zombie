class_name ZombieSpawner
extends Node
## Chỉ giữ zombie quanh người chơi: điểm ở gần thì thả ra, đi xa thì thu lại.
## Nhờ vậy thành phố có hàng trăm điểm mà máy chỉ chạy tối đa `max_alive` con.

const CHECK_INTERVAL := 0.25
## Không thả ngay cạnh chỗ người chơi bắt đầu.
const START_CLEARANCE := 16.0
## Bầy gom thêm những con vừa thả ra trong chừng này giây.
const HORDE_SECONDS := 40.0

@export var points: PackedVector3Array = []
@export var types: Array[PackedScene] = []
## Tỉ lệ của từng loại, cùng thứ tự với `types`.
@export var weights: PackedFloat32Array = []
@export var max_alive := 16
@export var min_distance := 22.0
@export var max_distance := 55.0
@export var despawn_distance := 75.0
## Con bị giết thì điểm đó chờ chừng này giây mới có con mới.
@export var respawn_seconds := 420.0

## Số đêm trăng máu đã qua, do BloodMoon đặt: quyết định độ mạnh, độ đông và loại đột biến.
var stage := 0
## Số chỗ nhường cho bầy trăng máu, để tổng số zombie không vượt giới hạn.
var reserved := 0

var _mutants: Dictionary[String, PackedScene] = {}
var _alive: Dictionary[int, Zombie] = {}
var _blocked_until: Dictionary[int, float] = {}
var _time := 0.0
var _check_left := 0.0
var _random := RandomNumberGenerator.new()
## Số con còn thiếu của bầy đang kéo tới, và lúc thôi gom thêm.
var _horde_left := 0
var _horde_until := 0.0


func _physics_process(delta: float) -> void:
	_time += delta
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_INTERVAL
	var player: Player = get_tree().get_first_node_in_group("player")
	if player:
		_collect(player.global_position)
		_spawn_one(player.global_position)


## Dời các điểm theo bố cục của lần chơi này.
func arrange(layout: WorldLayout, start: Vector3) -> void:
	var moved: PackedVector3Array = []
	for point in points:
		var place := layout.map_point(point)
		if place.distance_to(start) > START_CLEARANCE:
			moved.append(place)
	points = moved


## Gọi `count` con gần nhất kéo tới chỗ người chơi; thiếu thì những con thả ra sau đó đi tiếp.
## Không thả vượt `max_alive` nên không nặng máy hơn bình thường.
func start_horde(count: int) -> void:
	var player: Player = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var center := player.global_position
	var nearest: Array = _alive.values().filter(func(zombie: Variant) -> bool:
		return is_instance_valid(zombie) and zombie.state != Zombie.State.DEAD)
	nearest.sort_custom(func(first: Zombie, second: Zombie) -> bool:
		return first.global_position.distance_squared_to(center) < second.global_position.distance_squared_to(center))
	for zombie: Zombie in nearest.slice(0, count):
		zombie.join_horde(center)
	_horde_left = maxi(count - nearest.size(), 0)
	_horde_until = _time + HORDE_SECONDS


## Các điểm vừa bị dọn sạch và số giây còn phải chờ.
func pack() -> Dictionary:
	var result := {}
	for index in _blocked_until:
		if _blocked_until[index] > _time:
			result[index] = _blocked_until[index] - _time
	return result


func unpack(state: Dictionary) -> void:
	for index: int in state:
		_blocked_until[index] = _time + state[index]


func alive_count() -> int:
	return _alive.size()


func _collect(center: Vector3) -> void:
	for index: int in _alive.keys():
		var zombie := _alive[index]
		if not is_instance_valid(zombie) or zombie.state == Zombie.State.DEAD:
			_alive.erase(index)
			_blocked_until[index] = _time + respawn_seconds
		elif zombie.global_position.distance_to(center) > despawn_distance:
			_alive.erase(index)
			zombie.queue_free()
	if _alive.size() > crowd_limit():
		_retire_one()


## Số zombie thường tối đa lúc này.
func crowd_limit() -> int:
	return maxi(mini(max_alive, Mutation.at_stage(Mutation.CROWD, stage)) - reserved, 0)


# Bớt một con đang lang thang ngoài tầm mắt để nhường chỗ.
func _retire_one() -> void:
	for index: int in _alive.keys():
		var zombie := _alive[index]
		if zombie.state == Zombie.State.WANDER and not _is_in_view(zombie.global_position):
			_alive.erase(index)
			zombie.queue_free()
			return


## Gọi khi sang giai đoạn mới: những con đang lang thang ngoài tầm mắt được thay bằng lứa mạnh hơn.
func evolve() -> void:
	var player: Player = get_tree().get_first_node_in_group("player")
	for index: int in _alive.keys():
		if not is_instance_valid(_alive[index]):
			continue
		var zombie := _alive[index]
		if (zombie.state == Zombie.State.WANDER and not _is_in_view(zombie.global_position)
				and (player == null or zombie.global_position.distance_to(player.global_position) >= min_distance)):
			_alive.erase(index)
			zombie.queue_free()


## Một con ngẫu nhiên hợp với giai đoạn này, chưa đưa vào cây cảnh.
func create_zombie(is_blood := false) -> Zombie:
	var odds: PackedFloat32Array = []
	for i in types.size():
		odds.append(Mutation.common_weight(types[i].resource_path.get_file().get_basename(), weights[i], stage, is_blood))
	for entry in Mutation.LIST:
		odds.append(Mutation.mutant_weight(entry, stage, is_blood))
	var chosen := _random.rand_weighted(odds)
	var scene := types[chosen] if chosen < types.size() else _mutant_scene(Mutation.LIST[chosen - types.size()][0])
	var zombie: Zombie = scene.instantiate()
	Mutation.strengthen(zombie, stage)
	if is_blood:
		zombie.make_blood()
	zombie.rotation.y = _random.randf() * TAU
	return zombie


func _mutant_scene(id: String) -> PackedScene:
	if not _mutants.has(id):
		_mutants[id] = load(Mutation.PATH % id)
	return _mutants[id]


## Một điểm thả ngoài tầm mắt cách `center` trong khoảng này; Vector3.INF nếu lần này không chọn được.
func find_spot(center: Vector3, nearest: float, farthest: float) -> Vector3:
	var map := get_viewport().find_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		return Vector3.INF
	var near: PackedVector3Array = []
	for point in points:
		var distance := point.distance_to(center)
		if distance >= nearest and distance <= farthest:
			near.append(point)
	if near.is_empty():
		return Vector3.INF
	var chosen := near[_random.randi() % near.size()]
	return Vector3.INF if _is_in_view(chosen) else NavigationServer3D.map_get_closest_point(map, chosen)


# Mỗi lần kiểm tra chỉ thả một con để không giật hình.
func _spawn_one(center: Vector3) -> void:
	var map := get_viewport().find_world_3d().navigation_map
	if _alive.size() >= crowd_limit() or NavigationServer3D.map_get_iteration_id(map) == 0:
		return
	var candidates: PackedInt32Array = []
	for index in points.size():
		var distance := points[index].distance_to(center)
		if (distance >= min_distance and distance <= max_distance and not _alive.has(index)
				and _blocked_until.get(index, 0.0) <= _time):
			candidates.append(index)
	if candidates.is_empty():
		return
	var chosen := candidates[_random.randi() % candidates.size()]
	if _is_in_view(points[chosen]):
		return
	var zombie := create_zombie()
	# Điểm có thể vướng đồ đạc nên dời ra chỗ đi được gần nhất.
	zombie.position = NavigationServer3D.map_get_closest_point(map, points[chosen])
	add_child(zombie)
	_alive[chosen] = zombie
	if _horde_left > 0 and _time < _horde_until:
		_horde_left -= 1
		zombie.join_horde(center)


# Không để zombie hiện ra ngay trước mắt.
func _is_in_view(point: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	var chest := point + Vector3.UP
	if camera == null or not camera.is_position_in_frustum(chest):
		return false
	var space := camera.get_world_3d().direct_space_state
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(camera.global_position, chest, 1)).is_empty()
