class_name ItemAging
extends Node
## Mỗi giờ trong game, đồ trong túi, trên người, trong rương ở gần và nằm dưới đất cũ đi một giờ: đồ ăn ôi, cặn nước lắng,
## kim loại gỉ. Tủ đã lục thì tính bù lúc mở lại. City tạo node này lúc vào game.

const DRY_HEAT := 1.0
const COLD_SAVING := 0.6

static var _clock: WorldClock

## Giờ gần nhất đã tính cho đồ trên người và dưới đất.
var _last_hours := -1.0


func _init() -> void:
	name = "ItemAging"


func setup(clock: WorldClock) -> void:
	_clock = clock
	clock.hour_passed.connect(func(_day: int, _hour: int) -> void: refresh())


## Số giờ đã trôi qua từ đầu game; 0 nếu không có đồng hồ (phòng mẫu).
static func hours_now() -> float:
	return (_clock.day - 1) * 24.0 + _clock.hour if is_instance_valid(_clock) else 0.0


## Nóng và ẩm cỡ nào ở một chỗ. x: 1 = mát, 2 = giữa trưa sa mạc, 0.4 = đêm lạnh. y: 1 = đang dính mưa.
static func climate(is_roofed: bool) -> Vector2:
	if not is_instance_valid(_clock):
		return Vector2(DRY_HEAT, 0.0)
	return Vector2(DRY_HEAT + _clock.hotness(is_roofed) - COLD_SAVING * minf(_clock.chill(is_roofed), 1.0),
			1.0 if _clock.is_raining() and not is_roofed else 0.0)


## Tính cho kho đồ phần thời gian từ lần xem trước tới giờ.
static func catch_up(storage: Inventory) -> void:
	storage.age_to(hours_now(), climate(true))


func refresh() -> void:
	var now := hours_now()
	# Vừa tải một bản lưu khác thì đồng hồ có thể lùi.
	var hours := clampf(now - _last_hours, 0.0, 24.0) if _last_hours >= 0.0 else 1.0
	_last_hours = now
	var player: Player = get_tree().get_first_node_in_group("player")
	if player:
		_age_carried(player, hours, now)
	for storage: Node3D in get_tree().get_nodes_in_group(BaseResources.STORAGE_GROUP):
		(storage.get_node("Inventory") as Inventory).age_to(now, climate(WorldClock.has_roof(storage, 1.2)))
	for pickup: Variant in Pickup.spawned:
		if is_instance_valid(pickup) and pickup.is_inside_tree() and not pickup.is_queued_for_deletion() and pickup.item.has_state():
			var weather := climate(WorldClock.has_roof(pickup, 0.4))
			pickup.item.age(hours, weather.x, weather.y)


func _age_carried(player: Player, hours: float, now: float) -> void:
	var weather := climate(_clock.is_roofed())
	var owned: Array[ItemData] = []
	for slot in player.inventory.capacity:
		if player.inventory.item_at(slot):
			owned.append(player.inventory.item_at(slot))
	var worn: Array[ItemData] = []
	for slot: Equipment.Slot in Equipment.SLOT_KINDS:
		var item := player.equipment.item_in(slot)
		if item and item.has_state():
			worn.append(item)
	owned.append_array(worn)
	var before := owned.map(func(item: ItemData) -> int: return item.state_level())
	player.inventory.age_to(now, weather)
	for item in worn:
		item.age(hours, weather.x, weather.y)
	for i in owned.size():
		if owned[i].state_level() > before[i]:
			player.notified.emit("%s: %s" % [owned[i].display_name, owned[i].state_text().to_lower()])
