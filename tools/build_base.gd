extends "res://tools/build_city.gd"
## Dựng hầm trú ẩn quân đội và cửa thang máy của nó, không đụng tới thành phố:
##   godot --headless --path . --script res://tools/build_base.gd
## Hầm rộng 32 x 24 m, sàn ở y = 0; lúc chơi MilitaryBase đặt nó sâu dưới đất.

const HEIGHT := 3.3
const HALF := Vector2(16, 12)
const FLOOR := Color(0.31, 0.32, 0.32)
const PLASTER := Color(0.5, 0.52, 0.49)
const STRIPE := Color(0.72, 0.58, 0.14)
const BUNK := Color(0.28, 0.31, 0.22)
const SCREEN := Color(0.25, 0.75, 0.5)


func _run() -> void:
	paused = true
	_material = load("res://assets/city/vertex_color.tres")
	_build_entrance()
	await _build_bunker()
	quit()


func _lift(parent: Node3D, at: Vector3, yaw: float, prompt: String, arrival: Vector3) -> void:
	var door := Kit.new()
	door.box(Vector3(2.4, 2.6, 0.16), Vector3(0, 1.3, 0), METAL.darkened(0.35))
	for side: float in [-1.0, 1.0]:
		door.box(Vector3(0.94, 2.2, 0.06), Vector3(side * 0.48, 1.15, 0.09), METAL.darkened(0.05 if side > 0 else 0.1), false)
	door.box(Vector3(2.0, 0.1, 0.07), Vector3(0, 2.35, 0.1), STRIPE, false)
	door.box(Vector3(0.16, 0.26, 0.06), Vector3(1.08, 1.25, 0.1), DARK, false)
	door.box(Vector3(0.07, 0.07, 0.03), Vector3(1.08, 1.3, 0.14), Color(0.3, 0.9, 0.4), false)
	var body := StaticBody3D.new()
	body.position = at
	body.rotation_degrees.y = yaw
	body.collision_layer = 1
	body.add_to_group("nav_source", true)
	_add(parent, body, "Lift", parent)
	var mesh := MeshInstance3D.new()
	mesh.mesh = _save_mesh(door, "lift_door")
	_add(body, mesh, "Mesh", parent)
	_add_shapes(door, body, parent)
	var interactable := Node.new()
	interactable.set_script(load("res://scripts/world/interactable.gd"))
	interactable.set("prompt", prompt)
	_add(body, interactable, "Interactable", parent)
	# Bước ra thì quay lưng lại cửa thang máy.
	var marker := Marker3D.new()
	marker.position = arrival
	marker.rotation_degrees.y = yaw + 180.0
	_add(parent, marker, "Arrival", parent)


func _sign(parent: Node3D, words: String, at: Vector3, yaw: float, size := 0.005) -> void:
	var text := Label3D.new()
	text.text = words
	text.font_size = 64
	text.pixel_size = size
	text.outline_size = 10
	text.modulate = Color(0.95, 0.9, 0.7)
	text.position = at
	text.rotation_degrees.y = yaw
	text.visibility_range_end = 45.0
	_add(parent, text, "Sign", parent)


func _build_entrance() -> void:
	var hut := Node3D.new()
	hut.name = "BunkerEntrance"
	var kit := Kit.new()
	kit.box(Vector3(4.2, 3.0, 3.4), Vector3(0, 1.5, -0.2), CONCRETE.darkened(0.12))
	kit.box(Vector3(4.8, 0.3, 4.6), Vector3(0, 3.15, 0.2), CONCRETE.darkened(0.3))
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.35, 3.0, 0.9), Vector3(side * 1.9, 1.5, 1.9), CONCRETE.darkened(0.2))
		kit.box(Vector3(0.5, 0.9, 2.2), Vector3(side * 2.6, 0.45, 3.2), Color(0.55, 0.49, 0.36))
	for i in 6:
		kit.box(Vector3(0.35, 0.02, 0.5), Vector3(-1.25 + i * 0.5, 0.07, 2.9), STRIPE if i % 2 else DARK, false, Vector3(0, 25, 0))
	_add_static(kit, "bunker_entrance", hut)
	_lift(hut, Vector3(0, 0, 1.6), 0.0, "Đi thang máy xuống hầm trú ẩn", Vector3(0, 0.05, 3.3))
	_sign(hut, "HẦM TRÚ ẨN SỐ 3", Vector3(0, 2.8, 2.52), 0.0)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 2.7, 2.4)
	lamp.light_color = Color(1.0, 0.8, 0.5)
	lamp.light_energy = 0.8
	lamp.omni_range = 4.0
	_add(hut, lamp, "Lamp", hut)
	_save_scene(hut, "res://scenes/city/bunker_entrance.tscn")


func _build_bunker() -> void:
	var bunker := Node3D.new()
	bunker.name = "Bunker"
	root.add_child(bunker)
	var kit := Kit.new()
	kit.wall_kind = Kit.SOLID
	kit.box(Vector3(33, 0.4, 25), Vector3(0, -0.2, 0), FLOOR)
	kit.box(Vector3(33, 0.4, 25), Vector3(0, HEIGHT + 0.2, 0), PLASTER.darkened(0.35))
	for side: float in [-1.0, 1.0]:
		kit.wall(Vector2(-HALF.x, side * HALF.y), Vector2(HALF.x, side * HALF.y), HEIGHT, PLASTER)
		kit.wall(Vector2(side * HALF.x, -HALF.y), Vector2(side * HALF.x, HALF.y), HEIGHT, PLASTER.darkened(0.05))
	# Hành lang giữa rộng 4 m; phía bắc là chỗ ngủ, chỉ huy, kho súng; phía nam là sảnh, kho lương, phòng thí nghiệm.
	var door := func(at: float, width: float) -> Array: return [at, width, 0.0, 2.4]
	kit.wall(Vector2(-16, -2), Vector2(16, -2), HEIGHT, PLASTER, [door.call(5.5, 1.8), door.call(16.0, 2.2), door.call(26.5, 1.8)])
	kit.wall(Vector2(-16, 2), Vector2(16, 2), HEIGHT, PLASTER, [door.call(5.0, 3.0), door.call(15.5, 1.8), door.call(26.5, 1.8)])
	for x: float in [-5.0, 5.0]:
		kit.wall(Vector2(x, -12), Vector2(x, -2), HEIGHT, PLASTER.darkened(0.08), [door.call(5.0, 1.4)])
	kit.wall(Vector2(-6, 2), Vector2(-6, 12), HEIGHT, PLASTER.darkened(0.08))
	kit.wall(Vector2(5, 2), Vector2(5, 12), HEIGHT, PLASTER.darkened(0.08), [door.call(5.0, 1.4)])
	# Vạch vàng, ống và máng đèn dọc hành lang.
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(31.6, 0.01, 0.12), Vector3(0, 0.006, side * 1.7), STRIPE, false)
		kit.frustum(0.09, 0.09, 31.6, Vector3(-15.8, 2.95, side * 1.6), METAL.darkened(0.2), false, 7, Vector3(0, 0, -90))
	for x: float in [-10.5, 0.0, 10.5]:
		for z: float in [-7.0, 0.0, 7.0]:
			kit.box(Vector3(1.6, 0.06, 0.24), Vector3(x, HEIGHT - 0.03, z), Color(0.98, 0.95, 0.82), false)
	# Chỗ ngủ: giường tầng.
	for i in 3:
		var x := -14.6 + i * 3.4
		for y: float in [0.45, 1.5]:
			kit.box(Vector3(1.0, 0.14, 2.1), Vector3(x, y, -10.6), BUNK, false)
			kit.box(Vector3(0.8, 0.1, 0.4), Vector3(x, y + 0.12, -11.3), Color(0.7, 0.69, 0.62), false)
		for corner: Vector2 in [Vector2(-0.48, -1.0), Vector2(0.48, -1.0), Vector2(-0.48, 1.0), Vector2(0.48, 1.0)]:
			kit.box(Vector3(0.06, 1.9, 0.06), Vector3(x + corner.x, 0.95, -10.6 + corner.y), METAL, false)
		kit.shapes.append([Vector3(1.05, 1.9, 2.15), Vector3(x, 0.95, -10.6), Basis()])
	kit.box(Vector3(2.0, 0.76, 0.9), Vector3(-10.4, 0.38, -5.2), WOOD.darkened(0.2))
	# Phòng chỉ huy: bàn bản đồ và tường màn hình.
	kit.box(Vector3(3.0, 0.9, 1.7), Vector3(0, 0.45, -7.0), DARK.lightened(0.1))
	kit.box(Vector3(2.8, 0.02, 1.5), Vector3(0, 0.915, -7.0), Color(0.42, 0.5, 0.32), false)
	for i in 5:
		kit.box(Vector3(0.12, 0.08, 0.12), Vector3(-1.0 + i * 0.5, 0.96, -7.4 + (i % 3) * 0.4), Color(0.75, 0.15, 0.12) if i % 2 else Color(0.2, 0.4, 0.75), false)
	for i in 4:
		kit.box(Vector3(1.7, 1.0, 0.1), Vector3(-2.9 + i * 1.93, 1.9, -11.8), DARK, false)
		kit.box(Vector3(1.5, 0.82, 0.02), Vector3(-2.9 + i * 1.93, 1.9, -11.74), SCREEN.darkened(0.35 if i % 2 else 0.1), false)
	kit.box(Vector3(7.6, 0.8, 0.7), Vector3(0, 0.4, -11.45), METAL.darkened(0.25))
	# Sảnh: chốt bao cát chắn thẳng cửa.
	kit.box(Vector3(3.0, 1.0, 0.8), Vector3(-11.0, 0.5, 4.6), Color(0.55, 0.49, 0.36))
	# Phòng thí nghiệm: bồn nuôi phát sáng.
	for i in 3:
		var at := Vector3(8.0 + i * 2.8, 0, 11.0)
		kit.frustum(0.62, 0.62, 0.35, at, METAL.darkened(0.3), false, 12)
		kit.frustum(0.5, 0.5, 1.9, at + Vector3(0, 0.35, 0), Color(0.35, 0.75, 0.45), false, 12)
		kit.frustum(0.62, 0.62, 0.3, at + Vector3(0, 2.25, 0), METAL.darkened(0.3), false, 12)
		kit.shapes.append([Vector3(1.1, 2.5, 1.1), at + Vector3(0, 1.25, 0), Basis()])
	kit.box(Vector3(3.2, 0.9, 0.9), Vector3(10.5, 0.45, 6.6), Color(0.75, 0.77, 0.76))
	_add_static(kit, "bunker", bunker)

	for entry: Array in [
			["locker", -13.0, -2.5, 180, "military"], ["locker", -14.0, -2.5, 180, "military"], ["desk", -6.0, -9.5, -90, "home"],
			["desk", 3.9, -4.0, -90, "military"], ["safe", -4.3, -11.0, 45, "bank"],
			["gun_rack", 7.4, -11.5, 0, "guns"], ["gun_rack", 10.4, -11.5, 0, "guns"], ["gun_rack", 13.4, -11.5, 0, "guns"],
			["military_crate", 14.6, -7.4, -90, "military"], ["military_crate", 14.6, -5.0, -90, "military"], ["military_crate", 7.0, -6.5, 90, "military"],
			["shelf", -5.4, 5.0, 90, "food"], ["shelf", -5.4, 8.0, 90, "food"], ["shelf", -1.5, 11.5, 180, "food"], ["shelf", 1.5, 11.5, 180, "warehouse"], ["box", 3.8, 10.8, -20, "food"],
			["medical_cabinet", 5.45, 9.4, 90, "medical"], ["medical_cabinet", 15.5, 5.0, -90, "medical"], ["medical_cabinet", 15.5, 8.0, -90, "medical"]]:
		_prop(bunker, entry[0], Vector3(entry[1], 0, entry[2]), entry[3], entry[4])
	_lift(bunker, Vector3(-11, 0, 11.75), 180.0, "Đi thang máy lên mặt đất", Vector3(-11, 0.05, 10.2))
	for entry: Array in [["CHỖ NGỦ", -10.5, -1.85, 0], ["CHỈ HUY", 0.0, -1.85, 0], ["KHO SÚNG", 10.5, -1.85, 0],
			["SẢNH THANG MÁY", -11.0, 1.85, 180], ["KHO LƯƠNG", -0.5, 1.85, 180], ["PHÒNG THÍ NGHIỆM", 10.5, 1.85, 180]]:
		_sign(bunker, entry[0], Vector3(entry[1], 2.8, entry[2]), entry[3], 0.004)

	# Ít đèn cho nhẹ máy; hai phòng nguy hiểm nhất ám màu đỏ và xanh.
	for entry: Array in [[Vector3(-11, 2.8, 7), Color(1, 0.88, 0.68), 1.0, 9.0], [Vector3(-7, 2.9, 0), Color(1, 0.85, 0.65), 0.8, 9.0], [Vector3(8, 2.9, 0), Color(1, 0.85, 0.65), 0.8, 9.0],
			[Vector3(0, 2.8, -7), Color(1.0, 0.4, 0.3), 1.2, 8.5], [Vector3(10.5, 2.8, -7), Color(1, 0.85, 0.65), 0.9, 8.0], [Vector3(10.5, 2.4, 8), Color(0.45, 1.0, 0.6), 1.1, 8.0]]:
		var lamp := OmniLight3D.new()
		lamp.position = entry[0]
		lamp.light_color = entry[1]
		lamp.light_energy = entry[2]
		lamp.omni_range = entry[3]
		_add(bunker, lamp, "Lamp", bunker)

	var spawns := Node3D.new()
	_add(bunker, spawns, "Spawns", bunker)
	for entry: Array in [["Leader", 0.0, -9.3, 180], ["Guard", -9.0, -7.5, 90], ["Guard", -12.5, -4.2, 0], ["Guard", 3.0, -5.0, 90], ["Guard", 11.0, -7.0, 90],
			["Guard", 13.0, 0.0, 90], ["Guard", 0.0, 6.5, 0], ["Guard", 9.0, 4.2, 0], ["Guard", 13.0, 8.8, 60]]:
		var marker := Marker3D.new()
		marker.position = Vector3(entry[1], 0.05, entry[2])
		marker.rotation_degrees.y = entry[3]
		_add(spawns, marker, entry[0], bunker)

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
	nav.filter_baking_aabb = AABB(Vector3(-16.5, -0.5, -12.5), Vector3(33, 2.8, 25))
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nav, source, bunker)
	NavigationServer3D.bake_from_source_geometry_data(nav, source)
	print("Hầm: %d đa giác" % nav.get_polygon_count())
	var region := NavigationRegion3D.new()
	region.navigation_mesh = _save_resource(nav, "nav_bunker")
	_add(bunker, region, "Navigation", bunker)
	# Hầm không thuộc ô nào nên không được lẫn vào lần nướng lại đường đi của ô phía trên.
	for body in get_nodes_in_group("nav_source"):
		body.remove_from_group("nav_source")
	root.remove_child(bunker)
	_save_scene(bunker, "res://scenes/city/bunker.tscn")
