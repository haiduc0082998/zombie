extends StaticBody3D
## Đèn tự sáng khi có máy phát điện đang chạy ở gần.

const CHECK_INTERVAL := 0.5

var _check_left := 0.0

@onready var _light: Light3D = $Light


func _physics_process(delta: float) -> void:
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_INTERVAL
		_light.visible = PowerGenerator.is_powered(self)
