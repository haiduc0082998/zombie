extends AnimatableBody3D
## Cửa bản lề. Gốc tọa độ của node là trục bản lề; cửa mở ra xa người chơi.
## Zombie hoặc đạn có thể phá sập cửa.

@export var open_angle_degrees := 90.0
@export var duration := 0.45
@export var health := 100.0

var is_open := false
var is_broken := false

var _closed_transform: Transform3D
var _closed_rotation_y: float
var _tween: Tween

@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	_closed_transform = global_transform
	_closed_rotation_y = rotation.y
	_interactable.interacted.connect(_on_interacted)
	$Damageable.damaged.connect(_on_damaged)
	_update_prompt()


func _on_interacted(by: Node3D) -> void:
	is_open = not is_open
	var target := _closed_rotation_y
	if is_open:
		var local := _closed_transform.affine_inverse() * by.global_position
		target += deg_to_rad(open_angle_degrees) * (1.0 if local.z >= 0.0 else -1.0)
	if _tween:
		_tween.kill()
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(self, "rotation:y", target, duration).set_trans(Tween.TRANS_SINE)
	_update_prompt()


func _on_damaged(amount: float, by: Node3D) -> void:
	if is_broken:
		return
	health -= amount
	if health <= 0.0:
		_break(by)
		return
	var shake := create_tween()
	shake.tween_property($Panel, "position:z", 0.04, 0.05)
	shake.tween_property($Panel, "position:z", 0.0, 0.1)


# Cửa đổ nằm xuống sàn, ngã về phía đối diện với bên tấn công.
func _break(by: Node3D) -> void:
	is_broken = true
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	_interactable.queue_free()
	var fall := -1.0 if to_local(by.global_position).z >= 0.0 else 1.0
	if _tween:
		_tween.kill()
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(self, "rotation:x", fall * PI / 2.0, 0.35).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(self, "position:y", position.y + 0.04, 0.35)


func _update_prompt() -> void:
	_interactable.prompt = "Đóng cửa" if is_open else "Mở cửa"
