class_name Cheats
extends RefCounted
## Mã gian lận để thử game cho nhanh. CheatPanel dựng nút từ `list`; gõ mã thì qua run().
## Thêm mã mới: thêm một dòng trong _init(). Mã viết liền, không dấu.

const ITEM_FOLDER := "res://resources/items/"
const ZOMBIE_FOLDER := "res://scenes/zombies/"
const ZOMBIE_NAMES: Dictionary[String, String] = {
	"zombie": "Thường", "runner": "Chạy nhanh", "crawler": "Bò", "brute": "To xác", "screamer": "La hét",
	"police_zombie": "Cảnh sát", "soldier_zombie": "Lính", "commando_zombie": "Đặc công", "bomber": "Phát nổ",
	"toxic": "Mang độc", "wrecker": "Phá căn cứ", "gunner": "Dùng súng", "leaper": "Nhảy vồ",
	"stalker": "Tàng hình", "shaman": "Hồi máu cho bầy",
}
const KILL_RADIUS := 100.0
const SPAWN_DISTANCE := 7.0
const MAX_AMOUNT := 200
## Ngã tư cạnh chung cư nơi bắt đầu, tọa độ lúc dựng.
const START := Vector3(-17.5, 0.0, 0.0)
const NO_WORLD := "Ở đây không dùng được mã này"
const STUCK := "Không mở được cửa xe, lùi xe ra đã"
const SUPPLIES: Dictionary[String, int] = {"medkit": 3, "bandage": 5, "antibiotics": 3, "canned_food": 5, "water_bottle": 5}
const MATERIALS: Dictionary[String, int] = {"wood": 60, "scrap": 60}
## Mã dịch chuyển -> vùng gốc, xem MapPanel.AREA_NAMES.
const AREA_CODES: Dictionary[String, Vector2i] = {
	"congnghiep": Vector2i(0, 1), "quansu": Vector2i(-1, 1), "sanbay": Vector2i(-1, 0), "moda": Vector2i(-1, -1),
	"rung": Vector2i(0, -1), "damlay": Vector2i(1, -1), "nongtrai": Vector2i(1, 0), "ngoaio": Vector2i(1, 1),
}

## Mỗi dòng: mã, nhóm, chữ trên nút, việc cần làm (trả về câu báo), và nếu là công tắc: hàm hỏi đang bật không.
var list: Array[Array] = []

var _player: Player


func _init(player: Player) -> void:
	_player = player
	_add("batu", "Nhân vật", "Bất tử", _toggle_god, func() -> bool: return _player.stats.is_invincible)
	_add("tanghinh", "Nhân vật", "Tàng hình", _toggle_unseen, func() -> bool: return _player.stats.is_unseen)
	_add("bay", "Nhân vật", "Bay xuyên tường", _toggle_fly, func() -> bool: return _player.is_flying)
	_add("nhanh", "Nhân vật", "Chạy nhanh gấp 3", _toggle_speed, func() -> bool: return _player.speed_cheat > 1.0)
	_add("hoi", "Nhân vật", "Hồi đầy, hết bệnh", _heal)
	_add("dan", "Đồ", "Súng đang cầm vô hạn đạn", _endless_gun)
	_add("akm", "Đồ", "AKM Huyền Thoại", _give_legend)
	_add("thuoc", "Đồ", "Thuốc, đồ ăn, nước", _give_all.bind(SUPPLIES))
	_add("vatlieu", "Đồ", "60 gỗ, 60 phế liệu", _give_all.bind(MATERIALS))
	_add("gio", "Thời gian và thời tiết", "Thêm 1 giờ", _skip_to.bind(-1))
	_add("sang", "Thời gian và thời tiết", "Tới 7 giờ sáng", _skip_to.bind(7))
	_add("toi", "Thời gian và thời tiết", "Tới 19 giờ", _skip_to.bind(19))
	_add("trangmau", "Thời gian và thời tiết", "Tới đêm trăng máu", _skip_to_blood_moon)
	_add("quang", "Thời gian và thời tiết", "Trời quang", _set_weather.bind(WorldClock.Weather.CLEAR))
	_add("suong", "Thời gian và thời tiết", "Sương mù", _set_weather.bind(WorldClock.Weather.FOG))
	_add("mua", "Thời gian và thời tiết", "Mưa", _set_weather.bind(WorldClock.Weather.RAIN))
	_add("bao", "Thời gian và thời tiết", "Bão", _set_weather.bind(WorldClock.Weather.STORM))
	_add("diet", "Zombie và sự kiện", "Diệt zombie, cướp quanh đây", _kill_all)
	_add("dongbang", "Zombie và sự kiện", "Zombie đứng im", _toggle_frozen, func() -> bool: return Zombie.is_frozen)
	_add("bay30", "Zombie và sự kiện", "Gọi bầy 30 con", _call_horde)
	_add("tructhang", "Zombie và sự kiện", "Gọi trực thăng địch", _call_helicopter)
	_add("tiepte", "Zombie và sự kiện", "Thả thùng tiếp tế", _call_supplies)
	_add("nha", "Dịch chuyển", "Chung cư", _go_home)
	_add("trai", "Dịch chuyển", "Trại của Maya", _go_camp)
	_add("tram", "Dịch chuyển", "Trạm buôn", _go_trade_post)
	_add("ham", "Dịch chuyển", "Hầm trú ẩn", _go_underground.bind(false))
	_add("lab", "Dịch chuyển", "Phòng thí nghiệm", _go_underground.bind(true))
	for code in AREA_CODES:
		_add(code, "Dịch chuyển", MapPanel.AREA_NAMES[AREA_CODES[code]], _go_area.bind(AREA_CODES[code]))


func _add(code: String, group: String, label: String, action: Callable, is_on := Callable()) -> void:
	list.append([code, group, label, action, is_on])


## Chạy một mã, hoặc "<tên file của món đồ> <số lượng>", hoặc "goi <loại zombie> <số con>". Trả về câu báo cho người chơi.
func run(text: String) -> String:
	var words := text.strip_edges().to_lower().split(" ", false)
	if words.is_empty():
		return ""
	for entry in list:
		if words.size() == 1 and entry[0] == words[0]:
			return entry[3].call()
	if words[0] == "goi":
		return spawn(words[1] if words.size() > 1 else "zombie", _amount(words, 2))
	if item_ids().has(words[0]):
		return give(words[0], _amount(words, 1))
	return "Không có mã \"%s\"" % text.strip_edges()


func _amount(words: PackedStringArray, index: int) -> int:
	return clampi(words[index].to_int(), 1, MAX_AMOUNT) if words.size() > index else 1


# --- Nhân vật ---

func _toggle_god() -> String:
	_player.stats.is_invincible = not _player.stats.is_invincible
	_player.stats.restore()
	return "Bất tử: %s" % _on_off(_player.stats.is_invincible)


func _toggle_unseen() -> String:
	_player.stats.is_unseen = not _player.stats.is_unseen
	return "Tàng hình: %s" % _on_off(_player.stats.is_unseen)


func _toggle_fly() -> String:
	if _player.vehicle:
		return "Xuống xe rồi mới bay được"
	_player.set_flying(not _player.is_flying)
	return "Bay: %s" % _on_off(_player.is_flying) + (". Nhìn đâu bay đó, Space lên cao, Shift nhanh hơn" if _player.is_flying else "")


func _toggle_speed() -> String:
	_player.speed_cheat = 1.0 if _player.speed_cheat > 1.0 else 3.0
	return "Chạy nhanh: %s" % _on_off(_player.speed_cheat > 1.0)


func _heal() -> String:
	_player.stats.restore()
	return "Đã hồi đầy, hết bệnh"


static func _on_off(value: bool) -> String:
	return "BẬT" if value else "TẮT"


# --- Đồ ---

## Tên file của mọi món đồ, xếp theo tên hiện trong game.
static func item_ids() -> PackedStringArray:
	var ids: Array[String] = []
	for file in ResourceLoader.list_directory(ITEM_FOLDER):
		if file.ends_with(".tres"):
			ids.append(file.get_basename())
	ids.sort_custom(func(a: String, b: String) -> bool: return item_named(a).display_name.naturalnocasecmp_to(item_named(b).display_name) < 0)
	return PackedStringArray(ids)


static func item_named(id: String) -> ItemData:
	return load(ITEM_FOLDER + id + ".tres")


func give(id: String, amount := 1) -> String:
	var item := item_named(id)
	if item.make_instance() == item:
		_player.give(item, amount)
	else:
		# Súng, đồ có trạng thái riêng: mỗi món một bản.
		for i in amount:
			var copy := item.make_instance()
			if copy is WeaponData:
				copy.set_found_rounds((copy as WeaponData).capacity())
			_player.give(copy, 1)
	return "Nhận %s x%d (đầy túi thì rơi dưới chân)" % [item.display_name, amount]


func _give_all(items: Dictionary[String, int]) -> String:
	for id in items:
		give(id, items[id])
	return "Đã nhận đồ (đầy túi thì rơi dưới chân)"


func _give_legend() -> String:
	var gun: WeaponData = item_named("akm").make_instance()
	for id: String in ["red_dot", "suppressor", "vertical_grip", "extended_mag"]:
		gun.attach(item_named(id) as AttachmentData)
	gun.make_endless()
	_player.give(gun, 1)
	return "Nhận %s (đầy túi thì rơi dưới chân)" % gun.display_name


func _endless_gun() -> String:
	var gun := _player.weapon.equipped
	if gun == null or gun.is_melee:
		return "Cầm súng lên đã"
	if not gun.infinite_ammo:
		gun.make_endless()
		_player.weapon.changed.emit()
	return gun.display_name


# --- Thời gian ---

func _world(group: String) -> Node:
	return _player.get_tree().get_first_node_in_group(group)


## Tới giờ `target` gần nhất sắp tới; -1 là chỉ thêm một giờ. Mọi việc xảy ra theo giờ vẫn diễn ra đủ.
func _skip_to(target: int) -> String:
	var clock := _world(WorldClock.GROUP) as WorldClock
	if clock == null:
		return NO_WORLD
	var hours := 1.0 if target < 0 else fposmod(target - clock.hour, 24.0)
	if hours < 0.01:
		hours = 24.0
	return _advance(clock, hours)


func _skip_to_blood_moon() -> String:
	var clock := _world(WorldClock.GROUP) as WorldClock
	if clock == null:
		return NO_WORLD
	if clock.is_blood_moon():
		return "Đang là đêm trăng máu rồi"
	return _advance(clock, BloodMoon.nights_left(clock.day, clock.hour) * 24.0 + WorldClock.DUSK + 0.5 - clock.hour
			- (24.0 if clock.hour < WorldClock.DAWN else 0.0))


func _advance(clock: WorldClock, hours: float) -> String:
	# Ban đêm và ban ngày trôi khác tốc độ, nên đi từng đoạn tới hết giờ hiện tại.
	while hours > 0.001:
		var step := minf(hours, maxf(floorf(clock.hour) + 1.0 - clock.hour, 0.001))
		clock.advance(step * clock.seconds_per_hour())
		hours -= step
	clock.settle()
	return clock.clock_text()


func _set_weather(weather: WorldClock.Weather) -> String:
	var clock := _world(WorldClock.GROUP) as WorldClock
	if clock == null:
		return NO_WORLD
	clock.set_weather(weather)
	clock.settle()
	return "Trời: %s" % clock.weather_name()


# --- Zombie và sự kiện ---

static func zombie_types() -> Array[String]:
	return ZOMBIE_NAMES.keys()


## Thả zombie trước mặt.
func spawn(type: String, count := 1) -> String:
	if not ZOMBIE_NAMES.has(type):
		return "Không có loại zombie \"%s\"" % type
	count = mini(count, 20)
	var map := _player.get_world_3d().navigation_map
	var scene: PackedScene = load(ZOMBIE_FOLDER + type + ".tscn")
	var ahead := -_player.global_basis.z
	for i in count:
		var side := _player.global_basis.x * (i - (count - 1) / 2.0) * 1.2
		var spot := _player.global_position + ahead * SPAWN_DISTANCE + side
		if NavigationServer3D.map_get_iteration_id(map) > 0:
			spot = NavigationServer3D.map_get_closest_point(map, spot)
		var zombie: Zombie = scene.instantiate()
		zombie.position = spot
		zombie.rotation.y = _player.rotation.y + PI
		_player.get_parent().add_child(zombie)
	return "Đã thả %d zombie: %s" % [count, ZOMBIE_NAMES[type]]


func _kill_all() -> String:
	var count := 0
	for group: String in [Zombie.GROUP, Raider.GROUP]:
		for enemy: Node3D in _player.get_tree().get_nodes_in_group(group):
			var damageable := Damageable.find_on(enemy)
			if damageable and enemy.is_inside_tree() and enemy.global_position.distance_to(_player.global_position) <= KILL_RADIUS:
				damageable.apply_damage(99999.0, _player)
				count += 1
	return "Đã diệt %d con" % count


func _toggle_frozen() -> String:
	Zombie.is_frozen = not Zombie.is_frozen
	return "Zombie đứng im: %s" % _on_off(Zombie.is_frozen)


func _call_horde() -> String:
	var city := _world(City.GROUP)
	var spawner := city.get_node_or_null("ZombieSpawner") as ZombieSpawner if city else null
	if spawner == null:
		return NO_WORLD
	spawner.start_horde(30)
	return "Bầy zombie đang kéo tới!"


func _events() -> WorldEvents:
	var city := _world(City.GROUP)
	if city:
		for child in city.get_children():
			if child is WorldEvents:
				return child
	return null


func _call_helicopter() -> String:
	var events := _events()
	return "Trực thăng địch đang bay tới" if events and events.send_helicopter() else "Lúc này không gọi được trực thăng"


func _call_supplies() -> String:
	var events := _events()
	return "Thùng tiếp tế đang rơi xuống" if events and events.drop_supplies() else "Quanh đây không có chỗ trống để thả"


# --- Dịch chuyển ---

func _go_home() -> String:
	var city := _world(City.GROUP) as City
	return _go(city.layout.map_point(START), "Chung cư") if city else NO_WORLD


func _go_camp() -> String:
	var city := _world(City.GROUP) as City
	return _go(CampPlan.center(city.layout), "Trại của Maya") if city else NO_WORLD


func _go_trade_post() -> String:
	var post := _world(TradePost.GROUP) as Node3D
	return _go(post.global_transform * Vector3(0.0, 0.0, 2.5), "Trạm buôn") if post else NO_WORLD


## Tới ngã tư gần giữa vùng, chỗ đó luôn trống.
func _go_area(area: Vector2i) -> String:
	var city := _world(City.GROUP) as City
	if city == null:
		return NO_WORLD
	var middle := Vector3(area.x, 0.0, area.y) * WorldLayout.SIZE * WorldLayout.AREA
	return _go(city.layout.area_transform(area) * (middle + Vector3(1, 0, 1) * WorldLayout.SIZE / 2.0), MapPanel.AREA_NAMES[area])


func _go_underground(is_lab: bool) -> String:
	var base := _world(MilitaryBase.GROUP) as MilitaryBase
	if base == null:
		return NO_WORLD
	if not _leave_vehicle():
		return STUCK
	base.bring(_player, is_lab)
	return "Tới %s" % ("phòng thí nghiệm" if is_lab else "hầm trú ẩn")


func _go(point: Vector3, place: String) -> String:
	if not _leave_vehicle():
		return STUCK
	var base := _world(MilitaryBase.GROUP) as MilitaryBase
	_player.travel(func() -> void:
		if base:
			base.leave_at_once(),
			func() -> Transform3D: return Transform3D(_player.global_basis, point + Vector3.UP * 0.2))
	return "Tới %s" % place


func _leave_vehicle() -> bool:
	if _player.vehicle:
		_player.vehicle.leave()
	return _player.vehicle == null
