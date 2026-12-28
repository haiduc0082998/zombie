extends AnimatableBody3D
## Cửa bản lề. Gốc tọa độ của node là trục bản lề; cửa mở ra xa người chơi.
## Zombie hoặc đạn có thể phá sập cửa. Cửa kẹt thì người chơi phải đạp (E) hoặc chạy lấy đà húc vào.

const GROUP := "doors"
const IMPACT_NOISE_RADIUS := 12.0
## Mỗi cú làm giảm chừng này độ kẹt: húc 2 lần hoặc đạp 3 lần thì bung.
const RAM_FORCE := 3
const KICK_FORCE := 2

@export var open_angle_degrees := 90.0
@export var duration := 0.45
@export var health := 100.0

@export_group("Kẹt cửa")
@export var is_jammed := false:
	set(value):
		is_jammed = value
		if is_node_ready():
			_update_prompt()
## Tắt cho cửa không bao giờ bị City chọn làm cửa kẹt.
@export var can_jam := true
## Độ kẹt còn lại, về 0 thì cửa bung.
@export var jam_strength := 6
@export var ram_stamina_cost := 25.0
@export var kick_stamina_cost := 18.0

var is_open := false
var is_broken := false

var _closed_transform: Transform3D
var _closed_rotation_y: float
var _full_health := 0.0
var _full_jam := 0
var _tween: Tween

@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	add_to_group(GROUP)
	_closed_transform = global_transform
	_closed_rotation_y = rotation.y
	_full_health = health
	_full_jam = jam_strength
	_interactable.interacted.connect(_on_interacted)
	$Damageable.damaged.connect(_on_damaged)
	_update_prompt()


func save_state() -> Variant:
	if not is_open and not is_broken and health == _full_health and jam_strength == _full_jam:
		return null
	return {"open": is_open, "broken": is_broken, "health": health, "jam": jam_strength, "jammed": is_jammed,
			"rotation": rotation, "position": position}


func load_state(state: Dictionary) -> void:
	is_open = state["open"]
	health = state["health"]
	jam_strength = state["jam"]
	is_jammed = state["jammed"]
	rotation = state["rotation"]
	position = state["position"]
	if state["broken"]:
		is_broken = true
		collision_layer = 0
		collision_mask = 0
		_interactable.queue_free()


func _on_interacted(by: Node3D) -> void:
	if is_jammed:
		if by is Player:
			_try_kick(by)
		return
	is_open = not is_open
	Sfx.play_at(self, "door_open", global_position + Vector3.UP, 0.0, 0.1, 18.0)
	var target := _closed_rotation_y
	if is_open:
		target += deg_to_rad(open_angle_degrees) * _push_side(by)
	_restart_tween().tween_property(self, "rotation:y", target, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_update_prompt()


func _try_kick(by: Player) -> void:
	if by.stats.stamina < kick_stamina_cost:
		by.notified.emit("Đuối sức rồi, nghỉ một chút đã")
	else:
		by.start_kick(self)


## Người chơi lao vai vào cửa kẹt. Trả về true nếu cửa bung ra.
func ram(by: Player) -> bool:
	return _hit_jam(by, RAM_FORCE, ram_stamina_cost)


## Bàn chân chạm cửa. Trả về true nếu cửa bung ra.
func kick(by: Player) -> bool:
	return _hit_jam(by, KICK_FORCE, kick_stamina_cost)


## Vectơ ngang, vuông góc với cửa đóng, từ người tới mặt cửa.
func offset_to_face(from: Vector3) -> Vector3:
	var local := _closed_transform.affine_inverse() * from
	return _closed_transform.basis * Vector3(0.0, 0.0, -local.z)


func _hit_jam(by: Player, force: int, cost: float) -> bool:
	if not is_jammed:
		return false
	if not by.stats.spend_stamina(cost):
		by.notified.emit("Đuối sức rồi, nghỉ một chút đã")
		_jolt(by, 1.0)
		return false
	get_tree().call_group("zombies", "hear_noise", global_position, IMPACT_NOISE_RADIUS)
	Sfx.play_at(self, "door_bang", global_position + Vector3.UP)
	jam_strength -= force
	if jam_strength > 0:
		_jolt(by, 1.5 * force)
		return false
	is_jammed = false
	is_open = true
	var target := _closed_rotation_y + deg_to_rad(open_angle_degrees) * _push_side(by)
	# Bung nhanh, quá đà một chút rồi dội lại.
	_restart_tween().tween_property(self, "rotation:y", target, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_update_prompt()
	return true


# Hướng xoay để cửa mở ra xa người đẩy.
func _push_side(by: Node3D) -> float:
	return 1.0 if (_closed_transform.affine_inverse() * by.global_position).z >= 0.0 else -1.0


# Cửa giật nhẹ quanh bản lề rồi rung tắt dần.
func _jolt(by: Node3D, degrees: float) -> void:
	var tween := _restart_tween()
	tween.tween_property(self, "rotation:y", _closed_rotation_y + deg_to_rad(degrees) * _push_side(by), 0.05)
	tween.tween_property(self, "rotation:y", _closed_rotation_y, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _restart_tween() -> Tween:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	return _tween


func _on_damaged(amount: float, by: Node3D) -> void:
	if is_broken:
		return
	health -= amount
	Sfx.play_at(self, "door_bang", global_position + Vector3.UP, -3.0)
	if health <= 0.0:
		_break(by)
		return
	var shake := create_tween()
	shake.tween_property($Panel, "position:z", 0.04, 0.05)
	shake.tween_property($Panel, "position:z", 0.0, 0.1)


# Cửa đổ nằm xuống sàn, ngã về phía đối diện với bên tấn công.
func _break(by: Node3D) -> void:
	is_broken = true
	Sfx.play_at(self, "smash", global_position + Vector3.UP)
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	_interactable.queue_free()
	var fall := -1.0 if to_local(by.global_position).z >= 0.0 else 1.0
	is_jammed = false
	_restart_tween().tween_property(self, "rotation:x", fall * PI / 2.0, 0.35).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(self, "position:y", position.y + 0.04, 0.35)


func _update_prompt() -> void:
	if is_jammed:
		_interactable.prompt = "Cửa kẹt: đạp cửa (hoặc Shift chạy húc vào)"
		return
	_interactable.prompt = "Đóng cửa" if is_open else "Mở cửa"
