class_name BloodMoon
extends Node
## Đêm trăng máu: cứ EVERY_NIGHTS đêm một lần, một đợt zombie hung hãn luôn biết chỗ người chơi kéo tới,
## trời sáng thì tan biến. Sau mỗi đêm như vậy zombie thường mạnh lên và có thêm loại đột biến (xem Mutation).
## Giai đoạn tính thẳng từ ngày giờ nên không cần lưu. City tạo node này lúc vào game.

const GROUP := "blood_moon"
const EVERY_NIGHTS := 3
## Trời tối hẳn rồi đợt đầu mới tới.
const ATTACK_HOUR := 19
const NOON := 12
const CHECK_INTERVAL := 0.25
const HUNT_INTERVAL := 2.0
const TOTAL_BASE := 14
const TOTAL_PER_STAGE := 6
const TOTAL_MAX := 44
const ALIVE_BASE := 9
const ALIVE_PER_STAGE := 2
const ALIVE_MAX := 18
const MIN_DISTANCE := 20.0
const MAX_DISTANCE := 48.0
## Bị bỏ lại xa hơn chừng này thì thu về để thả lại gần người chơi (ô ở đó sắp bị cất).
const LOST_DISTANCE := 60.0
## Người chơi ở dưới hầm thì đợt tấn công chờ.
const UNDERGROUND := -3.0

var is_active := false

var _clock: WorldClock
var _spawner: ZombieSpawner
var _events: WorldEvents
## Số con chưa thả của đêm nay.
var _left := 0
var _alive: Array[Zombie] = []
var _stage := -1
var _check_left := 0.0
var _hunt_left := 0.0


func _init() -> void:
	name = "BloodMoon"


func setup(clock: WorldClock, spawner: ZombieSpawner, events: WorldEvents) -> void:
	_clock = clock
	_spawner = spawner
	_events = events


func _ready() -> void:
	add_to_group(GROUP)


# --- Lịch ---

## Đêm bắt đầu từ ngày nào; rạng sáng vẫn tính là đêm của ngày hôm trước.
static func night_of(day: int, hour: float) -> int:
	return day if hour >= WorldClock.DAWN else day - 1


static func is_moon_night(night: int) -> bool:
	return night > 0 and night % EVERY_NIGHTS == 0


## Còn mấy đêm nữa tới trăng máu; 0 = đêm nay.
static func nights_left(day: int, hour: float) -> int:
	return posmod(-night_of(day, hour), EVERY_NIGHTS)


## Số đêm trăng máu đã qua.
static func stage_at(day: int, hour: float) -> int:
	return maxi(night_of(day, hour) - 1, 0) / EVERY_NIGHTS


static func total_size(stage: int) -> int:
	return mini(TOTAL_BASE + TOTAL_PER_STAGE * stage, TOTAL_MAX)


static func alive_limit(stage: int) -> int:
	return mini(ALIVE_BASE + ALIVE_PER_STAGE * stage, ALIVE_MAX)


# --- Diễn biến ---

func alive_count() -> int:
	return _alive.size()


func remaining() -> int:
	return _left + _alive.size()


func pack() -> Dictionary:
	_forget_dead()
	return {"left": remaining()} if is_active else {}


## Gọi sau khi đồng hồ đã được trả về giờ trong bản lưu. Bản lưu cũ không có mục này thì đợt tấn công bắt đầu lại.
func unpack(state: Dictionary) -> void:
	if state.has("left") and _clock.is_blood_moon():
		is_active = true
		_left = state["left"]


func _physics_process(delta: float) -> void:
	_check_left -= delta
	_hunt_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_INTERVAL
	refresh()


func refresh() -> void:
	if _spawner == null:
		return
	var stage := stage_at(_clock.day, _clock.hour)
	var has_evolved := _stage >= 0 and stage > _stage
	_stage = stage
	_spawner.stage = stage
	if _clock.is_blood_moon() != is_active:
		if is_active:
			_end()
		else:
			_begin()
	if has_evolved:
		_spawner.evolve()
		_events.announced.emit(_evolution_text(stage))
	if is_active:
		_attack()
	_spawner.reserved = _alive.size()


func _begin() -> void:
	is_active = true
	_left = total_size(_stage)
	_clock.set_weather(WorldClock.Weather.CLEAR)
	Sfx.play(self, "scream", -4.0)
	_events.announced.emit("TRĂNG MÁU đang lên! Một bầy hung hãn sắp lao tới chỗ bạn. Cố thủ tới 6 giờ sáng!")


func _end() -> void:
	is_active = false
	_left = 0
	for zombie in _alive:
		if is_instance_valid(zombie):
			zombie.vanish()
	_alive.clear()


func _attack() -> void:
	_forget_dead()
	var player: Player = get_tree().get_first_node_in_group("player")
	if player == null or player.stats.is_dead or player.global_position.y < UNDERGROUND:
		return
	var center := player.global_position
	for i in range(_alive.size() - 1, -1, -1):
		if _alive[i].global_position.distance_to(center) > LOST_DISTANCE:
			_alive[i].queue_free()
			_alive.remove_at(i)
			_left += 1
	if _hunt_left <= 0.0:
		_hunt_left = HUNT_INTERVAL
		for zombie in _alive:
			zombie.join_horde(center)
	var is_time := _clock.hour >= ATTACK_HOUR or _clock.hour < WorldClock.DAWN
	if not is_time or _left <= 0 or _alive.size() >= alive_limit(_stage):
		return
	# Mỗi lần chỉ thả một con để không giật hình.
	var spot := _spawner.find_spot(center, MIN_DISTANCE, MAX_DISTANCE)
	if not spot.is_finite():
		return
	var zombie := _spawner.create_zombie(true)
	zombie.position = spot
	add_child(zombie)
	zombie.join_horde(center)
	_alive.append(zombie)
	_left -= 1


func _forget_dead() -> void:
	# Con đã bị giải phóng không gán được vào biến có kiểu, nên duyệt bằng chỉ số.
	for i in range(_alive.size() - 1, -1, -1):
		if not is_instance_valid(_alive[i]) or _alive[i].state == Zombie.State.DEAD:
			_alive.remove_at(i)


func _evolution_text(stage: int) -> String:
	var text := "Trời sáng, bầy trăng máu đã tan biến. Zombie giờ mạnh hơn"
	var names := Mutation.newcomers(stage)
	return "%s và đã đột biến: %s!" % [text, names] if names else text + "!"
