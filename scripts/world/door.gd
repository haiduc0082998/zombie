extends AnimatableBody3D
## Cửa bản lề. Gốc tọa độ của node là trục bản lề; cửa mở ra xa người chơi.

@export var open_angle_degrees := 90.0
@export var duration := 0.45

var is_open := false

var _closed_transform: Transform3D
var _closed_rotation_y: float
var _tween: Tween

@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	_closed_transform = global_transform
	_closed_rotation_y = rotation.y
	_interactable.interacted.connect(_on_interacted)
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


func _update_prompt() -> void:
	_interactable.prompt = "Đóng cửa" if is_open else "Mở cửa"
