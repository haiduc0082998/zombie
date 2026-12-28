class_name Campfire
extends StaticBody3D
## Đống lửa: đốt gỗ để sưởi ấm người chơi ở gần. Mưa làm lửa tàn nhanh nếu không có mái che.

const GROUP := "campfires"
const WOOD: ItemData = preload("res://resources/items/wood.tres")
const CHECK_INTERVAL := 0.25
## Đun sôi một chai nước tốn chừng này giây lửa.
const BOIL_SECONDS := 12.0

@export var warm_radius := 4.5
## Mỗi khúc gỗ cháy được bao nhiêu giây.
@export var seconds_per_wood := 45.0
@export var max_seconds := 240.0
## Gỗ dựng đống lửa cháy luôn được chừng này giây.
@export var fuel_seconds := 120.0
## Lửa tàn nhanh gấp chừng này khi dính mưa.
@export var rain_burn_rate := 5.0

var _check_left := 0.0
var _is_wet := false
var _glow := 0.0
var _sound: AudioStreamPlayer3D

@onready var _interactable: Interactable = $Interactable
@onready var _light: OmniLight3D = $Light
@onready var _flames: CPUParticles3D = $Flames


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(Sleep.TIME_GROUP)
	_glow = _light.light_energy
	_sound = Sfx.loop_on(self, "fire", 0.0, 16.0)
	_interactable.interacted.connect(_on_interacted)
	_refresh()


func _physics_process(delta: float) -> void:
	if is_burning():
		fuel_seconds = maxf(fuel_seconds - delta * (rain_burn_rate if _is_wet else 1.0), 0.0)
		# Lập lòe chậm và nhẹ.
		_light.light_energy = _glow * (0.9 + 0.1 * sin(fuel_seconds * 5.0))
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_INTERVAL
		var clock: WorldClock = get_tree().get_first_node_in_group(WorldClock.GROUP)
		_is_wet = clock != null and clock.is_raining() and not WorldClock.has_roof(self, 0.5)
		_refresh()


## Người chơi ngủ qua chừng này giây.
func pass_time(seconds: float) -> void:
	fuel_seconds = maxf(fuel_seconds - seconds * (rain_burn_rate if _is_wet else 1.0), 0.0)
	_refresh()


func save_state() -> Variant:
	return {"fuel": fuel_seconds}


func load_state(state: Dictionary) -> void:
	fuel_seconds = state["fuel"]
	_refresh()


func is_burning() -> bool:
	return fuel_seconds > 0.0


static func is_warm_at(node: Node3D) -> bool:
	return near(node) != null


## Đống lửa đang cháy ở gần; null nếu không có.
static func near(node: Node3D) -> Campfire:
	for fire: Campfire in node.get_tree().get_nodes_in_group(GROUP):
		if fire.is_burning() and fire.global_position.distance_to(node.global_position) <= fire.warm_radius:
			return fire
	return null


func _on_interacted(by: Node3D) -> void:
	var player := by as Player
	if player == null:
		return
	if fuel_seconds > max_seconds - seconds_per_wood:
		player.notified.emit("Lửa đang cháy to rồi")
	elif player.inventory.take(WOOD, 1) == 1:
		fuel_seconds += seconds_per_wood
	else:
		player.notified.emit("Cần một khúc gỗ")
	_refresh()


func _refresh() -> void:
	_light.visible = is_burning()
	_flames.emitting = is_burning()
	if _sound.playing != is_burning():
		_sound.playing = is_burning()
	if is_burning():
		_interactable.prompt = "Thêm gỗ (còn %d giây%s)" % [ceili(fuel_seconds), ", đang dính mưa" if _is_wet else ""]
	else:
		_interactable.prompt = "Nhóm lại lửa (1 gỗ)"
