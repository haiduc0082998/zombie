class_name Missions
extends Node
## Nhiệm vụ của The Scavengers: tìm đồ, dọn sạch một khu, cứu người. Mỗi lúc một việc; xong thì về trạm buôn lĩnh thưởng.
## Node này cũng giữ điểm đổi và uy tín, và chọn chỗ dựng trạm buôn. City tạo lúc vào game.

signal announced(text: String)

enum Kind { FETCH, CLEAR, RESCUE }
enum State { NONE, ACTIVE, READY }

const GROUP := "missions"
const OFFER_HOURS: Array[int] = [9, 14]
const CHECK_INTERVAL := 0.5
const POST_MIN_DISTANCE := 18.0
const POST_MAX_DISTANCE := 50.0
const POST_CLEARANCE := 2.0
const TRIES := 40
## Món cần tìm: [số lượng, thưởng].
const FETCHES: Dictionary[String, Array] = {
	"canned_food": [4, 75], "bandage": [3, 70], "gas_can": [2, 65], "scrap": [12, 70], "wood": [16, 65],
}
const CLEAR_KILLS := 8
const CLEAR_RADIUS := 35.0
const CLEAR_REWARD := 90
const RESCUE_GUARDS := 4
const RESCUE_REWARD := 110

var post: TradePost
var credit := 0
var trust := 0
var state := State.NONE
var kind := Kind.FETCH
var wanted: ItemData
var needed := 0
var progress := 0
var reward := 0
var target := Vector3.INF
var stranded: Stranded

var _needs_stranded := false
var _spawner: ZombieSpawner
var _random := RandomNumberGenerator.new()
var _check_left := CHECK_INTERVAL


func _init() -> void:
	name = "Missions"


func setup(clock: WorldClock, spawner: ZombieSpawner, map_seed: int) -> void:
	_spawner = spawner
	_random.seed = map_seed + 1
	clock.hour_passed.connect(_on_hour_passed)


func _ready() -> void:
	add_to_group(GROUP)


# Đường đi nối xong ở luồng phụ mới biết chỗ nào trống, nên thử lại tới khi dựng được.
func _physics_process(delta: float) -> void:
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_INTERVAL
		if place_post() and _restore_stranded():
			set_physics_process(false)


# Người bị kẹt của bản lưu chỉ đặt được khi đã có đường đi cho zombie vây quanh.
func _restore_stranded() -> bool:
	if not _needs_stranded:
		return true
	if NavigationServer3D.map_get_iteration_id(post.get_world_3d().navigation_map) == 0:
		return false
	_needs_stranded = false
	if state == State.ACTIVE and kind == Kind.RESCUE:
		_place_stranded()
	return true


func pack() -> Dictionary:
	var result := {"credit": credit, "trust": trust, "state": state, "kind": kind, "wanted": SaveGame.pack_item(wanted),
			"needed": needed, "progress": progress, "reward": reward, "target": target, "post": null}
	if post:
		result["post"] = {"position": post.position, "yaw": post.rotation.y, "stock": post.stock.pack()}
	return result


func unpack(saved: Dictionary) -> void:
	credit = saved["credit"]
	trust = saved["trust"]
	state = saved["state"]
	kind = saved["kind"]
	wanted = SaveGame.unpack_item(saved["wanted"])
	needed = saved["needed"]
	progress = saved["progress"]
	reward = saved["reward"]
	target = saved["target"]
	_needs_stranded = state == State.ACTIVE and kind == Kind.RESCUE
	if saved["post"] != null:
		_add_post(saved["post"]["position"], saved["post"]["yaw"])
		post.stock.unpack(saved["post"]["stock"])


func place_post() -> bool:
	if post:
		return true
	var spot := _spot_near_player(POST_MIN_DISTANCE, POST_MAX_DISTANCE, POST_CLEARANCE)
	if not spot.is_finite():
		return false
	var yaw := _open_side(spot)
	if is_nan(yaw):
		return false
	_add_post(spot, yaw)
	return true


func _add_post(spot: Vector3, yaw: float) -> void:
	post = load("res://scenes/buildings/trade_post.tscn").instantiate()
	post.missions = self
	post.position = spot
	post.rotation.y = yaw
	get_parent().add_child(post)
	get_tree().call_group(ChunkStreamer.GROUP, "rebake_at", spot)


# --- Nhận việc ---

func offer() -> void:
	if state != State.NONE or post == null:
		return
	var kinds: Array[Kind] = [Kind.FETCH, Kind.CLEAR, Kind.RESCUE]
	var first := _random.randi() % kinds.size()
	for i in kinds.size():
		if start(kinds[(first + i) % kinds.size()]):
			return


## Trả về false nếu quanh đây không có chỗ hợp cho loại việc này.
func start(new_kind: Kind) -> bool:
	progress = 0
	target = Vector3.INF
	match new_kind:
		Kind.FETCH:
			var id: String = FETCHES.keys()[_random.randi() % FETCHES.size()]
			wanted = load("res://resources/items/%s.tres" % id)
			needed = FETCHES[id][0]
			reward = FETCHES[id][1]
		Kind.CLEAR:
			target = _crowded_place()
			needed = CLEAR_KILLS
			reward = CLEAR_REWARD
		Kind.RESCUE:
			target = _spot_near_player(35.0, 56.0, 1.0)
			needed = 1
			reward = RESCUE_REWARD
	if new_kind != Kind.FETCH and not target.is_finite():
		return false
	kind = new_kind
	state = State.ACTIVE
	if kind == Kind.RESCUE:
		_place_stranded()
	announced.emit("Radio, trạm buôn: %s Thưởng %d điểm đổi." % [_briefing(), reward])
	return true


func abandon() -> void:
	if is_instance_valid(stranded):
		stranded.queue_free()
	stranded = null
	state = State.NONE


## Trả nhiệm vụ ở trạm. Trả về false nếu chưa xong.
func claim(player: Player) -> bool:
	if not can_claim(player):
		return false
	if kind == Kind.FETCH:
		player.inventory.take(wanted, needed)
	credit += reward
	trust += 1
	state = State.NONE
	return true


func can_claim(player: Player) -> bool:
	return state == State.READY or (state == State.ACTIVE and kind == Kind.FETCH
			and player.inventory.total_of(wanted) >= needed)


## Một dòng cho màn hình và bảng trạm buôn; rỗng nếu chưa nhận việc.
func summary(player: Player) -> String:
	if state == State.NONE:
		return ""
	if can_claim(player):
		return "Xong việc! Về trạm buôn lĩnh %d điểm" % reward
	match kind:
		Kind.FETCH:
			return "Mang về trạm: %s %d/%d" % [wanted.display_name, player.inventory.total_of(wanted), needed]
		Kind.CLEAR:
			return "Dọn khu đánh dấu: %d/%d zombie" % [progress, needed]
	return "Cứu người bị kẹt ở chỗ đánh dấu"


## Nơi cần tới; Vector3.INF nếu không có.
func marker(player: Player) -> Vector3:
	if state == State.NONE:
		return Vector3.INF
	return post.global_position if can_claim(player) else target


## Zombie gọi qua group khi chết.
func on_zombie_died(at: Vector3) -> void:
	if state != State.ACTIVE or kind != Kind.CLEAR or Vector2(at.x - target.x, at.z - target.z).length() > CLEAR_RADIUS:
		return
	progress += 1
	if progress >= needed:
		_finish("Khu này sạch rồi.")


func _finish(text: String) -> void:
	state = State.READY
	announced.emit("%s Về trạm buôn lĩnh thưởng." % text)


func _on_hour_passed(_day: int, hour: int) -> void:
	if hour == WorldClock.DAWN and post:
		post.restock()
	elif OFFER_HOURS.has(hour):
		offer()


func _briefing() -> String:
	match kind:
		Kind.FETCH:
			return "đang thiếu %s, cần %d." % [wanted.display_name.to_lower(), needed]
		Kind.CLEAR:
			return "có khu quá đông zombie, hạ giúp %d con." % needed
	return "có người bị vây ngoài phố, cứu họ với!"


# --- Chọn chỗ ---

func _spot_near_player(nearest: float, farthest: float, clearance: float) -> Vector3:
	var player: Player = get_tree().get_first_node_in_group("player")
	if player == null:
		return Vector3.INF
	for i in TRIES:
		var offset := Vector2.from_angle(_random.randf() * TAU) * _random.randf_range(nearest, farthest)
		var spot := WorldEvents.open_ground(player.get_world_3d(),
				player.global_position + Vector3(offset.x, 0.0, offset.y), clearance)
		if spot.is_finite() and (post == null or spot.distance_to(post.global_position) > 12.0):
			return spot
	return Vector3.INF


# Hướng đặt quầy sao cho khách đứng được trước mặt; NAN nếu hướng nào cũng vướng.
func _open_side(spot: Vector3) -> float:
	var world := (get_tree().get_first_node_in_group("player") as Player).get_world_3d()
	var first := _random.randi() % 4
	for i in 4:
		var yaw := (first + i) % 4 * PI / 2.0
		var is_open := true
		for local: Vector3 in [Vector3(0, 0, 1.0), Vector3(0, 0, 1.6), Vector3(-0.5, 0, 1.6), Vector3(0.5, 0, 1.6), Vector3(0, 0, 2.6)]:
			var top := spot + local.rotated(Vector3.UP, yaw) + Vector3.UP * 60.0
			var hit := world.direct_space_state.intersect_ray(
					PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 70.0, 1))
			is_open = is_open and not hit.is_empty() and absf(hit.position.y - spot.y) < 0.25
		if is_open:
			return yaw
	return NAN


# Một điểm thả zombie có nhiều điểm khác quanh nó.
func _crowded_place() -> Vector3:
	var player: Player = get_tree().get_first_node_in_group("player")
	if player == null or _spawner == null or _spawner.points.is_empty():
		return Vector3.INF
	for i in TRIES:
		var point := _spawner.points[_random.randi() % _spawner.points.size()]
		var distance := point.distance_to(player.global_position)
		if distance < 40.0 or distance > 130.0:
			continue
		var count := 0
		for other in _spawner.points:
			count += 1 if other.distance_to(point) < CLEAR_RADIUS * 0.8 else 0
		if count >= CLEAR_KILLS + 4:
			return Vector3(point.x, 0.0, point.z)
	return Vector3.INF


func _place_stranded() -> void:
	stranded = Stranded.new()
	stranded.position = target
	stranded.rescued.connect(_finish.bind("Người bị kẹt đã an toàn."))
	get_parent().add_child(stranded)
	var map := stranded.get_world_3d().navigation_map
	for i in RESCUE_GUARDS:
		var guard: Zombie = load("res://scenes/zombies/zombie.tscn").instantiate()
		var side := Vector2.from_angle(TAU * i / RESCUE_GUARDS) * 4.0
		guard.position = NavigationServer3D.map_get_closest_point(map, target + Vector3(side.x, 0.0, side.y))
		get_parent().add_child(guard)
		stranded.guards.append(guard)
