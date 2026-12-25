class_name Damageable
extends Node
## Gắn làm con trực tiếp của một physics body để nó nhận sát thương.
## Vật thể chủ lắng nghe signal `damaged` và tự xử lý.

signal damaged(amount: float, by: Node3D)
## Như `damaged` nhưng kèm chỗ trúng, dành cho tường: `amount` là sức phá, `is_heavy` = đập được gạch.
signal struck(point: Vector3, amount: float, is_heavy: bool, by: Node3D)

## Trúng từ độ cao này trở lên (tọa độ cục bộ của body) tính là trúng đầu. 0 = không có đầu.
@export var head_height := 0.0
@export var head_multiplier := 4.0
## Trúng thì HUD hiện dấu trúng đích.
@export var shows_hit_marker := true


func apply_damage(amount: float, by: Node3D) -> void:
	damaged.emit(amount, by)


## Gây sát thương tại một điểm cụ thể, có tính trúng đầu. `wall_damage` < 0 nghĩa là bằng `amount`.
func apply_damage_at(point: Vector3, amount: float, by: Node3D, wall_damage := -1.0, is_heavy := false) -> void:
	struck.emit(point, amount if wall_damage < 0.0 else wall_damage, is_heavy, by)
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
