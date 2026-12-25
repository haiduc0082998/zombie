class_name Damageable
extends Node
## Gắn làm con trực tiếp của một physics body để nó nhận sát thương.
## Vật thể chủ lắng nghe signal `damaged` và tự xử lý.

signal damaged(amount: float, by: Node3D)


func apply_damage(amount: float, by: Node3D) -> void:
	damaged.emit(amount, by)


static func find_on(body: Node) -> Damageable:
	if body == null:
		return null
	for child in body.get_children():
		if child is Damageable:
			return child
	return null
