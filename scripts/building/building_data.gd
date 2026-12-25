class_name BuildingData
extends Resource
## Định nghĩa một công trình đặt được. Mỗi loại là một file .tres trong resources/buildings/.

@export var id: StringName
@export var display_name := ""
@export_multiline var description := ""
@export var scene: PackedScene
## Hình xem trước khi đặt.
@export var mesh: Mesh
## Kích thước chiếm chỗ; gốc tọa độ ở giữa mặt đáy.
@export var size := Vector3.ONE
@export var cost: Dictionary[ItemData, int] = {}
