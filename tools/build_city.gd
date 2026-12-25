extends SceneTree
## Dựng thành phố thành scene: scenes/city/*.tscn và assets/city/*. Mở city.tscn trong editor để xem.
## CHẠY LẠI SẼ GHI ĐÈ mọi chỉnh tay trong scenes/city/. Cách chạy:
##   godot --headless --path . --script res://tools/build_city.gd
## Quy ước: nhà có gốc ở giữa nền, mặt tiền hướng +Z. Đơn vị là mét.

const PITCH := 34.0
const BLOCK := 26.0
const WALL := 0.2
const FLOOR_Y := 0.035
const DOOR := [1.0, 0.0, 2.1]
const WIDE_DOOR := [2.2, 0.0, 2.4]
const WINDOW := [1.4, 1.0, 2.1]
const STOREY := 3.2
## Chữ cái = loại khu phố, xem _build_block(). Người chơi bắt đầu trong tòa nhà ở Z.
const LAYOUT: Array[String] = ["TAWTH", "AMTCB", "HZKPT", "KGSAW", "XTRMK"]
## Biển hiệu: chữ, độ cao, độ lùi ra trước so với tâm nhà.
const SIGNS: Dictionary[String, Array] = {
	"bank": ["NGÂN HÀNG", 4.9, 7.63], "gunshop": ["SÚNG & ĐẠN", 3.0, 4.72], "grocery": ["TẠP HÓA", 3.0, 4.72],
	"market": ["SIÊU THỊ", 3.7, 7.8], "police": ["CẢNH SÁT", 3.0, 6.78], "clinic": ["PHÒNG KHÁM", 2.45, 4.65],
	"school": ["TRƯỜNG HỌC", 2.95, 7.62], "home_tower": ["CHUNG CƯ", 2.75, 6.62],
}

const ASPHALT := Color(0.24, 0.23, 0.23)
const SIDEWALK := Color(0.5, 0.47, 0.42)
const DUST := Color(0.52, 0.43, 0.31)
const CONCRETE := Color(0.6, 0.57, 0.52)
const DARK := Color(0.13, 0.13, 0.15)
const WOOD := Color(0.45, 0.31, 0.19)
const METAL := Color(0.45, 0.47, 0.5)
const ROCK := Color(0.47, 0.37, 0.27)
const PALM := Color(0.27, 0.38, 0.17)
const GRASS := Color(0.33, 0.42, 0.2)
const LEAF := Color(0.26, 0.4, 0.18)
## Tâm mặt bàn để đồ khởi đầu, tính từ sàn căn hộ tầng 4.
const HOME_TABLE := Vector3(4.4, 0.75, 1.5)
const GLASS := Color(0.2, 0.3, 0.38)

var _material: StandardMaterial3D
var _random := RandomNumberGenerator.new()
var _footprints: Array[Rect2] = []
var _spawns: PackedVector3Array = []
var _start := Transform3D.IDENTITY


func _initialize() -> void:
	_run()


func _run() -> void:
	_random.seed = 2026
	for folder in ["res://assets/city", "res://scenes/city/containers"]:
		DirAccess.make_dir_recursive_absolute(folder)
	_material = StandardMaterial3D.new()
	_material.vertex_color_use_as_albedo = true
	_material.vertex_color_is_srgb = true
	_material.roughness = 1.0
	ResourceSaver.save(_material, "res://assets/city/vertex_color.tres")
	_material = load("res://assets/city/vertex_color.tres")
	_build_containers()
	_build_buildings()
	await _build_city()
	quit()


# --- Gộp khối: nhiều hộp thành một mesh (một lần vẽ) kèm khối va chạm ---

class Kit:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var shapes: Array[Array] = []
	## Độ cao sàn cho wall(), để dựng tường các tầng trên.
	var base := 0.0

	func box(size: Vector3, at: Vector3, color: Color, solid := true, angles := Vector3.ZERO) -> void:
		var basis := Basis.from_euler(angles * PI / 180.0)
		var half := size / 2.0
		for axis in 3:
			for side: float in [-1.0, 1.0]:
				var normal := Vector3.ZERO
				normal[axis] = side
				var u := Vector3.ZERO
				u[(axis + 1) % 3] = 1.0
				var v := normal.cross(u)
				var corners: Array[Vector3] = []
				for pair: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1)]:
					corners.append((normal + u * pair.x + v * pair.y) * half)
				for corner in corners:
					vertices.append(basis * corner + at)
					normals.append(basis * normal)
					colors.append(color)
		if solid:
			shapes.append([size, at, basis])

	## Tường dọc theo trục từ a tới b, chừa lỗ. Mỗi lỗ: [vị trí tính từ a, rộng, đáy, đỉnh].
	func wall(a: Vector2, b: Vector2, height: float, color: Color, holes: Array = []) -> void:
		var length := a.distance_to(b)
		var along := (b - a) / length
		var cursor := 0.0
		var sorted := holes.duplicate()
		sorted.sort_custom(func(first: Array, second: Array) -> bool: return first[0] < second[0])
		for hole: Array in sorted:
			var left: float = hole[0] - hole[1] / 2.0
			_piece(a, along, cursor, left, 0.0, height, color)
			_piece(a, along, left, left + hole[1], 0.0, hole[2], color)
			_piece(a, along, left, left + hole[1], hole[3], height, color)
			cursor = left + hole[1]
		_piece(a, along, cursor, length, 0.0, height, color)

	func _piece(a: Vector2, along: Vector2, from: float, to: float, bottom: float, top: float, color: Color) -> void:
		if to - from < 0.01 or top - bottom < 0.01:
			return
		var middle := a + along * (from + to) / 2.0
		var size := Vector3(absf(along.x) * (to - from), top - bottom, absf(along.y) * (to - from))
		size.x = maxf(size.x, 0.2)
		size.z = maxf(size.z, 0.2)
		box(size, Vector3(middle.x, base + (bottom + top) / 2.0, middle.y), color)


func _save_mesh(kit: Kit, mesh_name: String) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = kit.vertices
	arrays[Mesh.ARRAY_NORMAL] = kit.normals
	arrays[Mesh.ARRAY_COLOR] = kit.colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _material)
	var path := "res://assets/city/%s.res" % mesh_name
	ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	return load(path)


func _add(parent: Node, child: Node, child_name: String, scene_root: Node) -> void:
	child.name = child_name
	parent.add_child(child, true)
	child.owner = scene_root


func _add_shapes(kit: Kit, body: StaticBody3D, scene_root: Node) -> void:
	for shape_data in kit.shapes:
		var shape := BoxShape3D.new()
		shape.size = shape_data[0]
		var node := CollisionShape3D.new()
		node.shape = shape
		node.transform = Transform3D(shape_data[2], shape_data[1])
		_add(body, node, "Shape", scene_root)


func _add_static(kit: Kit, mesh_name: String, scene_root: Node3D) -> void:
	var mesh := MeshInstance3D.new()
	mesh.mesh = _save_mesh(kit, mesh_name)
	_add(scene_root, mesh, "Mesh", scene_root)
	var body := StaticBody3D.new()
	body.add_to_group("nav_source", true)
	_add(scene_root, body, "Body", scene_root)
	_add_shapes(kit, body, scene_root)


func _save_scene(scene_root: Node, path: String) -> void:
	var packed := PackedScene.new()
	packed.pack(scene_root)
	var error := ResourceSaver.save(packed, path)
	if error:
		push_error("Không lưu được " + path)
	scene_root.free()


func _instance(path: String) -> Node3D:
	return (load(path) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)


# --- Đồ lục được ---

func _build_containers() -> void:
	var kit := Kit.new()
	kit.box(Vector3(0.95, 1.9, 0.5), Vector3(0, 0.95, 0), WOOD)
	for x: float in [-0.23, 0.23]:
		kit.box(Vector3(0.43, 1.75, 0.03), Vector3(x, 0.97, 0.26), WOOD.lightened(0.12), false)
		kit.box(Vector3(0.03, 0.16, 0.03), Vector3(x * 0.25, 1.0, 0.285), DARK, false)
	_save_container(kit, "wardrobe", "tủ quần áo")

	kit = Kit.new()
	kit.box(Vector3(1.6, 0.86, 0.6), Vector3(0, 0.43, 0), Color(0.68, 0.64, 0.55))
	kit.box(Vector3(1.66, 0.05, 0.66), Vector3(0, 0.88, 0), DARK, false)
	for x: float in [-0.52, 0.0, 0.52]:
		kit.box(Vector3(0.47, 0.7, 0.03), Vector3(x, 0.45, 0.31), Color(0.78, 0.74, 0.65), false)
	_save_container(kit, "counter", "tủ bếp")

	kit = Kit.new()
	kit.box(Vector3(0.7, 1.75, 0.65), Vector3(0, 0.875, 0), Color(0.82, 0.83, 0.82))
	kit.box(Vector3(0.68, 0.02, 0.02), Vector3(0, 1.2, 0.33), DARK, false)
	kit.box(Vector3(0.03, 0.4, 0.04), Vector3(-0.27, 0.9, 0.345), METAL, false)
	_save_container(kit, "fridge", "tủ lạnh")

	kit = Kit.new()
	kit.box(Vector3(1.9, 1.7, 0.08), Vector3(0, 0.85, 0), METAL, false)
	for y: float in [0.12, 0.62, 1.12]:
		kit.box(Vector3(1.9, 0.05, 0.7), Vector3(0, y, 0), METAL.lightened(0.15), false)
		for i in 7:
			var side := 0.18 if i % 2 == 0 else -0.18
			kit.box(Vector3(0.16, 0.2 + 0.03 * (i % 3), 0.16), Vector3(-0.78 + i * 0.26, y + 0.13, side),
					Color.from_hsv(fmod(i * 0.17 + y, 1.0), 0.45, 0.6), false)
	kit.shapes.append([Vector3(1.9, 1.7, 0.7), Vector3(0, 0.85, 0), Basis()])
	_save_container(kit, "shelf", "kệ hàng")

	kit = Kit.new()
	kit.box(Vector3(1.2, 1.85, 0.5), Vector3(0, 0.925, 0), Color(0.3, 0.38, 0.45))
	for x: float in [-0.4, 0.0, 0.4]:
		kit.box(Vector3(0.36, 1.75, 0.02), Vector3(x, 0.93, 0.255), Color(0.36, 0.45, 0.53), false)
		kit.box(Vector3(0.2, 0.02, 0.02), Vector3(x, 1.6, 0.27), DARK, false)
	_save_container(kit, "locker", "tủ sắt")

	kit = Kit.new()
	kit.box(Vector3(0.9, 1.7, 0.4), Vector3(0, 0.85, 0), Color(0.86, 0.87, 0.86))
	kit.box(Vector3(0.3, 0.09, 0.02), Vector3(0, 1.25, 0.21), Color(0.75, 0.15, 0.15), false)
	kit.box(Vector3(0.09, 0.3, 0.02), Vector3(0, 1.25, 0.21), Color(0.75, 0.15, 0.15), false)
	_save_container(kit, "medical_cabinet", "tủ thuốc")

	kit = Kit.new()
	kit.box(Vector3(1.8, 0.08, 0.7), Vector3(0, 0.88, 0), WOOD, false)
	kit.box(Vector3(1.7, 0.84, 0.6), Vector3(0, 0.42, 0), Color(0.55, 0.2, 0.15), false)
	kit.box(Vector3(0.3, 0.12, 0.2), Vector3(-0.5, 0.98, 0), METAL, false)
	kit.box(Vector3(0.5, 0.05, 0.08), Vector3(0.3, 0.95, 0.1), METAL, false, Vector3(0, 25, 0))
	kit.shapes.append([Vector3(1.8, 0.95, 0.7), Vector3(0, 0.475, 0), Basis()])
	_save_container(kit, "workbench", "bàn dụng cụ")

	kit = Kit.new()
	kit.box(Vector3(1.0, 0.8, 1.0), Vector3(0, 0.4, 0), WOOD.lightened(0.1))
	for y: float in [0.08, 0.72]:
		kit.box(Vector3(1.05, 0.1, 1.05), Vector3(0, y, 0), WOOD, false)
	_save_container(kit, "box", "thùng gỗ")

	kit = Kit.new()
	kit.box(Vector3(1.4, 0.06, 0.7), Vector3(0, 0.74, 0), WOOD.lightened(0.15), false)
	for x: float in [-0.5, 0.5]:
		kit.box(Vector3(0.36, 0.7, 0.62), Vector3(x, 0.36, 0), WOOD, false)
	kit.shapes.append([Vector3(1.4, 0.77, 0.7), Vector3(0, 0.385, 0), Basis()])
	_save_container(kit, "desk", "bàn làm việc")

	kit = Kit.new()
	kit.box(Vector3(1.1, 0.45, 0.6), Vector3(0, 0.225, 0), Color(0.25, 0.3, 0.18))
	kit.box(Vector3(1.14, 0.08, 0.64), Vector3(0, 0.47, 0), Color(0.18, 0.22, 0.13), false)
	kit.box(Vector3(0.4, 0.12, 0.01), Vector3(0, 0.25, 0.305), Color(0.8, 0.75, 0.5), false)
	_save_container(kit, "military_crate", "thùng quân sự")

	kit = Kit.new()
	for row in 3:
		for i in 4 - row:
			kit.box(Vector3(2.0, 0.2, 0.22), Vector3(0.03 * row, 0.11 + row * 0.21, -0.36 + row * 0.12 + i * 0.24),
					WOOD.lightened(0.08 * (i % 3)), false)
	kit.shapes.append([Vector3(2.0, 0.65, 1.0), Vector3(0, 0.325, 0), Basis()])
	_save_container(kit, "wood_pile", "đống gỗ")

	kit = Kit.new()
	kit.box(Vector3(1.0, 1.5, 0.75), Vector3(0, 0.75, 0), Color(0.34, 0.37, 0.4))
	kit.box(Vector3(0.86, 1.36, 0.04), Vector3(0, 0.75, 0.38), Color(0.42, 0.45, 0.48), false)
	kit.box(Vector3(0.3, 0.05, 0.05), Vector3(0.15, 0.8, 0.42), Color(0.8, 0.68, 0.3), false)
	kit.box(Vector3(0.05, 0.3, 0.05), Vector3(0.15, 0.8, 0.42), Color(0.8, 0.68, 0.3), false)
	_save_container(kit, "safe", "két sắt")

	kit = Kit.new()
	kit.box(Vector3(1.8, 0.8, 0.5), Vector3(0, 0.4, 0), WOOD.darkened(0.2))
	kit.box(Vector3(1.8, 1.2, 0.06), Vector3(0, 1.4, -0.2), WOOD, false)
	for i in 3:
		kit.box(Vector3(1.0, 0.07, 0.05), Vector3(-0.15, 1.1 + i * 0.32, -0.13), DARK, false)
		kit.box(Vector3(0.35, 0.12, 0.05), Vector3(0.5, 1.07 + i * 0.32, -0.13), WOOD.darkened(0.4), false)
	kit.shapes.append([Vector3(1.8, 2.0, 0.12), Vector3(0, 1.0, -0.2), Basis()])
	_save_container(kit, "gun_rack", "giá súng")

	var colors: Array[Color] = [Color(0.5, 0.22, 0.17), Color(0.3, 0.38, 0.42), Color(0.55, 0.5, 0.38)]
	for i in colors.size():
		_save_container(_make_car(colors[i]), "car_%d" % i, "xe hỏng")


func _make_car(color: Color) -> Kit:
	var kit := Kit.new()
	kit.box(Vector3(1.75, 0.55, 4.1), Vector3(0, 0.6, 0), color, false)
	kit.box(Vector3(1.55, 0.5, 2.0), Vector3(0, 1.1, 0.25), DARK, false)
	kit.box(Vector3(1.6, 0.06, 1.8), Vector3(0, 1.38, 0.25), color.darkened(0.15), false)
	for x: float in [-0.8, 0.8]:
		for z: float in [-1.3, 1.3]:
			kit.box(Vector3(0.22, 0.6, 0.6), Vector3(x, 0.3, z), DARK, false)
			kit.box(Vector3(0.04, 0.12, 0.2), Vector3(x * 0.75, 0.65, z * 1.58), Color(0.8, 0.75, 0.6), false)
	kit.shapes.append([Vector3(1.8, 0.9, 4.1), Vector3(0, 0.45, 0), Basis()])
	kit.shapes.append([Vector3(1.6, 0.55, 2.0), Vector3(0, 1.13, 0.25), Basis()])
	return kit


func _save_container(kit: Kit, id: String, display_name: String) -> void:
	var body := StaticBody3D.new()
	body.name = id.to_pascal_case()
	body.set_script(load("res://scripts/loot/loot_container.gd"))
	body.set("display_name", display_name)
	body.add_to_group("nav_source", true)
	var mesh := MeshInstance3D.new()
	mesh.mesh = _save_mesh(kit, id)
	mesh.visibility_range_end = 80.0 if id.begins_with("car") else 45.0
	_add(body, mesh, "Mesh", body)
	_add_shapes(kit, body, body)
	var interactable := Node.new()
	interactable.set_script(load("res://scripts/world/interactable.gd"))
	_add(body, interactable, "Interactable", body)
	var inventory := Node.new()
	inventory.set_script(load("res://scripts/inventory/inventory.gd"))
	inventory.set("capacity", 18)
	_add(body, inventory, "Inventory", body)
	_save_scene(body, "res://scenes/city/containers/%s.tscn" % id)


# --- Nhà ---

## contents: [loại, x, z, góc quay, bảng đồ, độ cao sàn (tùy chọn)].
## doors: [x, z, góc quay, độ cao sàn, có thể kẹt (tùy chọn)] của cửa có cánh.
func _save_building(kit: Kit, id: String, contents: Array, doors: Array = []) -> void:
	var building := Node3D.new()
	building.name = id.to_pascal_case()
	_add_static(kit, id, building)
	for entry: Array in contents:
		var container := _instance("res://scenes/city/containers/%s.tscn" % entry[0])
		container.position = Vector3(entry[1], entry[5] if entry.size() > 5 else 0.0, entry[2])
		container.rotation_degrees.y = entry[3]
		container.set("table", load("res://resources/loot/%s.tres" % entry[4]))
		_add(building, container, (entry[0] as String).to_pascal_case(), building)
	for entry: Array in doors:
		var door := _instance("res://scenes/buildings/door.tscn")
		door.rotation_degrees.y = entry[2]
		door.position = Vector3(entry[0], entry[3] if entry.size() > 3 else 0.0, entry[1]) + door.basis * Vector3(-0.47, 0, 0)
		if entry.size() > 4:
			door.set("can_jam", entry[4])
		_add(building, door, "Door", building)
	if SIGNS.has(id):
		var sign_text := Label3D.new()
		sign_text.text = SIGNS[id][0]
		sign_text.font_size = 96
		sign_text.pixel_size = 0.006
		sign_text.outline_size = 16
		sign_text.modulate = Color(0.95, 0.92, 0.82)
		sign_text.visibility_range_end = 70.0
		sign_text.position = Vector3(-3.7 if id == "home_tower" else 0.0, SIGNS[id][1], SIGNS[id][2])
		_add(building, sign_text, "Sign", building)
	_save_scene(building, "res://scenes/city/%s.tscn" % id)


## Vỏ nhà hình hộp. Lỗ trên mỗi mặt: [vị trí tính từ góc trái (nhìn theo +X hoặc +Z), [rộng, đáy, đỉnh]].
func _shell(size: Vector3, color: Color, front: Array, back: Array, left: Array, right: Array, has_roof := true) -> Kit:
	var kit := Kit.new()
	var x := size.x / 2.0 - WALL / 2.0
	var z := size.z / 2.0 - WALL / 2.0
	kit.wall(Vector2(-x, z), Vector2(x, z), size.y, color, _holes(front))
	kit.wall(Vector2(-x, -z), Vector2(x, -z), size.y, color, _holes(back))
	kit.wall(Vector2(-x, -z), Vector2(-x, z), size.y, color.darkened(0.06), _holes(left))
	kit.wall(Vector2(x, -z), Vector2(x, z), size.y, color.darkened(0.06), _holes(right))
	kit.box(Vector3(size.x, 0.03, size.z), Vector3(0, FLOOR_Y - 0.015, 0), color.darkened(0.45), false)
	if has_roof:
		kit.box(Vector3(size.x + 0.5, 0.2, size.z + 0.5), Vector3(0, size.y + 0.1, 0), color.darkened(0.35))
	return kit


func _holes(list: Array) -> Array:
	return list.map(func(hole: Array) -> Array: return [hole[0], hole[1][0], hole[1][1], hole[1][2]])


func _build_buildings() -> void:
	var paints: Array[Color] = [Color(0.72, 0.62, 0.48), Color(0.58, 0.63, 0.62), Color(0.66, 0.44, 0.35)]
	for i in paints.size():
		var kit := _shell(Vector3(9, 3, 8), paints[i], [[2.4, DOOR], [6.6, WINDOW]], [[2.4, WINDOW], [6.6, WINDOW]],
				[[4.0, WINDOW]], [[4.0, WINDOW]])
		kit.wall(Vector2(0.6, -3.8), Vector2(0.6, 3.8), 3.0, paints[i].lightened(0.1), [[4.8, 1.1, 0.0, 2.2]])
		kit.box(Vector3(1.1, 0.06, 0.7), Vector3(-2.2, 0.74, -0.6), WOOD)
		kit.box(Vector3(0.12, 0.72, 0.5), Vector3(-2.2, 0.36, -0.6), WOOD)
		kit.box(Vector3(1.4, 0.4, 2.0), Vector3(3.4, 0.2, -2.6), Color(0.45, 0.42, 0.5))
		_save_building(kit, "house_%d" % i, [
			["counter", -2.4, -3.45, 0, "food"], ["fridge", -3.9, -3.4, 0, "food"],
			["wardrobe", 1.5, -3.5, 0, "home"], ["wardrobe" if i != 1 else "desk", 3.9, 1.6, -90, "home"],
			["box", -3.6, 0.8 + 0.4 * i, 90, "home"],
		], [[-2.0, 3.9, 0]])

	var garage := _shell(Vector3(10, 3.6, 8), Color(0.5, 0.48, 0.45), [[3.4, [3.4, 0.0, 2.8]], [8.2, DOOR]], [], [[4.0, WINDOW]], [])
	garage.box(Vector3(3.4, 0.4, 0.12), Vector3(-1.5, 3.05, 4.0), Color(0.6, 0.25, 0.18), false)
	_save_building(garage, "garage", [
		["workbench", -2.6, -3.4, 0, "garage"], ["shelf", 0.4, -3.4, 0, "garage"], ["locker", 4.5, -1.5, -90, "garage"],
		["car_1", -1.6, -0.3, 0, "garage"],
	], [[3.3, 3.9, 0]])

	var clinic := _shell(Vector3(11, 3.1, 9), Color(0.8, 0.82, 0.8), [[5.4, WIDE_DOOR], [2.0, WINDOW], [8.8, WINDOW]],
			[[2.6, WINDOW], [8.2, WINDOW]], [[4.4, WINDOW]], [[4.4, WINDOW]])
	clinic.wall(Vector2(-5.3, -0.6), Vector2(5.3, -0.6), 3.1, Color(0.7, 0.76, 0.76), [[2.6, 1.3, 0.0, 2.2], [8.0, 1.3, 0.0, 2.2]])
	clinic.wall(Vector2(0, -4.3), Vector2(0, -0.6), 3.1, Color(0.7, 0.76, 0.76))
	clinic.box(Vector3(1.4, 0.45, 0.2), Vector3(0, 2.75, 4.62), Color(0.75, 0.15, 0.15), false)
	clinic.box(Vector3(2.4, 1.0, 0.6), Vector3(-3.0, 0.5, 1.2), Color(0.75, 0.77, 0.76))
	for x: float in [-3.6, 3.4]:
		clinic.box(Vector3(0.9, 0.55, 1.9), Vector3(x, 0.28, -3.2), Color(0.55, 0.68, 0.7))
	_save_building(clinic, "clinic", [
		["medical_cabinet", -1.6, -4.05, 0, "medical"], ["medical_cabinet", 1.2, -4.05, 0, "medical"],
		["medical_cabinet", 5.0, -2.0, -90, "medical"], ["desk", 4.0, 1.6, -90, "medical"], ["locker", -4.9, 2.6, 90, "home"],
	])

	for i in 2:
		_build_apartment(i)
	for i in 3:
		_build_skyscraper(i)
	_build_home_tower()
	_build_shops()

	var market := _shell(Vector3(21, 4, 15), Color(0.62, 0.3, 0.24), [[10.4, [3.2, 0.0, 2.6]], [4.5, [5.0, 0.8, 2.6]], [16.3, [5.0, 0.8, 2.6]]],
			[[17.0, DOOR]], [], [])
	market.box(Vector3(9, 1.0, 0.25), Vector3(0, 3.7, 7.65), Color(0.85, 0.78, 0.55), false)
	market.wall(Vector2(-10.3, -4.4), Vector2(10.3, -4.4), 4.0, Color(0.55, 0.5, 0.45), [[4.0, 1.4, 0.0, 2.3], [16.0, 1.4, 0.0, 2.3]])
	var goods := []
	for x: float in [-6.6, -2.2, 2.2, 6.6]:
		for z: float in [-1.6, 1.0]:
			goods.append(["shelf", x, z, 90, "food"])
	for x: float in [-7.0, 7.0]:
		market.box(Vector3(2.4, 0.95, 0.7), Vector3(x, 0.475, 5.0), Color(0.4, 0.42, 0.45))
	goods.append_array([["fridge", -9.8, -2.5, 90, "food"], ["fridge", -9.8, -1.5, 90, "food"], ["box", 0.0, -6.4, 0, "food"],
			["box", 2.0, -6.5, 15, "warehouse"], ["shelf", -4.0, -6.9, 0, "food"]])
	_save_building(market, "market", goods, [[6.6, -7.4, 0]])

	var police := _shell(Vector3(17, 3.4, 13), Color(0.42, 0.48, 0.56), [[8.4, WIDE_DOOR], [3.0, WINDOW], [13.8, WINDOW]],
			[[3.5, WINDOW]], [[4.0, WINDOW], [9.0, WINDOW]], [[9.0, WINDOW]])
	police.box(Vector3(5, 0.7, 0.2), Vector3(0, 3.0, 6.65), Color(0.16, 0.22, 0.42), false)
	var inside := Color(0.55, 0.58, 0.6)
	police.wall(Vector2(-8.3, 0.5), Vector2(8.3, 0.5), 3.4, inside, [[3.4, 1.3, 0.0, 2.2], [13.2, DOOR[0], DOOR[1], DOOR[2]]])
	police.wall(Vector2(1.6, -6.3), Vector2(1.6, 0.5), 3.4, inside)
	police.box(Vector3(4.0, 1.05, 0.6), Vector3(-0.6, 0.525, 2.6), WOOD)
	for z: float in [-5.4, -3.6]:
		police.box(Vector3(0.9, 0.5, 1.6), Vector3(-7.6, 0.25, z), Color(0.35, 0.36, 0.38))
	_save_building(police, "police", [
		["locker", 3.0, -6.1, 0, "police"], ["locker", 4.6, -6.1, 0, "police"], ["locker", 8.0, -3.4, -90, "police"],
		["military_crate", 5.4, -3.2, 0, "police"], ["desk", -3.0, -5.4, 0, "police"], ["desk", 6.6, 4.2, -90, "home"],
		["locker", -7.9, 4.0, 90, "police"],
	], [[4.9, 0.5, 0]])

	var warehouse := _shell(Vector3(21, 6, 16), Color(0.46, 0.33, 0.29), [[6.0, [4.0, 0.0, 3.6]], [15.0, [4.0, 0.0, 3.6]]],
			[[10.4, [2.0, 3.6, 5.0]]], [[8.0, [3.0, 3.6, 5.0]]], [[8.0, [3.0, 3.6, 5.0]]])
	for x: float in [-3.5, 3.5]:
		warehouse.box(Vector3(0.35, 6.0, 0.35), Vector3(x, 3.0, 0), METAL)
	_save_building(warehouse, "warehouse", [
		["wood_pile", -8.6, -5.5, 90, "lumber"], ["wood_pile", -8.6, -1.5, 90, "lumber"], ["box", -5.0, -6.6, 5, "warehouse"],
		["box", -3.7, -6.5, -8, "warehouse"], ["box", -1.0, -2.0, 20, "warehouse"], ["shelf", 2.5, -7.3, 0, "warehouse"],
		["shelf", 5.5, -7.3, 0, "warehouse"], ["box", 8.8, -4.0, 0, "warehouse"], ["box", 6.0, 1.0, 40, "warehouse"],
		["workbench", 9.6, 2.0, -90, "garage"],
	])

	var school := _shell(Vector3(22, 3.4, 15), Color(0.72, 0.6, 0.36), [[10.9, WIDE_DOOR], [3.0, WINDOW], [6.4, WINDOW], [15.4, WINDOW], [18.8, WINDOW]],
			[[4.0, WINDOW], [10.9, DOOR], [18.0, WINDOW]], [[3.6, WINDOW], [11.0, WINDOW]], [[3.6, WINDOW], [11.0, WINDOW]])
	var plaster := Color(0.68, 0.66, 0.58)
	for x: float in [-1.7, 1.7]:
		school.wall(Vector2(x, -7.3), Vector2(x, 7.3), 3.4, plaster, [[3.4, 1.2, 0.0, 2.2], [11.0, 1.2, 0.0, 2.2]])
	for side: float in [-1.0, 1.0]:
		school.wall(Vector2(minf(side * 10.8, side * 1.7), 0), Vector2(maxf(side * 10.8, side * 1.7), 0), 3.4, plaster)
		for z: float in [-5.6, 2.2]:
			for x: float in [4.2, 6.4, 8.6]:
				school.box(Vector3(0.9, 0.7, 0.5), Vector3(side * x, 0.35, z + 1.4), WOOD.lightened(0.2))
	_save_building(school, "school", [
		["desk", -6.2, -6.2, 0, "school"], ["desk", 6.2, -6.2, 0, "school"], ["wardrobe", -10.4, 5.6, 90, "school"],
		["wardrobe", 10.4, 5.6, -90, "school"], ["locker", -1.35, 0.0, 90, "school"], ["locker", 1.35, 0.0, -90, "school"],
		["medical_cabinet", 10.4, -1.2, -90, "medical"], ["shelf", -9.0, -0.6, 0, "school"],
	], [[-0.1, -7.4, 0]])


func _build_apartment(index: int) -> void:
	var color: Color = [Color(0.6, 0.53, 0.45), Color(0.5, 0.5, 0.53)][index]
	var kit := _shell(Vector3(11, 3, 11), color, [[5.4, WIDE_DOOR], [2.0, WINDOW], [8.8, WINDOW]], [[2.6, WINDOW], [8.2, WINDOW]],
			[[5.4, WINDOW]], [[5.4, WINDOW]])
	kit.wall(Vector2(-5.3, 0), Vector2(5.3, 0), 3.0, color.lightened(0.1), [[2.4, 1.2, 0.0, 2.2], [8.2, 1.2, 0.0, 2.2]])
	kit.wall(Vector2(0, -5.3), Vector2(0, 0), 3.0, color.lightened(0.1))
	# Các tầng trên chỉ là khối đặc có ô cửa sổ.
	var floors := 5 + index * 3
	var height := floors * 3.0
	kit.box(Vector3(11, height, 11), Vector3(0, 3.2 + height / 2.0, 0), color)
	kit.box(Vector3(11.4, 0.4, 11.4), Vector3(0, 3.4 + height, 0), color.darkened(0.3))
	for level in floors:
		var y := 4.7 + level * 3.0
		for offset: float in [-3.6, 0.0, 3.6]:
			var glass := DARK if (level + int(offset)) % 3 else Color(0.32, 0.3, 0.25)
			kit.box(Vector3(1.6, 1.4, 0.06), Vector3(offset, y, 5.51), glass, false)
			kit.box(Vector3(1.6, 1.4, 0.06), Vector3(offset, y, -5.51), glass, false)
			kit.box(Vector3(0.06, 1.4, 1.6), Vector3(5.51, y, offset), glass, false)
			kit.box(Vector3(0.06, 1.4, 1.6), Vector3(-5.51, y, offset), glass, false)
		kit.box(Vector3(2.4, 0.12, 0.9), Vector3(3.6, y - 0.9, 5.9), color.darkened(0.2), false)
	_save_building(kit, "apartment_%d" % index, [
		["counter", -2.0, -4.9, 0, "food"], ["wardrobe", -4.9, -2.0, 90, "home"], ["fridge", 0.6, -4.8, 0, "food"],
		["wardrobe", 4.9, -3.0, -90, "home"], ["desk", 4.6, 2.6, -90, "home"], ["box", -4.5, 4.2, 10, "home"],
	])


## Phần thân cao ốc phía trên: khối đặc, mỗi tầng một dải kính chạy quanh, nên rất nhẹ.
func _glass_body(kit: Kit, size: Vector2, bottom: float, floors: int, frame: Color, glass: Color) -> void:
	var height := floors * STOREY
	kit.box(Vector3(size.x, height, size.y), Vector3(0, bottom + height / 2.0, 0), frame)
	for level in floors:
		var tint := glass.lightened(0.05 * (level % 3))
		kit.box(Vector3(size.x + 0.05, 2.15, size.y + 0.05), Vector3(0, bottom + level * STOREY + 1.75, 0), tint, false)
	# Gờ đứng chia ô kính.
	var columns := roundi(size.x / 2.7)
	for i in range(1, columns):
		var x := -size.x / 2.0 + i * size.x / columns
		kit.box(Vector3(0.22, height, size.y + 0.2), Vector3(x, bottom + height / 2.0, 0), frame.lightened(0.08), false)
	var rows := roundi(size.y / 2.7)
	for i in range(1, rows):
		var z := -size.y / 2.0 + i * size.y / rows
		kit.box(Vector3(size.x + 0.2, height, 0.22), Vector3(0, bottom + height / 2.0, z), frame.lightened(0.08), false)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		kit.box(Vector3(0.5, height, 0.5), Vector3(corner.x * (size.x / 2.0 - 0.15), bottom + height / 2.0, corner.y * (size.y / 2.0 - 0.15)), frame.lightened(0.08), false)
	var top := bottom + height
	kit.box(Vector3(size.x + 0.4, 0.5, size.y + 0.4), Vector3(0, top + 0.25, 0), frame.darkened(0.25))
	kit.box(Vector3(size.x * 0.4, 1.8, size.y * 0.35), Vector3(size.x * 0.12, top + 1.4, 0), frame.darkened(0.1), false)
	kit.box(Vector3(1.4, 1.0, 1.4), Vector3(-size.x * 0.28, top + 1.0, size.y * 0.2), METAL, false)


func _build_skyscraper(index: int) -> void:
	var frame: Color = [Color(0.62, 0.64, 0.66), Color(0.3, 0.32, 0.36), Color(0.72, 0.66, 0.56)][index]
	var glass: Color = [GLASS, Color(0.16, 0.27, 0.3), Color(0.24, 0.29, 0.4)][index]
	var kit := _shell(Vector3(11, 3.6, 11), frame, [[5.4, WIDE_DOOR], [2.0, [2.2, 0.5, 2.9]], [8.8, [2.2, 0.5, 2.9]]],
			[[2.6, WINDOW], [8.2, WINDOW]], [[7.4, [3.0, 0.5, 2.9]]], [[7.4, [3.0, 0.5, 2.9]]])
	kit.wall(Vector2(-5.3, -1.2), Vector2(5.3, -1.2), 3.6, frame.lightened(0.12), [[2.4, 1.2, 0.0, 2.2], [8.2, 1.2, 0.0, 2.2]])
	kit.box(Vector3(3.0, 1.1, 0.7), Vector3(0, 0.55, 0.4), WOOD.darkened(0.15))
	for x: float in [-4.2, 4.2]:
		kit.box(Vector3(0.8, 0.42, 2.0), Vector3(x, 0.21, 2.4), Color(0.25, 0.3, 0.38))
	kit.box(Vector3(4.0, 0.15, 1.6), Vector3(0, 3.0, 6.2), frame.darkened(0.3), false)
	var floors: int = [9, 13, 17][index]
	_glass_body(kit, Vector2(11, 11), 3.8, floors, frame, glass)
	var top := 3.8 + floors * STOREY
	if index == 1:
		kit.box(Vector3(7.5, 6.0, 7.5), Vector3(0, top + 3.4, 0), glass, false)
	if index > 0:
		kit.box(Vector3(0.18, 9.0, 0.18), Vector3(-1.5, top + 8.0, 0), METAL, false)
	_save_building(kit, "skyscraper_%d" % index, [
		["desk", -4.0, -4.6, 0, "home"], ["locker", -1.0, -4.9, 0, "home"], ["box", 1.2, -4.4, 12, "warehouse"],
		["desk", 4.4, -3.4, -90, "home"], ["fridge", 2.8, -4.9, 0, "food"],
	])


## Tòa nhà khởi đầu: 4 tầng đi lại được, nối bằng cầu thang; ban công so le trước mặt để trèo xuống.
## Tầng 4 mặt trước là một căn hộ lớn (chỗ bắt đầu), chỉ có một cửa ra hành lang.
## Hành lang chạy dọc trục X ở giữa, cầu thang ở góc sau bên phải.
func _build_home_tower() -> void:
	var paint := Color(0.7, 0.67, 0.62)
	var inside := Color(0.74, 0.7, 0.6)
	var kit := Kit.new()
	kit.box(Vector3(15, 0.03, 13), Vector3(0, FLOOR_Y - 0.015, 0), paint.darkened(0.45), false)
	var contents := []
	var doors := []
	for level in 4:
		var y := level * STOREY
		kit.base = y
		var front := [[9.0, 1.4, 1.0, 2.1], [11.8, 1.4, 1.0, 2.1]]
		front.append_array([[3.7, 2.2, 0.0, 2.4]] if level == 0 else [[1.8, 1.4, 1.0, 2.1], [5.6, 1.4, 1.0, 2.1]])
		kit.wall(Vector2(-7.4, 6.4), Vector2(7.4, 6.4), STOREY, paint, front)
		kit.wall(Vector2(-7.4, -6.4), Vector2(7.4, -6.4), STOREY, paint, [[2.4, 1.4, 1.0, 2.1], [6.4, 1.4, 1.0, 2.1]])
		kit.wall(Vector2(-7.4, -6.4), Vector2(-7.4, 6.4), STOREY, paint.darkened(0.06), [[2.7, 1.4, 1.0, 2.1], [10.1, 1.4, 1.0, 2.1]])
		kit.wall(Vector2(7.4, -6.4), Vector2(7.4, 6.4), STOREY, paint.darkened(0.06), [[10.4, 1.4, 1.0, 2.1]])
		var is_home := level == 3
		var hall_doors := [[9.3, 1.0, 0.0, 2.1]]
		if not is_home:
			hall_doors.append([3.6, 2.4, 0.0, 2.4] if level == 0 else [3.3, 1.0, 0.0, 2.1])
			# Thấp hơn mặt sàn tầng trên để không lộ vệt giữa căn hộ lớn.
			kit.wall(Vector2(0, 1), Vector2(0, 6.3), STOREY - 0.1, inside)
		kit.wall(Vector2(-7.3, 1), Vector2(7.3, 1), STOREY, inside, hall_doors)
		kit.wall(Vector2(-7.3, -1), Vector2(3.6, -1), STOREY, inside, [[5.3, 1.0, 0.0, 2.1]])
		kit.wall(Vector2(3.6, -6.3), Vector2(3.6, -1), STOREY, inside)
		if level > 0:
			if not is_home:
				doors.append([-4.0, 1.0, 0, y])
			var slab := inside.darkened(0.4)
			kit.box(Vector3(11.0, 0.2, 12.8), Vector3(-1.9, y - 0.1, 0), slab)
			kit.box(Vector3(3.8, 0.2, 8.0), Vector3(5.5, y - 0.1, 2.4), slab)
		doors.append([2.0, 1.0, 0, y, not is_home])
		doors.append([-2.0, -1.0, 0, y])
		if level < 3:
			_stairs(kit, y)
		# Đồ đạc: phòng bên phải, bên trái và phía sau.
		kit.box(Vector3(1.4, 0.45, 2.0), Vector3(6.5, y + 0.225, 5.2), Color(0.35, 0.42, 0.52))
		kit.box(Vector3(1.4, 0.12, 0.5), Vector3(6.5, y + 0.5, 5.9), Color(0.85, 0.83, 0.78), false)
		contents.append_array([
			["wardrobe", 6.95, 2.2, -90, "home", y],
			["wardrobe", -6.95, -4.8, 90, "home", y], ["desk", 1.6, -5.9, 0, "home", y], ["box", 2.8, -2.0, 15, "home", y],
		])
		if is_home:
			_furnish_home(kit, y)
			contents.append_array([
				["fridge", -0.2, 1.55, 0, "food", y], ["counter", -1.8, 1.5, 0, "food", y], ["wardrobe", -4.2, 1.4, 0, "home", y],
			])
			continue
		contents.append_array([["fridge", 0.55, 2.0, 90, "food", y], ["counter", 0.5, 3.6, 90, "food", y]])
		if level > 0:
			kit.box(Vector3(1.4, 0.45, 2.0), Vector3(-6.4, y + 0.225, 5.2), Color(0.5, 0.36, 0.34))
			contents.append_array([["counter", -0.5, 4.4, -90, "food", y], ["wardrobe", -1.2, 1.4, 0, "home", y]])
		else:
			kit.box(Vector3(2.4, 1.05, 0.6), Vector3(-6.0, 0.525, 3.4), WOOD)
	kit.base = 0.0
	# Lan can chỗ thủng của cầu thang ở tầng trên cùng.
	kit.box(Vector3(1.9, 1.1, 0.12), Vector3(4.6, 3 * STOREY + 0.55, -1.55), METAL)
	# Ban công so le: rơi từng tầng một từ mép hở xuống ban công dưới.
	for level: int in [1, 2, 3]:
		var is_right := level != 2
		var x := 4.3 if is_right else 1.6
		var y := level * STOREY
		kit.box(Vector3(3.0, 0.15, 1.4), Vector3(x, y - 0.075, 7.2), paint.darkened(0.25))
		kit.box(Vector3(3.0, 0.9, 0.08), Vector3(x, y + 0.45, 7.86), METAL.darkened(0.2))
		kit.box(Vector3(0.08, 0.9, 1.4), Vector3(x + (1.46 if is_right else -1.46), y + 0.45, 7.2), METAL.darkened(0.2))
	kit.box(Vector3(3.4, 0.15, 1.6), Vector3(-3.7, 2.55, 7.2), paint.darkened(0.4), false)
	kit.box(Vector3(14.8, 0.2, 12.8), Vector3(0, 4 * STOREY - 0.1, 0), inside.darkened(0.2))
	_glass_body(kit, Vector2(15, 13), 4 * STOREY, 9, paint, GLASS)
	_save_building(kit, "home_tower", contents, doors)


## Bàn để đồ khởi đầu, bàn ăn, ghế dài và thảm của căn hộ người chơi.
func _furnish_home(kit: Kit, y: float) -> void:
	kit.box(Vector3(2.0, HOME_TABLE.y, 0.7), Vector3(HOME_TABLE.x, y + HOME_TABLE.y / 2.0, HOME_TABLE.z), WOOD)
	kit.box(Vector3(1.6, 0.75, 0.9), Vector3(-2.4, y + 0.375, 4.4), WOOD.lightened(0.1))
	kit.box(Vector3(0.9, 0.45, 2.2), Vector3(-6.8, y + 0.225, 3.8), Color(0.5, 0.36, 0.34))
	kit.box(Vector3(0.25, 0.45, 2.2), Vector3(-7.15, y + 0.65, 3.8), Color(0.44, 0.31, 0.29), false)
	kit.box(Vector3(2.0, 0.02, 2.6), Vector3(-5.2, y + 0.04, 3.8), Color(0.55, 0.45, 0.33), false)


## Hai vế thang ngược chiều, chiếu nghỉ ở giữa. Va chạm là mặt dốc trơn, bậc thang chỉ để nhìn.
func _stairs(kit: Kit, y: float) -> void:
	var run := 3.4
	var rise := STOREY / 2.0
	var angle := rad_to_deg(atan2(rise, run))
	var length := sqrt(run * run + rise * rise)
	var color := CONCRETE.darkened(0.15)
	for flight in 2:
		var x := 4.55 if flight == 0 else 6.45
		var slope := Vector3(angle if flight == 0 else -angle, 0, 0)
		var center := Vector3(x, y + rise * (flight + 0.5), -3.3) + Basis.from_euler(slope * PI / 180.0) * Vector3(0, -0.075, 0)
		kit.shapes.append([Vector3(1.8, 0.15, length), center, Basis.from_euler(slope * PI / 180.0)])
		for step in 8:
			var along := (step + 0.5) / 8.0
			var z := lerpf(-1.6, -5.0, along) if flight == 0 else lerpf(-5.0, -1.6, along)
			kit.box(Vector3(1.8, 0.2, run / 8.0), Vector3(x, y + rise * (flight + along) - 0.1, z), color.lightened(0.04 * (step % 2)), false)
	kit.box(Vector3(3.7, 0.15, 1.3), Vector3(5.5, y + rise - 0.075, -5.65), color)
	kit.box(Vector3(0.1, STOREY, 3.4), Vector3(5.5, y + STOREY / 2.0, -3.3), color.lightened(0.2))


func _build_shops() -> void:
	var stone := Color(0.74, 0.71, 0.64)
	var bank := _shell(Vector3(17, 5, 13), stone, [[8.4, WIDE_DOOR], [2.8, [2.0, 1.0, 3.4]], [14.0, [2.0, 1.0, 3.4]]], [],
			[[9.5, [2.0, 1.4, 3.4]]], [[9.5, [2.0, 1.4, 3.4]]])
	for x: float in [-7.4, -4.4, -2.0, 2.0, 4.4, 7.4]:
		bank.box(Vector3(0.6, 4.6, 0.6), Vector3(x, 2.3, 7.1), stone.lightened(0.15))
	bank.box(Vector3(17, 1.0, 1.4), Vector3(0, 4.9, 6.9), stone.lightened(0.08), false)
	# Kho tiền tường dày phía sau, một lối vào hẹp.
	var steel := Color(0.4, 0.42, 0.45)
	bank.wall(Vector2(-8.3, -1.6), Vector2(8.3, -1.6), 5.0, steel, [[4.0, 1.2, 0.0, 2.2], [12.0, 1.0, 0.0, 2.1]])
	bank.wall(Vector2(0, -6.3), Vector2(0, -1.6), 5.0, steel)
	bank.box(Vector3(1.5, 2.3, 0.25), Vector3(-5.8, 1.15, -1.35), steel.darkened(0.25), true)
	for x: float in [-5.0, 0.0, 5.0]:
		bank.box(Vector3(3.6, 1.1, 0.6), Vector3(x, 0.55, 1.2), WOOD.darkened(0.1))
		bank.box(Vector3(3.6, 0.8, 0.05), Vector3(x, 1.6, 1.2), GLASS, false)
	_save_building(bank, "bank", [
		["safe", -7.6, -5.8, 0, "bank"], ["safe", -6.2, -5.8, 0, "bank"], ["safe", -4.8, -5.8, 0, "bank"], ["safe", -2.0, -5.8, 0, "bank"],
		["safe", -0.7, -4.0, -90, "bank"], ["desk", 3.0, -5.8, 0, "home"], ["locker", 6.6, -5.9, 0, "police"], ["desk", 7.4, 3.6, -90, "home"],
	], [[3.8, -1.6, 0]])

	var gunshop := _shell(Vector3(11, 3.4, 9), Color(0.33, 0.31, 0.29), [[2.6, DOOR], [7.4, [3.4, 0.9, 2.3]]], [[8.6, DOOR]], [], [])
	for i in 8:
		gunshop.box(Vector3(0.05, 1.4, 0.05), Vector3(0.55 + i * 0.45, 1.6, 4.4), METAL.darkened(0.3))
	gunshop.box(Vector3(9.0, 0.8, 0.15), Vector3(0, 3.0, 4.6), Color(0.5, 0.13, 0.1), false)
	gunshop.box(Vector3(5.0, 1.0, 0.7), Vector3(1.6, 0.5, -0.2), WOOD.darkened(0.25))
	_save_building(gunshop, "gunshop", [
		["gun_rack", -3.4, -4.0, 0, "guns"], ["gun_rack", -1.2, -4.0, 0, "guns"], ["gun_rack", 1.0, -4.0, 0, "guns"],
		["gun_rack", 5.0, -1.8, -90, "guns"], ["locker", -5.0, 0.6, 90, "guns"], ["military_crate", 4.4, 2.8, -90, "guns"],
	], [[-2.7, 4.4, 0], [3.3, -4.4, 0]])

	var grocery := _shell(Vector3(11, 3.4, 9), Color(0.42, 0.56, 0.42), [[2.6, WIDE_DOOR], [7.4, [4.0, 0.7, 2.4]]], [[2.4, WINDOW]], [[4.4, WINDOW]], [])
	grocery.box(Vector3(9.0, 0.8, 0.15), Vector3(0, 3.0, 4.6), Color(0.2, 0.4, 0.22), false)
	for i in 5:
		grocery.box(Vector3(1.0, 0.06, 1.2), Vector3(-2.0 + i * 2.0 - 2.0, 2.52, 5.0), Color(0.85, 0.82, 0.75) if i % 2 else Color(0.7, 0.2, 0.17), false, Vector3(14, 0, 0))
	grocery.box(Vector3(2.0, 0.95, 0.7), Vector3(2.8, 0.475, 2.4), WOOD.lightened(0.1))
	_save_building(grocery, "grocery", [
		["shelf", -1.6, -0.6, 90, "food"], ["shelf", 0.8, -0.6, 90, "food"], ["shelf", -4.9, -1.6, 90, "food"],
		["fridge", 2.6, -4.0, 0, "food"], ["fridge", 3.5, -4.0, 0, "food"], ["box", 4.6, -0.6, 10, "home"],
	])


# --- Ghép thành phố ---

func _build_city() -> void:
	var city := Node3D.new()
	city.name = "City"
	city.set_script(load("res://scripts/world/city.gd"))
	root.add_child(city)
	_add_environment(city)

	var half := PITCH * 2.5 + 8.0
	var ground := Kit.new()
	ground.box(Vector3(half * 2 + 30, 0.4, half * 2 + 30), Vector3(0, -0.2, 0), DUST)
	ground.box(Vector3(PITCH * 5 + 4, 0.012, PITCH * 5 + 4), Vector3(0, 0.0, 0), ASPHALT, false)
	for i in 6:
		var line := (i - 2.5) * PITCH
		for step in 28:
			var along := (step - 13.5) * 6.0
			ground.box(Vector3(0.16, 0.012, 2.2), Vector3(line, 0.004, along), Color(0.75, 0.7, 0.55), false)
			ground.box(Vector3(2.2, 0.012, 0.16), Vector3(along, 0.004, line), Color(0.75, 0.7, 0.55), false)
	_add_cliffs(ground, half)

	for row in 5:
		for column in 5:
			var center := Vector3((column - 2) * PITCH, 0, (row - 2) * PITCH)
			ground.box(Vector3(BLOCK, 0.02, BLOCK), center + Vector3(0, 0.012, 0), SIDEWALK, false)
			_build_block(city, LAYOUT[row][column], center)
	_add_streets(city)
	var ground_node := Node3D.new()
	_add(city, ground_node, "Ground", city)
	var mesh := MeshInstance3D.new()
	mesh.mesh = _save_mesh(ground, "ground")
	_add(ground_node, mesh, "Mesh", city)
	var body := StaticBody3D.new()
	body.add_to_group("nav_source", true)
	_add(ground_node, body, "Body", city)
	_add_shapes(ground, body, city)

	var player := _instance("res://scenes/player/player.tscn")
	player.transform = _start
	var gear: Array[ItemData] = [load("res://resources/items/knife.tres")]
	player.set("starting_gear", gear)
	_add(city, player, "Player", city)
	_add_survivors(city)
	_add_raiders(city)
	_add_spawner(city)
	city.set("footprints", _footprints)

	await _bake_navigation(city)
	root.remove_child(city)
	var buildings := _footprints.size()
	_save_scene(city, "res://scenes/city/city.tscn")
	print("Xong: %d tòa nhà, %d điểm zombie" % [buildings, _spawns.size()])


func _build_block(city: Node3D, kind: String, center: Vector3) -> void:
	var props := Kit.new()
	match kind:
		"M", "P", "W", "S", "B":
			var id: String = {"M": "market", "P": "police", "W": "warehouse", "S": "school", "B": "bank"}[kind]
			var angle := 0.0 if center.z < 0.0 else 180.0
			_place(city, id, center + Vector3(0, 0, -2.5 if angle == 0.0 else 2.5), angle)
			_palm(props, Vector3(11.5, 0, 11.5))
			_palm(props, Vector3(-11.5, 0, -11.5))
			if kind == "W":
				_prop(city, "wood_pile", center + Vector3(-11, 0, 9 * signf(center.z + 0.1) * -1.0), 90, "lumber")
		"H", "A", "C", "T", "G":
			for x: float in [-6.4, 6.4]:
				for z: float in [-6.4, 6.4]:
					_place(city, _pick_small(kind, x, z), center + Vector3(x, 0, z), 0.0 if z > 0.0 else 180.0)
			for z: float in [-11.8, 11.8]:
				if kind in ["T", "G"]:
					_tree(props, Vector3(0, 0, z))
				else:
					_palm(props, Vector3(0, 0, z))
			if kind == "H":
				_shed(props, Vector3(0, 0, 0))
		"K":
			_add_park(props, center == Vector3.ZERO)
		"Z":
			_place(city, "home_tower", center + Vector3(0, 0, -4), 0.0, false)
			_add_home_plaza(city, props, center)
		"R":
			_add_raider_camp(city, props, center)
		"X":
			_add_checkpoint(city, props, center)
	for x: float in [-12.6, 12.6]:
		_light_pole(props, Vector3(x, 0, 12.6))
	var holder := Node3D.new()
	holder.position = center
	_add(city, holder, "Props", city)
	var mesh := MeshInstance3D.new()
	mesh.mesh = _save_mesh(props, "props_%d_%d" % [roundi(center.x / PITCH) + 2, roundi(center.z / PITCH) + 2])
	_add(holder, mesh, "Mesh", city)
	var body := StaticBody3D.new()
	body.add_to_group("nav_source", true)
	_add(holder, body, "Body", city)
	_add_shapes(props, body, city)


func _add_park(props: Kit, has_fountain: bool) -> void:
	props.box(Vector3(24, 0.02, 24), Vector3(0, 0.03, 0), GRASS, false)
	for turn in 2:
		props.box(Vector3(24, 0.02, 2.4) if turn == 0 else Vector3(2.4, 0.02, 24), Vector3(0, 0.042, 0), SIDEWALK.lightened(0.12), false)
	for angle in 8:
		_tree(props, Vector3(10.4, 0, 0).rotated(Vector3.UP, (angle + 0.5) * TAU / 8.0))
	for x: float in [-5.4, 5.4]:
		for z: float in [-2.0, 2.0]:
			props.box(Vector3(1.8, 0.08, 0.45), Vector3(x, 0.45, z), WOOD)
			props.box(Vector3(1.8, 0.45, 0.07), Vector3(x, 0.75, z + 0.22 * signf(z)), WOOD, false)
			props.box(Vector3(1.5, 0.42, 0.3), Vector3(x, 0.21, z), METAL.darkened(0.3), false)
	if has_fountain:
		props.box(Vector3(5, 0.5, 5), Vector3(0, 0.25, 0), CONCRETE)
		props.box(Vector3(4.4, 0.02, 4.4), Vector3(0, 0.51, 0), Color(0.25, 0.42, 0.5), false)
		props.box(Vector3(1.2, 2.6, 1.2), Vector3(0, 1.5, 0), CONCRETE.darkened(0.2))
		return
	# Hồ nước và khu vui chơi trẻ em.
	props.box(Vector3(7.0, 0.02, 5.0), Vector3(-5.8, 0.05, -6.4), Color(0.22, 0.38, 0.45), false)
	for side: float in [-1.0, 1.0]:
		props.box(Vector3(7.4, 0.25, 0.3), Vector3(-5.8, 0.125, -6.4 + side * 2.6), CONCRETE)
		props.box(Vector3(0.3, 0.25, 5.4), Vector3(-5.8 + side * 3.6, 0.125, -6.4), CONCRETE)
	props.box(Vector3(1.4, 0.12, 1.4), Vector3(5.0, 1.6, 5.4), Color(0.75, 0.25, 0.2))
	for corner: Vector2 in [Vector2(-0.6, -0.6), Vector2(0.6, -0.6), Vector2(-0.6, 0.6), Vector2(0.6, 0.6)]:
		props.box(Vector3(0.1, 2.4, 0.1), Vector3(5.0 + corner.x, 1.2, 5.4 + corner.y), Color(0.25, 0.4, 0.6))
	props.box(Vector3(0.7, 0.06, 2.9), Vector3(5.0, 0.85, 7.25), Color(0.85, 0.7, 0.25), true, Vector3(33, 0, 0))
	props.box(Vector3(3.4, 0.1, 0.1), Vector3(6.4, 2.3, -5.6), METAL)
	for x: float in [4.8, 8.0]:
		props.box(Vector3(0.1, 2.3, 0.1), Vector3(x, 1.15, -5.6), METAL)
	for x: float in [5.7, 7.1]:
		props.box(Vector3(0.5, 0.06, 0.25), Vector3(x, 0.55, -5.6), DARK, false)
		for rope: float in [-0.22, 0.22]:
			props.box(Vector3(0.02, 1.75, 0.02), Vector3(x + rope, 1.42, -5.6), DARK, false)


## Sân trước chung cư, chỗ người chơi bắt đầu và cảnh sát zombie canh ngoài cửa căn hộ.
func _add_home_plaza(city: Node3D, props: Kit, center: Vector3) -> void:
	for x: float in [-11.0, 10.5]:
		_tree(props, Vector3(x, 0, 9.0))
		_tree(props, Vector3(x, 0, -8.5))
	for x: float in [-7.0, 8.0]:
		props.box(Vector3(2.4, 0.5, 1.0), Vector3(x, 0.25, 7.5), CONCRETE)
		props.box(Vector3(2.0, 0.4, 0.6), Vector3(x, 0.6, 7.5), LEAF, false)
	_prop(city, "car_0", center + Vector3(1.5, 0, 10.2), 82, "street")
	var tower := center + Vector3(0, 0, -4)
	var top := 3 * STOREY + 0.03
	_start = Transform3D(Basis(Vector3.UP, deg_to_rad(42)), tower + Vector3(4.6, top, 4.0))
	var offset := -0.65
	for id: String in ["backpack", "long_sleeve_shirt", "sling_bag"]:
		var pickup := _instance("res://scenes/items/pickup.tscn")
		pickup.set("item", load("res://resources/items/%s.tres" % id))
		pickup.position = tower + HOME_TABLE + Vector3(offset, 3 * STOREY, 0)
		pickup.rotation_degrees.y = -90.0
		_add(city, pickup, id.to_pascal_case(), city)
		offset += 0.65
	var guards: Array[Array] = [
		["police_zombie", Vector3(-0.6, top, 0), 90.0], ["zombie", Vector3(-5.0, STOREY + 0.03, 0), -90.0], ["crawler", Vector3(-3.0, 0.05, 3.4), 180.0],
	]
	for entry in guards:
		var zombie := _instance("res://scenes/zombies/%s.tscn" % entry[0])
		zombie.position = tower + entry[1]
		zombie.rotation_degrees.y = entry[2]
		_add(city, zombie, (entry[0] as String).to_pascal_case(), city)


func _add_raider_camp(city: Node3D, props: Kit, center: Vector3) -> void:
	var sheet := Color(0.45, 0.3, 0.22)
	props.wall(Vector2(-11, 9), Vector2(11, 9), 2.1, sheet, [[11.0, 3.2, 0.0, 2.1]])
	props.wall(Vector2(-11, -9), Vector2(11, -9), 2.1, sheet, [[5.0, 2.4, 0.0, 2.1]])
	props.wall(Vector2(-11, -9), Vector2(-11, 9), 2.1, sheet.darkened(0.1))
	props.wall(Vector2(11, -9), Vector2(11, 9), 2.1, sheet.darkened(0.1), [[9.0, 2.4, 0.0, 2.1]])
	for x: float in [-6.5, 6.0]:
		for side: float in [-1.0, 1.0]:
			props.box(Vector3(2.4, 0.08, 4.0), Vector3(x + side * 0.95, 1.15, -5.0), Color(0.36, 0.4, 0.26), true, Vector3(0, 0, -side * 42))
	for z: float in [1.0, 4.0]:
		props.box(Vector3(2.8, 1.1, 0.8), Vector3(-6.5 if z < 2.0 else 5.5, 0.55, z), Color(0.55, 0.49, 0.36))
	# Đống lửa.
	for i in 5:
		props.box(Vector3(0.14, 0.14, 0.9), Vector3(0, 0.12, 0.5), WOOD.darkened(0.4), false, Vector3(0, i * 36, 0))
	props.box(Vector3(0.35, 0.5, 0.35), Vector3(0, 0.35, 0.5), Color(0.95, 0.5, 0.15), false, Vector3(0, 45, 0))
	_prop(city, "military_crate", center + Vector3(-1.6, 0, -6.6), 8, "military")
	_prop(city, "gun_rack", center + Vector3(1.4, 0, -8.2), 0, "guns")
	_prop(city, "box", center + Vector3(9.4, 0, -7.6), 0, "food")
	_prop(city, "medical_cabinet", center + Vector3(-9.8, 0, 6.0), 90, "medical")
	_prop(city, "car_2", center + Vector3(7.8, 0, 6.6), 78, "garage")


## Phe cướp: giữ trại riêng, tiệm súng và ngân hàng.
func _add_raiders(city: Node3D) -> void:
	var places: Array[Array] = []
	for child in city.get_children():
		if child is Node3D and child.scene_file_path.get_file() == "gunshop.tscn":
			places.append_array([["shotgun", child.transform * Vector3(-0.6, 0.05, 1.8), 1.5], ["pistol", child.transform * Vector3(-2.0, 0.05, 6.2), 2.5]])
		elif child is Node3D and child.scene_file_path.get_file() == "bank.tscn":
			places.append_array([["smg", child.transform * Vector3(-2.5, 0.05, 3.6), 3.0], ["pistol", child.transform * Vector3(4.0, 0.05, 4.0), 3.0],
					["axe", child.transform * Vector3(-4.3, 0.05, -3.4), 1.5]])
	var camp := Vector3.ZERO
	for row in 5:
		if LAYOUT[row].contains("R"):
			camp = Vector3((LAYOUT[row].find("R") - 2) * PITCH, 0.05, (row - 2) * PITCH)
	places.append_array([["rifle", camp + Vector3(-2, 0, 2), 4.0], ["smg", camp + Vector3(2.5, 0, 1), 4.0], ["pistol", camp + Vector3(0, 0, 6), 3.0],
			["shotgun", camp + Vector3(-7, 0, 5), 3.0], ["axe", camp + Vector3(3, 0, -4), 3.0]])
	var shirts: Array[Color] = [Color(0.32, 0.27, 0.2), Color(0.26, 0.3, 0.22), Color(0.36, 0.22, 0.18)]
	var ammo: Dictionary[String, int] = {"pistol": 14, "smg": 25, "shotgun": 8, "rifle": 24, "axe": 0}
	for i in places.size():
		var raider := _instance("res://scenes/raiders/raider.tscn")
		raider.set("weapon", load("res://resources/items/%s.tres" % places[i][0]))
		raider.set("ammo_dropped", ammo[places[i][0]])
		raider.set("patrol_radius", places[i][2])
		raider.set("shirt_color", shirts[i % shirts.size()])
		raider.position = places[i][1]
		raider.rotation.y = _random.randf() * TAU
		_add(city, raider, "Raider%d" % i, city)


func _pick_small(kind: String, x: float, z: float) -> String:
	if kind == "T":
		return "skyscraper_%d" % _random.randi_range(0, 2) if x * z > 0.0 else ["grocery", "apartment_1", "skyscraper_0"][_random.randi_range(0, 2)]
	if kind == "G":
		if z > 0.0:
			return "gunshop" if x < 0.0 else "grocery"
		return "apartment_1" if x < 0.0 else "house_1"
	if kind == "A":
		return "apartment_%d" % _random.randi_range(0, 1) if x * z > 0.0 else "house_%d" % _random.randi_range(0, 2)
	if kind == "C":
		if x < 0.0:
			return "clinic" if z > 0.0 else "garage"
		return "garage" if z > 0.0 else "house_%d" % _random.randi_range(0, 2)
	return "house_%d" % _random.randi_range(0, 2)


func _place(city: Node3D, id: String, at: Vector3, angle: float, has_zombies := true) -> void:
	var building := _instance("res://scenes/city/%s.tscn" % id)
	building.position = at
	building.rotation_degrees.y = angle
	_add(city, building, id.to_pascal_case(), city)
	var bounds := (building.get_node("Mesh") as MeshInstance3D).mesh.get_aabb()
	var size := Vector2(bounds.size.x, bounds.size.z)
	_footprints.append(Rect2(Vector2(at.x, at.z) - size / 2.0, size))
	# Chỗ kẻ cướp giữ thì không thả zombie.
	if not has_zombies or id in ["gunshop", "bank"]:
		return
	# Vài con bên trong, vài con quanh nhà.
	for i in 1 if size.x < 13.0 else 3:
		_spawns.append(at + Vector3(_random.randf_range(-0.2, 0.2) * size.x, 0.05, 1.8 * (1.0 if angle == 0.0 else -1.0)))


func _prop(city: Node3D, id: String, at: Vector3, angle: float, table: String) -> void:
	var container := _instance("res://scenes/city/containers/%s.tscn" % id)
	container.position = at
	container.rotation_degrees.y = angle
	container.set("table", load("res://resources/loot/%s.tres" % table))
	_add(city, container, id.to_pascal_case(), city)


func _add_streets(city: Node3D) -> void:
	for i in 6:
		var line := (i - 2.5) * PITCH
		for step in 5:
			var along := (step - 2) * PITCH
			_spawns.append(Vector3(line, 0.05, along + _random.randf_range(-9, 9)))
			_spawns.append(Vector3(along + _random.randf_range(-9, 9), 0.05, line))
			if _random.randf() < 0.55:
				_prop(city, "car_%d" % _random.randi_range(0, 2), Vector3(line + _random.randf_range(-2.2, 2.2), 0,
						along + _random.randf_range(-9, 9)), _random.randf_range(-35, 35), "street")
			if _random.randf() < 0.45:
				_prop(city, "car_%d" % _random.randi_range(0, 2), Vector3(along + _random.randf_range(-9, 9), 0,
						line + _random.randf_range(-2.2, 2.2)), 90 + _random.randf_range(-35, 35), "street")


func _add_checkpoint(city: Node3D, props: Kit, center: Vector3) -> void:
	for x: float in [-8.0, -4.0, 4.0, 8.0]:
		props.box(Vector3(3.2, 1.1, 0.8), Vector3(x, 0.55, -9), Color(0.55, 0.49, 0.36))
	for z: float in [-5.0, 0.0, 5.0]:
		props.box(Vector3(0.8, 1.1, 3.6), Vector3(-10, 0.55, z), Color(0.55, 0.49, 0.36))
	for x: float in [-4.5, 4.0]:
		props.box(Vector3(5, 0.12, 4), Vector3(x, 2.5, 2), Color(0.3, 0.34, 0.22))
		for corner: Vector2 in [Vector2(-2.3, -1.8), Vector2(2.3, -1.8), Vector2(-2.3, 1.8), Vector2(2.3, 1.8)]:
			props.box(Vector3(0.1, 2.5, 0.1), Vector3(x + corner.x, 1.25, 2 + corner.y), METAL)
	for spot: Vector3 in [Vector3(-5, 0, 1.4), Vector3(-3.4, 0, 2.4), Vector3(3.6, 0, 1.2), Vector3(5, 0, 2.6)]:
		_prop(city, "military_crate", center + spot, _random.randf_range(-20, 20), "military")
	_prop(city, "medical_cabinet", center + Vector3(6, 0, 3.4), 180, "medical")
	for i in 8:
		_spawns.append(center + Vector3(_random.randf_range(-7, 8), 0.05, _random.randf_range(-7, 9)))


func _palm(kit: Kit, at: Vector3) -> void:
	var height := _random.randf_range(4.5, 7.0)
	var lean := _random.randf_range(-3.0, 3.0)
	for i in 4:
		kit.box(Vector3(0.34 - i * 0.03, height / 4.0 + 0.1, 0.34 - i * 0.03),
				at + Vector3(sin(deg_to_rad(lean)) * i * -1.2, height * (i + 0.5) / 4.0, 0), WOOD.darkened(0.05 * i), i == 0, Vector3(0, i * 20, lean))
	var top := at + Vector3(sin(deg_to_rad(lean)) * -4.0, height, 0)
	for i in 9:
		var turn := i * 40.0 + _random.randf_range(-8, 8)
		var out := Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(turn))
		kit.box(Vector3(0.42, 0.05, 1.5), top + out * 0.7 + Vector3.UP * 0.12, PALM, false, Vector3(12, turn, 0))
		kit.box(Vector3(0.3, 0.04, 1.4), top + out * 1.95 + Vector3.DOWN * 0.32, PALM.darkened(0.15), false, Vector3(-32, turn, 0))


## Cây tán rộng cho công viên và vỉa hè.
func _tree(kit: Kit, at: Vector3) -> void:
	var height := _random.randf_range(2.4, 3.4)
	kit.box(Vector3(0.32, height, 0.32), at + Vector3(0, height / 2.0, 0), WOOD.darkened(0.25))
	for i in 3:
		var size := _random.randf_range(1.7, 2.6)
		kit.box(Vector3(size, size * 0.75, size), at + Vector3(_random.randf_range(-0.6, 0.6), height + 0.4 + i * 0.75, _random.randf_range(-0.6, 0.6)),
				LEAF.lightened(_random.randf_range(-0.04, 0.12)), false, Vector3(_random.randf_range(-10, 10), i * 31.0, 0))


func _light_pole(kit: Kit, at: Vector3) -> void:
	kit.box(Vector3(0.18, 6.5, 0.18), at + Vector3(0, 3.25, 0), METAL.darkened(0.4))
	kit.box(Vector3(0.12, 0.12, 1.8), at + Vector3(0, 6.4, 0.9), METAL.darkened(0.4), false)
	kit.box(Vector3(0.35, 0.1, 0.6), at + Vector3(0, 6.33, 1.7), Color(0.7, 0.68, 0.6), false)
	# Dây điện chạy ngang khu phố.
	if at.x < 0.0:
		for sag in 4:
			var from := at.x + sag * 6.3
			kit.box(Vector3(6.35, 0.03, 0.03), Vector3(from + 3.15, 6.2 - (0.25 if sag in [1, 2] else 0.0), at.z), DARK, false,
					Vector3(0, 0, [-2.3, 0.0, 0.0, 2.3][sag]))


func _shed(kit: Kit, at: Vector3) -> void:
	kit.box(Vector3(2.0, 1.9, 2.0), at + Vector3(0, 0.95, 0), Color(0.36, 0.42, 0.44))
	kit.box(Vector3(2.4, 0.1, 2.4), at + Vector3(0, 1.98, 0), Color(0.45, 0.28, 0.2), false, Vector3(6, 0, 0))


func _add_cliffs(kit: Kit, half: float) -> void:
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI / 2.0)
		kit.shapes.append([Vector3(half * 2 + 8, 12, 2), turn * Vector3(0, 6, -half), turn])
		for i in 26:
			var along := -half + (i + 0.5) * half * 2.0 / 26.0
			var height := _random.randf_range(5.0, 15.0)
			kit.box(Vector3(_random.randf_range(7, 11), height, _random.randf_range(5, 9)),
					turn * Vector3(along, height / 2.0 - 0.8, -half - 4.0), ROCK.lightened(_random.randf_range(-0.05, 0.1)), false,
					Vector3(_random.randf_range(-7, 7), rad_to_deg(side * PI / 2.0) + _random.randf_range(-18, 18), _random.randf_range(-7, 7)))


func _add_environment(city: Node3D) -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.32, 0.42, 0.58)
	sky_material.sky_horizon_color = Color(0.86, 0.68, 0.55)
	sky_material.ground_horizon_color = Color(0.7, 0.55, 0.44)
	sky_material.ground_bottom_color = Color(0.3, 0.25, 0.2)
	var sky := Sky.new()
	sky.sky_material = sky_material
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.7, 0.78)
	environment.ambient_light_energy = 0.38
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.78, 0.65, 0.55)
	environment.fog_density = 0.006
	environment.fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = environment
	_add(city, world, "Environment", city)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-32, -48, 0)
	sun.light_color = Color(1.0, 0.86, 0.68)
	sun.light_energy = 0.9
	sun.shadow_bias = 0.08
	sun.shadow_normal_bias = 2.5
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 45.0
	_add(city, sun, "Sun", city)


## Mỗi người ở trong nhà đầu tiên thuộc loại đã chọn, tính từ gần giữa bản đồ ra.
func _add_survivors(city: Node3D) -> void:
	var people: Array[Array] = [
		["Lan", "clinic", 3, 0, Color(0.75, 0.78, 0.8)], ["Minh", "garage", 2, 0, Color(0.3, 0.42, 0.55)],
		["Hoa", "market", 3, 1, Color(0.7, 0.45, 0.3)], ["Khải", "warehouse", 1, 1, Color(0.45, 0.5, 0.25)],
		["Tuấn", "police", 4, 2, Color(0.2, 0.26, 0.42)],
	]
	for person in people:
		var home: Node3D = null
		for child in city.get_children():
			if child is Node3D and child.scene_file_path.get_file().begins_with(person[1]):
				if home == null or child.position.length() < home.position.length():
					home = child
		var survivor := _instance("res://scenes/npcs/survivor.tscn")
		survivor.set("display_name", person[0])
		survivor.set("skill", person[2])
		survivor.set("personality", person[3])
		survivor.set("shirt_color", person[4])
		survivor.position = home.position + home.basis * Vector3(1.0, 0.05, 2.6)
		survivor.rotation = home.rotation + Vector3(0, PI, 0)
		_add(city, survivor, "Survivor" + str(people.find(person)), city)


func _add_spawner(city: Node3D) -> void:
	var spawner := Node.new()
	spawner.set_script(load("res://scripts/world/zombie_spawner.gd"))
	var types: Array[PackedScene] = []
	for id: String in ["zombie", "runner", "crawler", "screamer", "brute"]:
		types.append(load("res://scenes/zombies/%s.tscn" % id))
	spawner.set("types", types)
	spawner.set("weights", PackedFloat32Array([10.0, 3.5, 3.0, 1.2, 1.0]))
	# Chừa khoảng trống quanh chỗ bắt đầu.
	var points := PackedVector3Array()
	for point in _spawns:
		if point.distance_to(_start.origin) > 16.0:
			points.append(point)
	_spawns = points
	spawner.set("points", points)
	_add(city, spawner, "ZombieSpawner", city)


func _bake_navigation(city: Node3D) -> void:
	await physics_frame
	var nav := NavigationMesh.new()
	nav.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav.geometry_collision_mask = 1
	nav.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	nav.geometry_source_group_name = &"nav_source"
	nav.cell_size = 0.1
	nav.cell_height = 0.1
	nav.agent_height = 1.8
	nav.agent_radius = 0.3
	nav.agent_max_climb = 0.2
	nav.region_min_size = 20.0
	# Đủ cao để có các tầng đi lại được của chung cư khởi đầu.
	var half := PITCH * 2.5 + 7.0
	nav.filter_baking_aabb = AABB(Vector3(-half, -0.5, -half), Vector3(half * 2, 3 * STOREY + 3.0, half * 2))
	var region := NavigationRegion3D.new()
	region.navigation_mesh = nav
	_add(city, region, "Navigation", city)
	var start := Time.get_ticks_msec()
	region.bake_navigation_mesh(false)
	print("Navmesh: %d đa giác, %d ms" % [nav.get_polygon_count(), Time.get_ticks_msec() - start])
	ResourceSaver.save(nav, "res://assets/city/navmesh.res", ResourceSaver.FLAG_COMPRESS)
	region.navigation_mesh = load("res://assets/city/navmesh.res")
