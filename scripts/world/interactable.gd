class_name Interactable
extends Node
## Gắn làm con trực tiếp của một physics body để người chơi tương tác được với nó.
## Vật thể chủ lắng nghe signal `interacted` và tự xử lý.

signal interacted(by: Node3D)

## Chữ hiện trên HUD khi người chơi nhìn vào.
@export var prompt := "Tương tác"


func interact(by: Node3D) -> void:
	interacted.emit(by)


static func find_on(body: Node) -> Interactable:
	if body == null:
		return null
	for child in body.get_children():
		if child is Interactable:
			return child
	return null
