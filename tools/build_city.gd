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
## Chữ cái = loại khu phố, xem _build_block(). Người chơi bắt đầu ở K giữa bản đồ.
const LAYOUT: Array[String] = ["HAWHA", "AMHCH", "HCKPH", "AHSAW", "XAHMH"]

const ASPHALT := Color(0.24, 0.23, 0.23)
const SIDEWALK := Color(0.5, 0.47, 0.42)
const DUST := Color(0.52, 0.43, 0.31)
const CONCRETE := Color(0.6, 0.57, 0.52)
const DARK := Color(0.13, 0.13, 0.15)
const WOOD := Color(0.45, 0.31, 0.19)
const METAL := Color(0.45, 0.47, 0.5)
const ROCK := Color(0.47, 0.37, 0.27)
const PALM := Color(0.27, 0.38, 0.17)

var _material: StandardMaterial3D
var _random := RandomNumberGenerator.new()
var _footprints: Array[Rect2] = []
var _spawns: PackedVector3Array = []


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
		box(size, Vector3(middle.x, (bottom + top) / 2.0, middle.y), color)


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

## contents: [loại, x, z, góc quay, bảng đồ]. doors: [x, z, góc quay] của cửa có cánh.
func _save_building(kit: Kit, id: String, contents: Array, doors: Array = []) -> void:
	var building := Node3D.new()
	building.name = id.to_pascal_case()
	_add_static(kit, id, building)
	for entry: Array in contents:
		var container := _instance("res://scenes/city/containers/%s.tscn" % entry[0])
		container.position = Vector3(entry[1], 0.0, entry[2])
		container.rotation_degrees.y = entry[3]
		container.set("table", load("res://resources/loot/%s.tres" % entry[4]))
		_add(building, container, (entry[0] as String).to_pascal_case(), building)
	for entry: Array in doors:
		var door := _instance("res://scenes/buildings/door.tscn")
		door.rotation_degrees.y = entry[2]
		door.position = Vector3(entry[0], 0.0, entry[1]) + door.basis * Vector3(-0.47, 0, 0)
		_add(building, door, "Door", building)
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
	var floors := 3 + index * 2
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
	player.position = Vector3(7, 0.05, 8)
	player.rotation_degrees.y = 150.0
	var gear: Array[ItemData] = [load("res://resources/items/knife.tres")]
	player.set("starting_gear", gear)
	_add(city, player, "Player", city)
	_add_survivors(city)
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
		"M", "P", "W", "S":
			var id: String = {"M": "market", "P": "police", "W": "warehouse", "S": "school"}[kind]
			var angle := 0.0 if center.z < 0.0 else 180.0
			_place(city, id, center + Vector3(0, 0, -2.5 if angle == 0.0 else 2.5), angle)
			_palm(props, Vector3(11.5, 0, 11.5))
			_palm(props, Vector3(-11.5, 0, -11.5))
			if kind == "W":
				_prop(city, "wood_pile", center + Vector3(-11, 0, 9 * signf(center.z + 0.1) * -1.0), 90, "lumber")
		"H", "A", "C":
			for x: float in [-6.4, 6.4]:
				for z: float in [-6.4, 6.4]:
					_place(city, _pick_small(kind, x, z), center + Vector3(x, 0, z), 0.0 if z > 0.0 else 180.0)
			_palm(props, Vector3(0, 0, 11.8))
			_palm(props, Vector3(0, 0, -11.8))
			if kind == "H":
				_shed(props, Vector3(0, 0, 0))
		"K":
			for angle in 8:
				var spot := Vector3(10.5, 0, 0).rotated(Vector3.UP, angle * TAU / 8.0)
				_palm(props, spot)
			props.box(Vector3(5, 0.5, 5), Vector3(0, 0.25, 0), CONCRETE)
			props.box(Vector3(1.2, 2.6, 1.2), Vector3(0, 1.5, 0), CONCRETE.darkened(0.2))
			for x: float in [-6.0, 6.0]:
				props.box(Vector3(0.5, 0.45, 2.2), Vector3(x, 0.225, 0), WOOD)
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


func _pick_small(kind: String, x: float, z: float) -> String:
	if kind == "A":
		return "apartment_%d" % _random.randi_range(0, 1) if x * z > 0.0 else "house_%d" % _random.randi_range(0, 2)
	if kind == "C":
		if x < 0.0:
			return "clinic" if z > 0.0 else "garage"
		return "garage" if z > 0.0 else "house_%d" % _random.randi_range(0, 2)
	return "house_%d" % _random.randi_range(0, 2)


func _place(city: Node3D, id: String, at: Vector3, angle: float) -> void:
	var building := _instance("res://scenes/city/%s.tscn" % id)
	building.position = at
	building.rotation_degrees.y = angle
	_add(city, building, id.to_pascal_case(), city)
	var bounds := (building.get_node("Mesh") as MeshInstance3D).mesh.get_aabb()
	var size := Vector2(bounds.size.x, bounds.size.z)
	_footprints.append(Rect2(Vector2(at.x, at.z) - size / 2.0, size))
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
		if point.length() > 16.0:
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
	# Chỉ lấy phần mặt đất, bỏ mái nhà.
	var half := PITCH * 2.5 + 7.0
	nav.filter_baking_aabb = AABB(Vector3(-half, -0.5, -half), Vector3(half * 2, 2.6, half * 2))
	var region := NavigationRegion3D.new()
	region.navigation_mesh = nav
	_add(city, region, "Navigation", city)
	var start := Time.get_ticks_msec()
	region.bake_navigation_mesh(false)
	print("Navmesh: %d đa giác, %d ms" % [nav.get_polygon_count(), Time.get_ticks_msec() - start])
	ResourceSaver.save(nav, "res://assets/city/navmesh.res", ResourceSaver.FLAG_COMPRESS)
	region.navigation_mesh = load("res://assets/city/navmesh.res")
