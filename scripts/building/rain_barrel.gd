class_name RainBarrel
extends StaticBody3D
## Thùng hứng mưa: đặt ngoài trời, mưa thì đầy dần. Nước mưa sạch hơn nước hồ nhưng để lâu vẫn sinh vi khuẩn.

const CAPACITY := 8.0
## Hứng được một chai sau chừng này giây mưa.
const SECONDS_PER_BOTTLE := 14.0
const CHECK_INTERVAL := 0.5
const MICROBES_PER_HOUR := 1.2
const MAX_MICROBES := 60.0

var bottles := 0.0
var microbes := 0.0

var _check_left := 0.0

@onready var _interactable: Interactable = $Interactable
@onready var _water: MeshInstance3D = $Water


func _ready() -> void:
	add_to_group(Sleep.TIME_GROUP)
	microbes = WaterSource.QUALITY[WaterSource.Kind.RAIN].y
	_interactable.interacted.connect(_on_interacted)
	_refresh()


func _physics_process(delta: float) -> void:
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_INTERVAL
		pass_time(CHECK_INTERVAL)


func pass_time(seconds: float) -> void:
	var clock: WorldClock = get_tree().get_first_node_in_group(WorldClock.GROUP)
	if clock:
		collect(seconds, clock.is_raining() and not WorldClock.has_roof(self, 1.2), seconds / clock.seconds_per_hour())


func collect(seconds: float, is_raining: bool, hours: float) -> void:
	if bottles > 0.0:
		microbes = minf(microbes + MICROBES_PER_HOUR * hours, MAX_MICROBES)
	if is_raining:
		var gain := minf(seconds / SECONDS_PER_BOTTLE, CAPACITY - bottles)
		if gain > 0.0:
			# Nước mới pha loãng nước cũ.
			microbes = lerpf(microbes, WaterSource.QUALITY[WaterSource.Kind.RAIN].y, gain / (bottles + gain))
			bottles += gain
	_refresh()


func save_state() -> Variant:
	return {"bottles": bottles, "microbes": microbes}


func load_state(state: Dictionary) -> void:
	bottles = state["bottles"]
	microbes = state["microbes"]
	_refresh()


func _on_interacted(by: Node3D) -> void:
	var player := by as Player
	if player == null:
		return
	if bottles < 1.0:
		player.notified.emit("Thùng chưa đủ một chai. Đặt ngoài trời rồi chờ mưa")
	else:
		var rain := WaterSource.QUALITY[WaterSource.Kind.RAIN]
		if WaterSource.fill_bottle(player, Vector3(rain.x, microbes, rain.z)):
			bottles -= 1.0
			_refresh()


func _refresh() -> void:
	_interactable.prompt = "Lấy nước mưa (%d chai)" % floori(bottles) if bottles >= 1.0 else "Thùng hứng mưa (cạn)"
	_water.visible = bottles > 0.0
	_water.position.y = lerpf(0.12, 0.84, bottles / CAPACITY)
