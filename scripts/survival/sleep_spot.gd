class_name SleepSpot
extends Interactable
## Gắn làm con trực tiếp của giường để người chơi ngủ được, xem Sleep.


func _init() -> void:
	prompt = "Ngủ"


func interact(by: Node3D) -> void:
	super(by)
	if by is Player:
		Sleep.start(by, get_parent())
