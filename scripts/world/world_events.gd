class_name WorldEvents
extends Node
## Sự kiện theo giờ: radio buổi sáng, thùng tiếp tế thả dù, bầy zombie ban đêm. City tạo node này lúc vào game.

signal announced(text: String)

const GROUP := "world_events"
const RADIO_HOUR := 7
const DROP_HOUR := 10
const HORDE_WARNING_HOUR := 20
const HORDE_HOUR := 22
## Cứ chừng này ngày có một thùng tiếp tế, bắt đầu từ ngày 2.
const DROP_EVERY_DAYS := 2
const DROP_MIN_DISTANCE := 25.0
const DROP_MAX_DISTANCE := 55.0
const DROP_TRIES := 24
const HELICOPTER_HOURS: Array[int] = [13, 16]
const HELICOPTER_FIRST_DAY := 2
const HELICOPTER_CHANCE := 0.35
const HELICOPTER_DISTANCE := 150.0
const HORDE_BASE := 6
const HORDE_PER_DAY := 2
const HORDE_MAX := 24
const TIPS: Array[String] = [
	"Mưa át tiếng chân và tiếng súng, lúc đó đi lục đồ an toàn hơn.",
	"Ban đêm chúng nhìn kém nhưng chạy nhanh hơn. Đèn pin làm lộ chỗ bạn.",
	"Ai còn sống thì tìm giường, tìm người. Đừng ở một mình khi trời tối.",
	"Trưa nắng thì tìm bóng râm. Mặc áo dày chạy giữa sa mạc là gục vì nóng.",
	"Uống nước lã mãi cũng mệt: ăn thêm đồ mặn để bù muối.",
	"Nước trong chưa chắc sạch. Lọc cho hết đục rồi đun, đừng tin vào mắt.",
	"Mưa làm súng dao mau gỉ. Tra dầu vào, gỉ nặng là kẹt đạn đúng lúc cần.",
	"Ngủ một giấc bằng cả nồi cà phê. Đóng cửa, dọn sạch quanh nhà rồi hãy nằm.",
	"Sốt có thể do vết thương, phổi hoặc bụng. Khám kỹ rồi hãy uống thuốc.",
	"Ai ho thì cho nằm riêng, xa giường người khác vài bước.",
	"Muốn biết nước đã sạch chưa thì đo trước, xử lý, rồi đo lại. Đừng đoán.",
	"Ống giảm thanh giúp bạn không gọi cả khu phố tới.",
]

var _clock: WorldClock
var _spawner: ZombieSpawner
var _is_drop_due := false


func _init() -> void:
	name = "WorldEvents"


func setup(clock: WorldClock, spawner: ZombieSpawner) -> void:
	_clock = clock
	_spawner = spawner
	clock.hour_passed.connect(_on_hour_passed)


func _ready() -> void:
	add_to_group(GROUP)


func pack() -> Dictionary:
	var drops := []
	for drop: SupplyDrop in get_tree().get_nodes_in_group(SupplyDrop.GROUP):
		drops.append(drop.pack())
	return {"drop_due": _is_drop_due, "drops": drops}


func unpack(state: Dictionary) -> void:
	_is_drop_due = state["drop_due"]
	for entry: Dictionary in state["drops"]:
		var drop := SupplyDrop.new()
		drop.position = entry["position"]
		drop.has_landed = true
		drop.saved_state = entry["state"]
		get_parent().add_child(drop)


## Trực thăng địch bay tới từ xa. Trả về null nếu đang có một chiếc hoặc người chơi ở dưới lòng đất.
func send_helicopter() -> EnemyHelicopter:
	var player: Player = get_tree().get_first_node_in_group("player")
	if player == null or player.stats.is_dead or player.global_position.y < -3.0:
		return null
	for machine: Node in get_tree().get_nodes_in_group(WarMachine.GROUP):
		if machine is EnemyHelicopter and not machine.is_boss:
			return null
	var helicopter := EnemyHelicopter.new()
	var side := Vector2.from_angle(randf() * TAU) * HELICOPTER_DISTANCE
	helicopter.position = Vector3(player.global_position.x + side.x, 35.0, player.global_position.z + side.y)
	get_parent().add_child(helicopter)
	helicopter.destroyed.connect(announced.emit.bind("Trực thăng địch đã rơi! Hòm kỹ thuật văng ra, tìm khói xanh, chấm xanh trên bản đồ."))
	announced.emit("Radio: trực thăng địch đang bay tới! Chui vào nhà, hoặc kiếm thứ gì bắn hạ được nó.")
	return helicopter


static func is_drop_day(day: int) -> bool:
	return day % DROP_EVERY_DAYS == 0


static func horde_size(day: int) -> int:
	return mini(HORDE_BASE + day * HORDE_PER_DAY, HORDE_MAX)


func _on_hour_passed(day: int, hour: int) -> void:
	match hour:
		RADIO_HOUR:
			announced.emit(_radio_text(day))
		DROP_HOUR:
			_is_drop_due = _is_drop_due or is_drop_day(day)
		# Đêm trăng máu đã có bầy riêng, xem BloodMoon.
		HORDE_WARNING_HOUR when not BloodMoon.is_moon_night(day):
			announced.emit("Radio: có bầy đang di chuyển trong khu của bạn. Tìm chỗ trú trước 22 giờ!")
		HORDE_HOUR when not BloodMoon.is_moon_night(day):
			_start_horde(day)
	if day >= HELICOPTER_FIRST_DAY and HELICOPTER_HOURS.has(hour) and randf() < HELICOPTER_CHANCE:
		send_helicopter()
	# Chưa có chỗ trống để thả thì giờ sau thử lại, miễn còn sáng.
	if _is_drop_due and hour >= DROP_HOUR and not _clock.is_night() and drop_supplies():
		_is_drop_due = false


func _radio_text(day: int) -> String:
	var text := "Radio, ngày %d. Trời: %s. " % [day, _clock.weather_name().to_lower()]
	if BloodMoon.is_moon_night(day):
		text += "ĐÊM NAY LÀ TRĂNG MÁU! Gia cố căn cứ, gom đạn trước %d giờ. " % WorldClock.DUSK
	if is_drop_day(day):
		return text + "Máy bay sẽ thả hàng tiếp tế lúc %d giờ, tìm cột khói đỏ." % DROP_HOUR
	return text + TIPS[day % TIPS.size()]


func _start_horde(day: int) -> void:
	var player: Player = get_tree().get_first_node_in_group("player")
	if player == null or _spawner == null:
		return
	_spawner.start_horde(horde_size(day))
	announced.emit("Bầy zombie đang kéo tới!")


## Thả một thùng tiếp tế quanh người chơi. Trả về false nếu không tìm được chỗ trống ngoài trời.
func drop_supplies() -> bool:
	var player: Player = get_tree().get_first_node_in_group("player")
	if player == null:
		return false
	for i in DROP_TRIES:
		var offset := Vector2.from_angle(randf() * TAU) * randf_range(DROP_MIN_DISTANCE, DROP_MAX_DISTANCE)
		var spot := open_ground(player.get_world_3d(), player.global_position + Vector3(offset.x, 0.0, offset.y))
		if spot.is_finite():
			var drop := SupplyDrop.new()
			drop.position = spot
			get_parent().add_child(drop)
			announced.emit("Thùng tiếp tế đang rơi xuống! Tìm khói đỏ, chấm đỏ trên bản đồ.")
			return true
	return false


## Mặt đất ngoài trời gần `near` mà đi bộ tới được, trống trong khoảng `clearance` mỗi phía;
## Vector3.INF nếu chỗ này không dùng được.
static func open_ground(world: World3D, near: Vector3, clearance := 1.0) -> Vector3:
	if NavigationServer3D.map_get_iteration_id(world.navigation_map) == 0:
		return Vector3.INF
	var spot := NavigationServer3D.map_get_closest_point(world.navigation_map, Vector3(near.x, 0.0, near.z))
	if Vector2(spot.x - near.x, spot.z - near.z).length() > 4.0 or absf(spot.y) > 0.6:
		return Vector3.INF
	# Dò cả bốn góc để không vướng mái hiên hay thân cây.
	for side: Vector3 in [Vector3.ZERO, Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1)]:
		var from := Vector3(spot.x, 80.0, spot.z) + side * clearance
		var hit := world.direct_space_state.intersect_ray(
				PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 90.0, 1))
		if hit.is_empty() or absf(hit.position.y - spot.y) > 0.5:
			return Vector3.INF
		if side == Vector3.ZERO:
			spot.y = hit.position.y
	return spot
