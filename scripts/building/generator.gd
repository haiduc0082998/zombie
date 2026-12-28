class_name PowerGenerator
extends StaticBody3D
## Máy phát điện: đốt xăng để cấp điện cho thiết bị ở gần. Tiếng máy nổ thu hút zombie.

const GROUP := "generators"
const FUEL: ItemData = preload("res://resources/items/gas_can.tres")

@export var power_range := 12.0
## Mỗi can xăng chạy được bao nhiêu giây.
@export var seconds_per_can := 180.0
@export var noise_radius := 14.0
@export var noise_interval := 4.0

var is_running := false
var fuel_seconds := 0.0

var _noise_left := 0.0
var _sound: AudioStreamPlayer3D

@onready var _interactable: Interactable = $Interactable
@onready var _mesh: MeshInstance3D = $Mesh


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(Sleep.TIME_GROUP)
	_interactable.interacted.connect(_on_interacted)
	_sound = Sfx.loop_on(self, "generator", 0.0, 24.0)
	_update_prompt()


func _physics_process(delta: float) -> void:
	if not is_running:
		return
	fuel_seconds -= delta
	_noise_left -= delta
	_mesh.position.y = randf() * 0.008
	if _noise_left <= 0.0:
		_noise_left = noise_interval
		get_tree().call_group(Zombie.GROUP, "hear_noise", global_position, noise_radius)
	if fuel_seconds <= 0.0:
		fuel_seconds = 0.0
		is_running = false
	_update_prompt()


## Người chơi ngủ qua chừng này giây.
func pass_time(seconds: float) -> void:
	if is_running:
		fuel_seconds = maxf(fuel_seconds - seconds, 0.0)
		is_running = fuel_seconds > 0.0
		_update_prompt()


func save_state() -> Variant:
	return {"fuel": fuel_seconds, "running": is_running}


func load_state(state: Dictionary) -> void:
	fuel_seconds = state["fuel"]
	is_running = state["running"]
	_update_prompt()


static func is_powered(node: Node3D) -> bool:
	for generator: PowerGenerator in node.get_tree().get_nodes_in_group(GROUP):
		if (generator.is_running and generator.global_position.distance_to(node.global_position)
				<= generator.power_range):
			return true
	return false


func _on_interacted(by: Node3D) -> void:
	var player := by as Player
	if is_running:
		is_running = false
	elif fuel_seconds > 0.0:
		is_running = true
	elif player and player.inventory.take(FUEL, 1) == 1:
		fuel_seconds = seconds_per_can
		is_running = true
	elif player:
		player.notified.emit("Cần một can xăng")
	_update_prompt()


func _update_prompt() -> void:
	if _sound.playing != is_running:
		_sound.playing = is_running
	if is_running:
		_interactable.prompt = "Tắt máy phát (còn %d giây)" % ceili(fuel_seconds)
	elif fuel_seconds > 0.0:
		_interactable.prompt = "Bật máy phát"
	else:
		_interactable.prompt = "Đổ xăng và bật máy phát"
