extends SceneTree
## Đổi tán cây và bụi rậm từ hộp vuông sang khối nhiều mặt tam giác, ngay trong mesh đã dựng.
## Chỉ đổi hình vẽ: vị trí cây, va chạm và navmesh giữ nguyên, nên không phải dựng lại thành phố.
## tools/build_city.gd cũng gọi round_leaves() khi lưu mesh. Chạy lại nhiều lần không sao: hộp đã đổi thì không còn khớp.
## Chạy riêng: godot --headless --path . --script res://tools/leaf_rounder.gd

const FOLDER := "res://assets/city/"
const PREFIXES: Array[String] = ["props_", "decor_", "far_"]
## Tỉ lệ cao / rộng mà các script dựng dùng cho tán cây (0.75), bụi (0.7) và cây ăn quả (0.6).
const RATIOS: Array[float] = [0.75, 0.7, 0.6]
const MIN_SIZE := 0.45
## Tán to hơn cỡ này mới đáng chia nhỏ thêm một lần.
const FINE_SIZE := 1.2
const SWELL := 1.16
const VERTICES := BoxMesher.VERTICES_PER_BOX


func _init() -> void:
	var changed := 0
	for file in DirAccess.get_files_at(FOLDER):
		if not is_leafy(file):
			continue
		var path := FOLDER + file
		var mesh := load(path) as ArrayMesh
		var rounded := round_leaves(mesh, file.begins_with("far_"))
		if rounded == mesh:
			continue
		var uid := ResourceLoader.get_resource_uid(path)
		var error := ResourceSaver.save(rounded, path, ResourceSaver.FLAG_COMPRESS)
		if error != OK:
			push_error("Không lưu được %s: %s" % [path, error_string(error)])
			quit(1)
			return
		if uid != ResourceUID.INVALID_ID:
			ResourceSaver.set_uid(path, uid)
		changed += 1
	print("Đã bo tán lá trong %d mesh" % changed)
	quit()


static func is_leafy(file: String) -> bool:
	return PREFIXES.any(func(prefix: String) -> bool: return file.begins_with(prefix))


## Trả về chính `mesh` nếu không có tán lá nào.
static func round_leaves(mesh: ArrayMesh, is_far: bool) -> ArrayMesh:
	if mesh == null or mesh.get_surface_count() != 1:
		return mesh
	var arrays := mesh.surface_get_arrays(0)
	if arrays[Mesh.ARRAY_COLOR] == null or arrays[Mesh.ARRAY_INDEX] != null:
		return mesh
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var result := BoxMesher.new()
	var kept := 0
	var i := 0
	while i + VERTICES <= vertices.size():
		var axes := _leaf_axes(vertices, colors[i], i)
		if axes.is_empty():
			i += 3
			continue
		_copy(result, vertices, normals, colors, kept, i)
		var basis := Basis(axes[0], axes[1], axes[2])
		# Màu gốc nằm ở mặt bên (mặt trên và mặt dưới đã bị BoxMesher chỉnh sáng tối).
		result.add_blob(basis * SWELL, axes[3], colors[i], 1 if not is_far and axes[0].length() * 2.0 > FINE_SIZE else 0)
		i += VERTICES
		kept = i
	if kept == 0:
		return mesh
	_copy(result, vertices, normals, colors, kept, vertices.size())
	var rounded := result.commit(mesh.surface_get_material(0))
	rounded.resource_name = mesh.resource_name
	return rounded


static func _copy(to: BoxMesher, vertices: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray, from: int, end: int) -> void:
	to.vertices.append_array(vertices.slice(from, end))
	to.normals.append_array(normals.slice(from, end))
	to.colors.append_array(colors.slice(from, end))


# [nửa trục X, Y, Z, tâm] nếu 36 đỉnh từ `at` là một hộp lá; rỗng nếu không phải.
static func _leaf_axes(vertices: PackedVector3Array, color: Color, at: int) -> Array[Vector3]:
	if color.g <= color.r or color.g <= color.b:
		return []
	var axes: Array[Vector3] = []
	var center := Vector3.ZERO
	for axis in 3:
		# Đỉnh 0 và 2 của mỗi mặt nằm đối chéo, trung điểm là tâm mặt.
		var low := (vertices[at + axis * 12] + vertices[at + axis * 12 + 2]) / 2.0
		var high := (vertices[at + axis * 12 + 6] + vertices[at + axis * 12 + 8]) / 2.0
		var middle := (low + high) / 2.0
		if axis == 0:
			center = middle
		elif not middle.is_equal_approx(center) and middle.distance_to(center) > 0.01:
			return []
		axes.append((high - low) / 2.0)
	var width := axes[0].length() * 2.0
	if width < MIN_SIZE or absf(width - axes[2].length() * 2.0) > 0.01:
		return []
	var ratio := axes[1].length() * 2.0 / width
	if not RATIOS.any(func(known: float) -> bool: return absf(known - ratio) < 0.006):
		return []
	axes.append(center)
	return axes
