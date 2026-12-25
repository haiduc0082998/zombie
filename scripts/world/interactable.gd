class_name Interactable
extends Node
## Gắn làm con trực tiếp của một physics body để người chơi tương tác được với nó.
## Vật thể chủ lắng nghe signal `interacted` và tự xử lý.

signal interacted(by: Node3D)

## Chữ hiện trên HUD khi người chơi nhìn vào.
@export var prompt := "Tương tác"


func interact(by: Node3D) -> void:
	interacted.emit(by)


## Người đi bộ (không phải người chơi) tự mở cánh cửa vừa va phải.
static func open_door_in_way(mover: CharacterBody3D) -> void:
	for i in mover.get_slide_collision_count():
		var body := mover.get_slide_collision(i).get_collider() as Node
		if "is_open" in body and not body.is_open and find_on(body):
			find_on(body).interact(mover)


static func find_on(body: Node) -> Interactable:
	if body == null:
		return null
	for child in body.get_children():
		if child is Interactable:
			return child
	return null
