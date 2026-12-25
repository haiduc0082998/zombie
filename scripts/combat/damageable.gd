class_name Damageable
extends Node
## Gắn làm con trực tiếp của một physics body để nó nhận sát thương.
## Vật thể chủ lắng nghe signal `damaged` và tự xử lý.

signal damaged(amount: float, by: Node3D)

## Trúng từ độ cao này trở lên (tọa độ cục bộ của body) tính là trúng đầu. 0 = không có đầu.
@export var head_height := 0.0
@export var head_multiplier := 4.0


func apply_damage(amount: float, by: Node3D) -> void:
	damaged.emit(amount, by)


## Gây sát thương tại một điểm cụ thể, có tính trúng đầu.
func apply_damage_at(point: Vector3, amount: float, by: Node3D) -> void:
	var body: Node3D = get_parent()
	if head_height > 0.0 and body.to_local(point).y >= head_height:
		amount *= head_multiplier
	apply_damage(amount, by)


static func find_on(body: Node) -> Damageable:
	if body == null:
		return null
	for child in body.get_children():
		if child is Damageable:
			return child
	return null
