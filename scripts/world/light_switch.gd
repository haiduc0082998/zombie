extends StaticBody3D
## Công tắc bật/tắt một đèn.

@export var light: Light3D

@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	_interactable.interacted.connect(_on_interacted)
	_update_prompt()


func _on_interacted(_by: Node3D) -> void:
	light.visible = not light.visible
	_update_prompt()


func save_state() -> Variant:
	return {"on": light.visible}


func load_state(state: Dictionary) -> void:
	light.visible = state["on"]
	_update_prompt()


func _update_prompt() -> void:
	_interactable.prompt = "Tắt đèn" if light.visible else "Bật đèn"
