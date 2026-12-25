extends AnimatableBody3D
## Ngăn kéo trượt theo trục +Z cục bộ. Đồ bên trong là các Pickup đặt làm con của ngăn kéo.

@export var slide_distance := 0.35
@export var duration := 0.3

var is_open := false

var _closed_z: float
var _tween: Tween

@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	_closed_z = position.z
	_interactable.interacted.connect(_on_interacted)
	_update_prompt()


func _on_interacted(_by: Node3D) -> void:
	is_open = not is_open
	var target := _closed_z + (slide_distance if is_open else 0.0)
	if _tween:
		_tween.kill()
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(self, "position:z", target, duration).set_trans(Tween.TRANS_SINE)
	_update_prompt()


func _update_prompt() -> void:
	_interactable.prompt = "Đóng ngăn kéo" if is_open else "Mở ngăn kéo"
