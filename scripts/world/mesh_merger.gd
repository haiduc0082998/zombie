class_name MeshMerger
extends RefCounted
## Gộp nhiều mesh thành một mesh một bề mặt dùng vật liệu chung `solid.gdshader`, để cả món chỉ tốn một lượt vẽ.
## Màu lấy theo thứ tự: màu ép buộc của phần đó, màu đỉnh có sẵn, rồi màu vật liệu.

## Alpha của màu đỉnh, xem shaders/solid.gdshader.
const MATTE := 1.0
const METAL := 0.5
const GLOW := 0.0
const MATERIAL_PATH := "res://assets/items/solid.tres"
## Phần không ép màu.
const KEEP := Color(-1, -1, -1)

var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()


func add(mesh: Mesh, at := Transform3D.IDENTITY, color := KEEP, material: Material = null) -> void:
	var normal_basis := at.basis.inverse().transposed()
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var directions: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var tints: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] else PackedColorArray()
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] else PackedInt32Array(range(points.size()))
		var tint := color
		if color == KEEP and tints.is_empty():
			tint = _color_of(material if material else mesh.surface_get_material(surface))
		for i in indices:
			_vertices.append(at * points[i])
			_normals.append((normal_basis * directions[i]).normalized())
			_colors.append(tint if tint != KEEP else tints[i])


func box(size: Vector3, at: Vector3, color: Color) -> void:
	var shape := BoxMesh.new()
	shape.size = size
	add(shape, Transform3D(Basis.IDENTITY, at), color)


## Đa giác lồi phẳng; tự đảo thứ tự đỉnh cho mặt trước quay về phía `normal`.
func add_polygon(points: Array, normal: Vector3, at: Transform3D, color: Color) -> void:
	var is_flipped: bool = (points[1] - points[0]).cross(points[2] - points[0]).dot(normal) > 0.0
	for i in range(1, points.size() - 1):
		for index: int in ([0, i + 1, i] if is_flipped else [0, i, i + 1]):
			_vertices.append(at * points[index])
			_normals.append((at.basis * normal).normalized())
			_colors.append(color)


func commit() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, load(MATERIAL_PATH))
	return mesh


static func _color_of(material: Material) -> Color:
	var standard := material as StandardMaterial3D
	if standard == null:
		return Color.WHITE
	var is_glowing := standard.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
	return Color(standard.albedo_color, GLOW if is_glowing else MATTE)
