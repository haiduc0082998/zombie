class_name WallData
extends Resource
## Các đoạn tường phá được của một công trình, dùng chung cho mọi bản đặt trong thành phố.
## Hộp thứ i trong `mesh` là đoạn thứ i. Tạo bằng tools/build_city.gd.

@export var centers: PackedVector3Array = []
@export var sizes: PackedVector3Array = []
@export var colors: PackedColorArray = []
## Giá trị BreakableWalls.Kind.
@export var kinds: PackedByteArray = []
@export var mesh: ArrayMesh


func add(center: Vector3, size: Vector3, color: Color, kind: int) -> void:
	centers.append(center)
	sizes.append(size)
	colors.append(color)
	kinds.append(kind)
