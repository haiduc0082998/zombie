class_name BuildingPiece
extends Node
## Gắn làm con trực tiếp của body công trình, cạnh node Damageable: giữ độ bền và cho phép tháo dỡ.

signal destroyed

const GROUP := "building_pieces"

@export var max_health := 150.0

## null = đồ có sẵn trên bản đồ, không tháo dỡ được.
var data: BuildingData
var health := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	health = max_health
	(get_parent().get_node("Damageable") as Damageable).damaged.connect(_on_damaged)


## Tìm công trình chứa body này (body có thể là phần con, như cánh cửa của cổng).
static func find_for(body: Node) -> BuildingPiece:
	while body:
		for child in body.get_children():
			if child is BuildingPiece:
				return child
		body = body.get_parent()
	return null


func _on_damaged(amount: float, _by: Node3D) -> void:
	if health <= 0.0:
		return
	health -= amount
	if health <= 0.0:
		destroyed.emit()
		get_parent().queue_free()
