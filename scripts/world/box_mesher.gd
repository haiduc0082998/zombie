class_name BoxMesher
extends RefCounted
## Gộp nhiều hộp màu thành một mesh. Mỗi hộp luôn chiếm đúng VERTICES_PER_BOX đỉnh liên tiếp.

const VERTICES_PER_BOX := 36
## Đỉnh sát sàn tối đi, mặt trên sáng hơn: bóng tiếp xúc giả, không tốn gì khi vẽ.
const GROUND_SHADE := 0.68
const SHADE_HEIGHT := 0.3
const MIN_SHADED_HEIGHT := 0.6
const CORNERS: Array[Vector2] = [
	Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1)]

var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()


func add_box(size: Vector3, at: Vector3, color: Color, basis := Basis.IDENTITY) -> void:
	var half := size / 2.0
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			var normal := Vector3.ZERO
			normal[axis] = side
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = 1.0
			var v := normal.cross(u)
			for pair in CORNERS:
				vertices.append(basis * ((normal + u * pair.x + v * pair.y) * half) + at)
				normals.append(basis * normal)
				var corner := vertices[-1]
				var shade := 1.0
				if normals[-1].y > 0.9:
					shade = 1.06
				elif normals[-1].y < -0.9:
					shade = 0.75
				elif size.y >= MIN_SHADED_HEIGHT and corner.y < SHADE_HEIGHT and corner.y < at.y:
					shade = GROUND_SHADE
				colors.append(Color(color.r * shade, color.g * shade, color.b * shade).clamp())


## Một lá cỏ hình tam giác, thấy được từ hai phía. Pháp tuyến hướng lên để cả bụi sáng đều.
func add_blade(base: Vector3, side: Vector3, tip: Vector3, color: Color) -> void:
	for corner: Vector3 in [base - side, base + side, tip, base + side, base - side, tip]:
		vertices.append(corner)
		normals.append(Vector3.UP)
		colors.append(color if corner == tip else color.darkened(0.4))


## null nếu chưa có hộp nào.
func commit(material: Material) -> ArrayMesh:
	if vertices.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	return from_arrays(arrays, material)


static func from_arrays(arrays: Array, material: Material) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	return mesh
