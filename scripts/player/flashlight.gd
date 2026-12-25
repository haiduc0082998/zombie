class_name Flashlight
extends SpotLight3D
## Đèn pin của người chơi. Bật lên thì trời tối hay sương mù cũng không che được bạn khỏi mắt zombie.


func _ready() -> void:
	visible = false


func toggle() -> void:
	visible = not visible
