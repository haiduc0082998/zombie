extends SceneTree
## Dựng thành phố thành scene: scenes/city/*.tscn và assets/city/*. Mở city.tscn trong editor để xem.
## CHẠY LẠI SẼ GHI ĐÈ mọi chỉnh tay trong scenes/city/. Cách chạy:
##   godot --headless --path . --script res://tools/build_city.gd
## Quy ước: nhà có gốc ở giữa nền, mặt tiền hướng +Z. Đơn vị là mét.

const Kit := preload("res://tools/kit.gd")
const Shapes := preload("res://tools/vehicle_shapes.gd")
const LeafRounder := preload("res://tools/leaf_rounder.gd")
const VEHICLES: Array[String] = ["car_0", "car_1", "car_2", "bus", "tank", "truck", "tractor", "cargo"]
const HOUSE_RISE := 2.2
const PITCH := 34.0
const BLOCK := 26.0
const WALL := 0.2
const FLOOR_Y := 0.035
const DOOR := [1.0, 0.0, 2.1]
const WIDE_DOOR := [2.2, 0.0, 2.4]
const WINDOW := [1.4, 1.0, 2.1]
const STOREY := 3.2
## Chữ cái = loại khu phố, xem _build_block(). Người chơi bắt đầu trong tòa nhà ở Z.
const LAYOUT: Array[String] = ["TAWTH", "AMTCB", "HZKPT", "FGSAW", "XTRMK"]
## Các vùng của thế giới, tính bằng ô. Rừng và nông trại do tools/build_wild.gd dựng, 6 vùng sau do tools/build_outskirts.gd.
const CITY_CELLS := Rect2i(-2, -2, 5, 5)
const FOREST_CELLS := Rect2i(-2, -7, 5, 5)
const FARM_CELLS := Rect2i(3, -2, 5, 5)
const QUARRY_CELLS := Rect2i(-7, -7, 5, 5)
const SWAMP_CELLS := Rect2i(3, -7, 5, 5)
const AIRPORT_CELLS := Rect2i(-7, -2, 5, 5)
const MILITARY_CELLS := Rect2i(-7, 3, 5, 5)
const INDUSTRY_CELLS := Rect2i(-2, 3, 5, 5)
const SUBURB_CELLS := Rect2i(3, 3, 5, 5)
const AREAS: Array[Rect2i] = [CITY_CELLS, FOREST_CELLS, FARM_CELLS, QUARRY_CELLS, SWAMP_CELLS, AIRPORT_CELLS, MILITARY_CELLS, INDUSTRY_CELLS, SUBURB_CELLS]
## Biển hiệu: chữ, độ cao, độ lùi ra trước so với tâm nhà.
const SIGNS: Dictionary[String, Array] = {
	"bank": ["NGÂN HÀNG", 4.9, 7.63], "gunshop": ["SÚNG & ĐẠN", 3.0, 4.72], "grocery": ["TẠP HÓA", 3.0, 4.72],
	"market": ["SIÊU THỊ", 3.7, 7.8], "police": ["CẢNH SÁT", 3.0, 6.78], "clinic": ["PHÒNG KHÁM", 2.45, 4.65],
	"lab": ["VIỆN NGHIÊN CỨU", 3.05, 7.62], "terminal": ["SÂN BAY SAO VIỆT", 5.2, 8.12], "barracks": ["DOANH TRẠI", 2.75, 4.12],
	"factory": ["NHÀ MÁY THÉP", 5.6, 8.12],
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
const RING_ROAD := 6.0
const RING_COLOR := Color(0.4, 0.36, 0.3)

var _material: Material
## Vật liệu tường nhà, xem shaders/facade.gdshader.
var _facade: ShaderMaterial
var _random := RandomNumberGenerator.new()
var _footprints: Array[Rect2] = []
## Khối lớn của từng loại nhà và từng ô, để dựng hình nhìn từ xa: [kích thước, vị trí, màu, basis].
## Khối tròn có thêm số cạnh ở cuối, kích thước là (bán kính đáy, cao, bán kính đỉnh).
var _far_parts: Dictionary[String, Array] = {}
var _far_boxes: Dictionary[Vector2i, Array] = {}
var _decor: Dictionary[Vector2i, Kit] = {}
var _grass: Dictionary[Vector2i, BoxMesher] = {}
var _decor_random := RandomNumberGenerator.new()
var _anchor := Vector3.ZERO
var _yaw := 0.0
## [vị trí, bán kính] của mọi thứ nằm trên đường.
var _road_items: Array[Array] = []
var _wreck_floors: Array[Transform3D] = []
var _spawns: PackedVector3Array = []
var _start := Transform3D.IDENTITY
var _cells: Dictionary[Vector2i, bool] = {}
## Phần đứng yên dù các ô đổi chỗ: đường vành đai, vách đá, dây điện nối các khu phố.
var _frame := Kit.new()


func _initialize() -> void:
	_run()


func _run() -> void:
	# Người và zombie phải đứng yên trong lúc dựng, nếu không sẽ bị lưu ở chỗ đã đi lạc tới.
	paused = true
	_random.seed = 2026
	for area in AREAS:
		for x in range(area.position.x, area.end.x):
			for y in range(area.position.y, area.end.y):
				_cells[Vector2i(x, y)] = true
	for folder in ["res://assets/city", "res://scenes/city/containers", "res://scenes/city/furniture", "res://scenes/city/chunks"]:
		DirAccess.make_dir_recursive_absolute(folder)
	var plain := StandardMaterial3D.new()
	plain.vertex_color_use_as_albedo = true
	plain.vertex_color_is_srgb = true
	plain.roughness = 1.0
	ResourceSaver.save(plain, "res://assets/city/vertex_color.tres")
	_material = load("res://assets/city/vertex_color.tres")
	_make_facade()
	var grass := ShaderMaterial.new()
	grass.shader = load("res://shaders/grass.gdshader")
	ResourceSaver.save(grass, "res://assets/city/grass.tres")
	var street := ShaderMaterial.new()
	street.shader = load("res://shaders/street.gdshader")
	ResourceSaver.save(street, "res://assets/city/street.tres")
	_build_containers()
	_build_furniture()
	_build_wrecks()
	_build_buildings()
	var wild: RefCounted = load("res://tools/build_wild.gd").new(self)
	var outskirts: RefCounted = load("res://tools/build_outskirts.gd").new(self)
	wild.build_assets()
	outskirts.build_assets()
	await _build_city(wild, outskirts)
	quit()


# --- Lưu mesh và scene ---


func _make_facade() -> void:
	var facade := ShaderMaterial.new()
	facade.shader = load("res://shaders/facade.gdshader")
	ResourceSaver.save(facade, "res://assets/city/facade.tres")
	_facade = load("res://assets/city/facade.tres")


func _save_mesh(kit: Kit, mesh_name: String, material: Material = _material) -> ArrayMesh:
	var mesh := kit.commit(material)
	if LeafRounder.is_leafy(mesh_name):
		mesh = LeafRounder.round_leaves(mesh, mesh_name.begins_with("far_"))
	return _save_resource(mesh, mesh_name)


func _save_resource(resource: Resource, resource_name: String) -> Resource:
	var path := "res://assets/city/%s.res" % resource_name
	ResourceSaver.save(resource, path, ResourceSaver.FLAG_COMPRESS)
	return ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE)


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
	mesh.mesh = _save_mesh(kit, mesh_name, _facade)
	_add(scene_root, mesh, "Mesh", scene_root)
	var body := StaticBody3D.new()
	body.add_to_group("nav_source", true)
	_add(scene_root, body, "Body", scene_root)
	_add_shapes(kit, body, scene_root)
	_add_walls(kit, mesh_name, scene_root, scene_root)


## Tường phá được là một body riêng; khối va chạm do BreakableWalls tự dựng từ WallData.
func _add_walls(kit: Kit, resource_name: String, parent: Node3D, scene_root: Node) -> void:
	var data := kit.finish_walls(_facade)
	if data == null:
		return
	data = _save_resource(data, resource_name + "_walls")
	var walls := StaticBody3D.new()
	walls.set_script(load("res://scripts/world/breakable_walls.gd"))
	walls.set("data", data)
	walls.add_to_group("nav_source", true)
	var mesh := MeshInstance3D.new()
	mesh.name = "Mesh"
	mesh.mesh = data.mesh
	walls.add_child(mesh)
	var damageable := Node.new()
	damageable.name = "Damageable"
	damageable.set_script(load("res://scripts/combat/damageable.gd"))
	damageable.set("shows_hit_marker", false)
	walls.add_child(damageable)
	_add(parent, walls, "Walls", scene_root)
	mesh.owner = scene_root
	damageable.owner = scene_root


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
		kit.leaf([[Vector3(0.43, 1.75, 0.03), Vector3(x, 0.97, 0.26), WOOD.lightened(0.12)], [Vector3(0.03, 0.16, 0.03), Vector3(x * 0.25, 1.0, 0.285), DARK]],
				Vector3(signf(x) * 0.445, 0, 0.26), Vector3(0, 105 * signf(x), 0))
	kit.hollow(Vector3(0.95, 1.9, 0.5), WOOD, 2)
	_save_container(kit, "wardrobe", "tủ quần áo")

	kit = Kit.new()
	kit.box(Vector3(1.6, 0.86, 0.6), Vector3(0, 0.43, 0), Color(0.68, 0.64, 0.55))
	kit.box(Vector3(1.66, 0.05, 0.66), Vector3(0, 0.88, 0), DARK, false)
	for x: float in [-0.52, 0.0, 0.52]:
		var side := -1.0 if x < 0.1 else 1.0
		kit.leaf([[Vector3(0.47, 0.7, 0.03), Vector3(x, 0.45, 0.31), Color(0.78, 0.74, 0.65)], [Vector3(0.03, 0.12, 0.03), Vector3(x - side * 0.17, 0.62, 0.335), METAL]],
				Vector3(x + side * 0.235, 0, 0.31), Vector3(0, 100 * side, 0))
	kit.hollow(Vector3(1.6, 0.86, 0.6), Color(0.68, 0.64, 0.55), 1)
	kit.frame.box(Vector3(1.66, 0.05, 0.66), Vector3(0, 0.88, 0), DARK, false)
	_save_container(kit, "counter", "tủ bếp")

	kit = Kit.new()
	var enamel := Color(0.82, 0.83, 0.82)
	kit.box(Vector3(0.7, 1.75, 0.59), Vector3(0, 0.875, -0.03), enamel)
	for door: Array in [[0.6, 1.17, 0.9], [1.475, 0.53, 1.38]]:
		kit.leaf([[Vector3(0.7, door[1], 0.06), Vector3(0, door[0], 0.297), enamel.lightened(0.04)], [Vector3(0.03, 0.3 if door[1] > 1.0 else 0.18, 0.04), Vector3(-0.27, door[2], 0.345), METAL]],
				Vector3(0.35, 0, 0.297), Vector3(0, 110 if door[1] > 1.0 else 65, 0))
	kit.hollow(Vector3(0.7, 1.75, 0.6), Color(0.9, 0.93, 0.95), 4)
	_save_container(kit, "fridge", "tủ lạnh")

	kit = Kit.new()
	kit.frame = Kit.new()
	var pulled := []
	for y: float in [0.12, 0.62, 1.12]:
		for i in 7:
			var side := 0.18 if i % 2 == 0 else -0.18
			var goods := [Vector3(0.16, 0.2 + 0.03 * (i % 3), 0.16), Vector3(-0.78 + i * 0.26, y + 0.13, side), Color.from_hsv(fmod(i * 0.17 + y, 1.0), 0.45, 0.6)]
			if i == 2 or (i == 4 and y > 0.5):
				pulled.append(goods)
			else:
				kit.box(goods[0], goods[1], goods[2], false)
				kit.frame.box(goods[0], goods[1], goods[2], false)
	for target: Kit in [kit, kit.frame]:
		target.box(Vector3(1.9, 1.7, 0.08), Vector3(0, 0.85, 0), METAL, false)
		for y: float in [0.12, 0.62, 1.12]:
			target.box(Vector3(1.9, 0.05, 0.7), Vector3(0, y, 0), METAL.lightened(0.15), false)
	for goods: Array in pulled:
		kit.leaf([goods], goods[1], Vector3(0, 38, 0), Vector3(0.05, 0, 0.1))
	kit.shapes.append([Vector3(1.9, 1.7, 0.7), Vector3(0, 0.85, 0), Basis()])
	_save_container(kit, "shelf", "kệ hàng")

	kit = Kit.new()
	kit.box(Vector3(1.2, 1.85, 0.5), Vector3(0, 0.925, 0), Color(0.3, 0.38, 0.45))
	for x: float in [-0.4, 0.0, 0.4]:
		kit.leaf([[Vector3(0.36, 1.75, 0.02), Vector3(x, 0.93, 0.255), Color(0.36, 0.45, 0.53)], [Vector3(0.2, 0.02, 0.02), Vector3(x, 1.6, 0.27), DARK],
				[Vector3(0.2, 0.02, 0.02), Vector3(x, 1.52, 0.27), DARK], [Vector3(0.03, 0.1, 0.03), Vector3(x + 0.13, 0.95, 0.27), METAL]],
				Vector3(x - 0.18, 0, 0.255), Vector3(0, -100.0 + x * 60.0, 0))
	kit.hollow(Vector3(1.2, 1.85, 0.5), Color(0.3, 0.38, 0.45), 1)
	for x: float in [-0.2, 0.2]:
		kit.frame.box(Vector3(0.03, 1.8, 0.46), Vector3(x, 0.93, 0), Color(0.24, 0.3, 0.37), false)
	_save_container(kit, "locker", "tủ sắt")

	kit = Kit.new()
	kit.box(Vector3(0.9, 1.7, 0.4), Vector3(0, 0.85, 0), Color(0.86, 0.87, 0.86))
	kit.leaf([[Vector3(0.84, 1.62, 0.025), Vector3(0, 0.85, 0.21), Color(0.92, 0.93, 0.92)], [Vector3(0.3, 0.09, 0.02), Vector3(0, 1.25, 0.225), Color(0.75, 0.15, 0.15)],
			[Vector3(0.09, 0.3, 0.02), Vector3(0, 1.25, 0.225), Color(0.75, 0.15, 0.15)], [Vector3(0.03, 0.16, 0.03), Vector3(0.36, 0.85, 0.235), METAL]],
			Vector3(-0.42, 0, 0.21), Vector3(0, -112, 0))
	kit.hollow(Vector3(0.9, 1.7, 0.4), Color(0.86, 0.87, 0.86), 3)
	for i in 6:
		kit.frame.box(Vector3(0.09, 0.14, 0.09), Vector3(-0.28 + (i % 3) * 0.27, 0.51 + (i / 3) * 0.425, 0.02), [Color(0.75, 0.3, 0.2), Color(0.9, 0.88, 0.8), Color(0.3, 0.5, 0.65)][i % 3], false)
	_save_container(kit, "medical_cabinet", "tủ thuốc")

	kit = Kit.new()
	kit.box(Vector3(1.8, 0.08, 0.7), Vector3(0, 0.88, 0), WOOD, false)
	kit.box(Vector3(1.7, 0.84, 0.6), Vector3(0, 0.42, 0), Color(0.55, 0.2, 0.15), false)
	kit.box(Vector3(0.3, 0.12, 0.2), Vector3(-0.5, 0.98, 0), METAL, false)
	kit.box(Vector3(0.5, 0.05, 0.08), Vector3(0.3, 0.95, 0.1), METAL, false, Vector3(0, 25, 0))
	for x: float in [-0.42, 0.42]:
		_drawer(kit, Vector3(0.74, 0.22, 0.4), Vector3(x, 0.68, 0.3), Color(0.62, 0.25, 0.18), 0.26 if x < 0.0 else 0.0)
	kit.shapes.append([Vector3(1.8, 0.95, 0.7), Vector3(0, 0.475, 0), Basis()])
	_save_container(kit, "workbench", "bàn dụng cụ")

	kit = Kit.new()
	kit.box(Vector3(1.0, 0.74, 1.0), Vector3(0, 0.37, 0), WOOD.lightened(0.1))
	kit.box(Vector3(1.05, 0.1, 1.05), Vector3(0, 0.08, 0), WOOD, false)
	kit.leaf([[Vector3(1.05, 0.08, 1.05), Vector3(0, 0.76, 0), WOOD], [Vector3(0.12, 0.03, 1.0), Vector3(-0.3, 0.81, 0), WOOD.darkened(0.15)], [Vector3(0.12, 0.03, 1.0), Vector3(0.3, 0.81, 0), WOOD.darkened(0.15)]],
			Vector3(0, 0.74, -0.52), Vector3(-72, 0, 0))
	kit.hollow(Vector3(1.0, 0.72, 1.0), WOOD.lightened(0.1), 0, true)
	kit.frame.box(Vector3(1.05, 0.1, 0.03), Vector3(0, 0.08, 0.51), WOOD, false)
	_save_container(kit, "box", "thùng gỗ")

	kit = Kit.new()
	kit.box(Vector3(1.4, 0.06, 0.7), Vector3(0, 0.74, 0), WOOD.lightened(0.15), false)
	for x: float in [-0.5, 0.5]:
		kit.box(Vector3(0.36, 0.7, 0.62), Vector3(x, 0.36, 0), WOOD, false)
	for x: float in [-0.5, 0.5]:
		for y: float in [0.24, 0.54]:
			_drawer(kit, Vector3(0.3, 0.24, 0.4), Vector3(x, y, 0.3), WOOD.lightened(0.08), 0.28 if x > 0.0 and y > 0.5 else (0.16 if x < 0.0 and y < 0.5 else 0.0))
	kit.shapes.append([Vector3(1.4, 0.77, 0.7), Vector3(0, 0.385, 0), Basis()])
	_save_container(kit, "desk", "bàn làm việc")

	kit = Kit.new()
	kit.box(Vector3(1.1, 0.45, 0.6), Vector3(0, 0.225, 0), Color(0.25, 0.3, 0.18))
	kit.leaf([[Vector3(1.14, 0.08, 0.64), Vector3(0, 0.47, 0), Color(0.18, 0.22, 0.13)], [Vector3(0.1, 0.1, 0.02), Vector3(-0.35, 0.45, 0.325), METAL], [Vector3(0.1, 0.1, 0.02), Vector3(0.35, 0.45, 0.325), METAL]],
			Vector3(0, 0.45, -0.32), Vector3(-75, 0, 0))
	kit.hollow(Vector3(1.1, 0.45, 0.6), Color(0.25, 0.3, 0.18), 0, true)
	kit.frame.box(Vector3(0.4, 0.12, 0.01), Vector3(0, 0.25, 0.305), Color(0.8, 0.75, 0.5), false)
	kit.box(Vector3(0.4, 0.12, 0.01), Vector3(0, 0.25, 0.305), Color(0.8, 0.75, 0.5), false)
	_save_container(kit, "military_crate", "thùng quân sự")

	kit = Kit.new()
	kit.frame = Kit.new()
	for row in 3:
		for i in 4 - row:
			var log := [Vector3(2.0, 0.2, 0.22), Vector3(0.03 * row, 0.11 + row * 0.21, -0.36 + row * 0.12 + i * 0.24), WOOD.lightened(0.08 * (i % 3))]
			if row == 2 and i == 1:
				kit.leaf([log], log[1], Vector3(100, 6, 0), Vector3(0.05, -0.42, 0.5))
				continue
			kit.box(log[0], log[1], log[2], false)
			kit.frame.box(log[0], log[1], log[2], false)
	kit.shapes.append([Vector3(2.0, 0.65, 1.0), Vector3(0, 0.325, 0), Basis()])
	_save_container(kit, "wood_pile", "đống gỗ")

	kit = Kit.new()
	kit.box(Vector3(1.0, 1.5, 0.75), Vector3(0, 0.75, 0), Color(0.34, 0.37, 0.4))
	var gold := Color(0.8, 0.68, 0.3)
	kit.leaf([[Vector3(0.86, 1.36, 0.06), Vector3(0, 0.75, 0.39), Color(0.42, 0.45, 0.48)], [Vector3(0.3, 0.05, 0.05), Vector3(0.15, 0.8, 0.44), gold], [Vector3(0.05, 0.3, 0.05), Vector3(0.15, 0.8, 0.44), gold]],
			Vector3(-0.43, 0, 0.39), Vector3(0, -115, 0))
	kit.hollow(Vector3(1.0, 1.5, 0.75), Color(0.34, 0.37, 0.4), 2)
	for i in 5:
		kit.frame.box(Vector3(0.2, 0.07, 0.1), Vector3(-0.28 + (i % 3) * 0.24, 0.55 if i < 3 else 0.62, 0.1), gold, false)
	_save_container(kit, "safe", "két sắt")

	kit = Kit.new()
	kit.box(Vector3(1.8, 0.8, 0.5), Vector3(0, 0.4, 0), WOOD.darkened(0.2))
	kit.box(Vector3(1.8, 1.2, 0.06), Vector3(0, 1.4, -0.2), WOOD, false)
	for i in 3:
		kit.box(Vector3(1.0, 0.07, 0.05), Vector3(-0.15, 1.1 + i * 0.32, -0.13), DARK, false)
		kit.box(Vector3(0.35, 0.12, 0.05), Vector3(0.5, 1.07 + i * 0.32, -0.13), WOOD.darkened(0.4), false)
	for x: float in [-0.44, 0.44]:
		_drawer(kit, Vector3(0.8, 0.5, 0.36), Vector3(x, 0.45, 0.2), WOOD, 0.26 if x > 0.0 else 0.0)
	kit.shapes.append([Vector3(1.8, 2.0, 0.12), Vector3(0, 1.0, -0.2), Basis()])
	_save_container(kit, "gun_rack", "giá súng")

	var colors: Array[Color] = [Color(0.5, 0.22, 0.17), Color(0.3, 0.38, 0.42), Color(0.55, 0.5, 0.38)]
	for i in colors.size():
		_save_container(_make_car(colors[i], i), "car_%d" % i, "xe hỏng")


func _build_wrecks() -> void:
	var olive := Color(0.3, 0.33, 0.2)
	var kit := Kit.new()
	Shapes.tank(kit, olive)
	kit.keep_open_look()
	kit.leaf([[Vector3(0.72, 0.07, 0.72), Vector3(0.45, 2.22, 0.8), olive.darkened(0.15), Vector3(0, 14, 0)]], Vector3(0.45, 2.2, 1.14), Vector3(100, 0, 0))
	kit.recess(Vector3(0.6, 0.02, 0.6), Vector3(0.45, 2.19, 0.8))
	kit.shapes.append([Vector3(3.6, 1.12, 6.6), Vector3(0, 0.56, 0), Basis()])
	kit.shapes.append([Vector3(2.2, 1.0, 2.7), Vector3(0.05, 1.6, 0.4), Basis()])
	_save_container(kit, "tank", "xe tăng")

	kit = Kit.new()
	var paint := Color(0.66, 0.5, 0.2)
	Shapes.bus(kit, paint)
	kit.keep_open_look()
	for side: float in [-1.0, 1.0]:
		kit.leaf([[Vector3(0.05, 2.0, 0.95), Vector3(side * 1.28, 1.42, 3.5), paint.lightened(0.05)], [Vector3(0.06, 0.8, 0.7), Vector3(side * 1.285, 1.9, 3.5), DARK]],
				Vector3(side * 1.28, 0, 3.5), Vector3.ZERO, Vector3(side * 0.04, 0, -0.9))
		kit.recess(Vector3(0.02, 1.95, 0.9), Vector3(side * 1.262, 1.42, 3.5))
	kit.shapes.append([Vector3(2.5, 2.7, 9.0), Vector3(0, 1.35, 0), Basis()])
	_save_container(kit, "bus", "xe buýt")


func _make_car(color: Color, style: int) -> Kit:
	var kit := Kit.new()
	Shapes.car(kit, color, style)
	kit.keep_open_look()
	kit.leaf([[Vector3(1.6, 0.05, 1.2), Vector3(0, 0.9, -1.42), color.lightened(0.06)], [Vector3(1.4, 0.03, 1.0), Vector3(0, 0.875, -1.42), DARK]], Vector3(0, 0.89, -0.8), Vector3(52, 0, 0))
	kit.recess(Vector3(1.4, 0.015, 1.05), Vector3(0, 0.879, -1.42))
	kit.shapes.append([Vector3(1.8, 0.9, 4.1), Vector3(0, 0.45, 0), Basis()])
	kit.shapes.append([Vector3(1.6, 0.55, 2.0), Vector3(0, 1.13, 0.25), Basis()])
	return kit


## Ngăn kéo: `at` là giữa mặt trước, `size.z` là độ sâu. `pull` = 0 thì chỉ vẽ mặt ngăn, không kéo ra.
func _drawer(kit: Kit, size: Vector3, at: Vector3, color: Color, pull: float) -> void:
	var front := [[Vector3(size.x, size.y, 0.03), at + Vector3(0, 0, 0.015), color], [Vector3(size.x * 0.35, 0.03, 0.03), at + Vector3(0, 0, 0.045), DARK]]
	if pull <= 0.0:
		for entry: Array in front:
			kit.box(entry[0], entry[1], entry[2], false)
		return
	kit.leaf(front, at, Vector3.ZERO, Vector3(0, 0, pull))
	# Thân ngăn kéo chỉ thấy khi đã kéo ra.
	var body := []
	for x: float in [-1.0, 1.0]:
		body.append([Vector3(0.02, size.y * 0.75, size.z), at + Vector3(x * (size.x * 0.46), 0, -size.z / 2.0), color.darkened(0.2)])
	body.append([Vector3(size.x * 0.92, 0.02, size.z), at + Vector3(0, -size.y * 0.36, -size.z / 2.0), color.darkened(0.45)])
	kit.leaf(body, at, Vector3.ZERO, Vector3(0, 0, pull), true)


## null nếu món đồ không có phần nào mở được.
func _save_opening(kit: Kit, id: String) -> OpeningData:
	if kit.leaves.is_empty():
		return null
	var data := OpeningData.new()
	data.frame = kit.frame.commit(_material) if kit.frame else null
	for entry: Array in kit.leaves:
		data.leaves.append((entry[0] as Kit).commit(_material))
		data.pivots.append(entry[1])
		data.turns.append(entry[2])
		data.slides.append(entry[3])
	return _save_resource(data, id + "_opening") as OpeningData


func _save_container(kit: Kit, id: String, display_name: String) -> void:
	var plain := _material
	if id in VEHICLES:
		_material = load(MeshMerger.MATERIAL_PATH)
	var body := StaticBody3D.new()
	body.name = id.to_pascal_case()
	body.set_script(load("res://scripts/loot/loot_container.gd"))
	body.set("display_name", display_name)
	body.set("opening_data", _save_opening(kit, id))
	body.add_to_group("nav_source", true)
	var mesh := MeshInstance3D.new()
	mesh.mesh = _save_mesh(kit, id)
	_material = plain
	mesh.visibility_range_end = 80.0 if id.begins_with("car") or id in ["tank", "bus", "tractor", "truck", "cargo"] else 45.0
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


## Đồ đạc không lục được nhưng dời được. Gốc ở giữa mặt đáy.
func _build_furniture() -> void:
	DirAccess.make_dir_recursive_absolute("res://scenes/city/furniture")
	var cream := Color(0.88, 0.85, 0.78)
	var table := Kit.new()
	table.box(Vector3(2.0, HOME_TABLE.y, 0.7), Vector3(0, HOME_TABLE.y / 2.0, 0), WOOD)
	_save_furniture(table, "home_table", "bàn gỗ")
	# Bát đĩa và chậu hoa trên bàn ăn đi theo bàn.
	var dining := Kit.new()
	dining.box(Vector3(1.6, 0.75, 0.9), Vector3(0, 0.375, 0), WOOD.lightened(0.1))
	for x: float in [-0.4, 0.4]:
		dining.box(Vector3(0.24, 0.015, 0.24), Vector3(x, 0.758, 0), cream, false)
		dining.box(Vector3(0.07, 0.1, 0.07), Vector3(x + 0.2, 0.8, -0.2), Color(0.35, 0.5, 0.6), false)
	dining.box(Vector3(0.12, 0.2, 0.12), Vector3(0, 0.85, 0.1), Color(0.7, 0.42, 0.3), false)
	dining.box(Vector3(0.26, 0.2, 0.26), Vector3(0, 1.03, 0.1), LEAF, false, Vector3(0, 30, 0))
	_save_furniture(dining, "dining_table", "bàn ăn")
	# Ghế dài ngồi quay mặt về +X.
	var sofa := Kit.new()
	sofa.box(Vector3(0.9, 0.45, 2.2), Vector3(0, 0.225, 0), Color(0.5, 0.36, 0.34))
	sofa.box(Vector3(0.25, 0.45, 2.2), Vector3(-0.35, 0.65, 0), Color(0.44, 0.31, 0.29), false)
	for z: float in [-0.75, 0.7]:
		sofa.box(Vector3(0.18, 0.36, 0.42), Vector3(-0.12, 0.66, z), Color(0.82, 0.66, 0.4), false, Vector3(0, 0, 14))
	_save_furniture(sofa, "sofa", "ghế dài")
	var plant := Kit.new()
	plant.box(Vector3(0.34, 0.36, 0.34), Vector3(0, 0.18, 0), Color(0.66, 0.4, 0.28))
	for i in 5:
		plant.box(Vector3(0.1, 0.7, 0.04), Vector3(0, 0.66, 0) + Vector3(0.14, 0, 0).rotated(Vector3.UP, i * TAU / 5.0), LEAF.lightened(0.05 * (i % 3)), false, Vector3(12 * sin(i * 2.0), i * 72, 18))
	_save_furniture(plant, "potted_plant", "chậu cây")
	for i in 2:
		var bed := Kit.new()
		bed.box(Vector3(1.4, 0.45, 2.0), Vector3(0, 0.225, 0), [Color(0.35, 0.42, 0.52), Color(0.5, 0.36, 0.34)][i])
		bed.box(Vector3(1.4, 0.12, 0.5), Vector3(0, 0.5, 0.7), Color(0.85, 0.83, 0.78), false)
		_save_furniture(bed, "old_bed_%d" % i, "giường cũ")
	var lobby := Kit.new()
	lobby.box(Vector3(2.4, 1.05, 0.6), Vector3(0, 0.525, 0), WOOD)
	_save_furniture(lobby, "lobby_desk", "quầy gỗ")


func _save_furniture(kit: Kit, id: String, display_name: String) -> void:
	var body := StaticBody3D.new()
	body.name = id.to_pascal_case()
	body.set_script(load("res://scripts/world/furniture.gd"))
	body.set("display_name", display_name)
	body.add_to_group("nav_source", true)
	var mesh := MeshInstance3D.new()
	mesh.mesh = _save_mesh(kit, id)
	mesh.visibility_range_end = 45.0
	_add(body, mesh, "Mesh", body)
	_add_shapes(kit, body, body)
	_save_scene(body, "res://scenes/city/furniture/%s.tscn" % id)


# --- Nhà ---

## contents: [loại, x, z, góc quay, bảng đồ, độ cao sàn (tùy chọn)].
## doors: [x, z, góc quay, độ cao sàn, có thể kẹt (tùy chọn)] của cửa có cánh.
## furniture: [loại, vị trí, góc quay] của đồ đạc dời được.
func _save_building(kit: Kit, id: String, contents: Array, doors: Array = [], furniture: Array = []) -> void:
	var building := Node3D.new()
	building.name = id.to_pascal_case()
	_add_static(kit, id, building)
	_far_parts[id] = kit.far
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
	for entry: Array in furniture:
		var body := _instance("res://scenes/city/furniture/%s.tscn" % entry[0])
		body.position = entry[1]
		body.rotation_degrees.y = entry[2]
		_add(building, body, (entry[0] as String).to_pascal_case(), building)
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
func _shell(size: Vector3, color: Color, front: Array, back: Array, left: Array, right: Array, has_roof := true,
		kind := BreakableWalls.Kind.BRICK) -> Kit:
	var kit := Kit.new()
	var x := size.x / 2.0 - WALL / 2.0
	var z := size.z / 2.0 - WALL / 2.0
	kit.wall_kind = kind
	if kind == BreakableWalls.Kind.PARTITION:
		kit.wall_look = Kit.LOOK_PLANK
	kit.wall(Vector2(-x, z), Vector2(x, z), size.y, color, _holes(front))
	kit.wall(Vector2(-x, -z), Vector2(x, -z), size.y, color, _holes(back))
	kit.wall(Vector2(-x, -z), Vector2(-x, z), size.y, color.darkened(0.06), _holes(left))
	kit.wall(Vector2(x, -z), Vector2(x, z), size.y, color.darkened(0.06), _holes(right))
	kit.wall_kind = BreakableWalls.Kind.PARTITION
	kit.wall_look = -1.0
	kit.box(Vector3(size.x, 0.03, size.z), Vector3(0, FLOOR_Y - 0.015, 0), color.darkened(0.45), false)
	if has_roof:
		kit.box(Vector3(size.x + 0.5, 0.2, size.z + 0.5), Vector3(0, size.y + 0.1, 0), color.darkened(0.35))
		# Gờ mái và cục nóng điều hòa.
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(size.x + 0.5, 0.35, 0.14), Vector3(0, size.y + 0.35, side * (size.z / 2.0 + 0.18)), color.darkened(0.2), false)
			kit.box(Vector3(0.14, 0.35, size.z + 0.5), Vector3(side * (size.x / 2.0 + 0.18), size.y + 0.35, 0), color.darkened(0.2), false)
		_roof_gear(kit, size)
	_drain_pipes(kit, size)
	return kit


## Đồ trên mái bằng: cục nóng, ống thông gió, bồn nước, chảo ăng ten. Chỉ để nhìn.
func _roof_gear(kit: Kit, size: Vector3) -> void:
	var y := size.y + 0.2
	var at := Vector3(size.x * 0.25, y, -size.z * 0.2)
	kit.box(Vector3(1.0, 0.7, 0.8), at + Vector3(0, 0.38, 0), METAL.lightened(0.15), false)
	kit.frustum(0.28, 0.28, 0.04, at + Vector3(0, 0.38, 0.4), DARK, false, 10, Vector3(90, 0, 0))
	for i in 3:
		kit.box(Vector3(0.9, 0.03, 0.02), at + Vector3(0, 0.2 + i * 0.18, 0.45), METAL.darkened(0.2), false)
	for i in 2:
		var vent := Vector3(-size.x * 0.12 + i * 0.7, y, -size.z * 0.3)
		kit.frustum(0.1, 0.1, 0.7, vent, METAL, false, 8)
		kit.frustum(0.2, 0.06, 0.16, vent + Vector3(0, 0.7, 0), METAL.darkened(0.25), false, 8)
	if size.x > 10.0:
		var tank := Vector3(-size.x * 0.32, y, size.z * 0.12)
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			kit.box(Vector3(0.08, 0.7, 0.08), tank + Vector3(corner.x * 0.5, 0.35, corner.y * 0.5), DARK, false)
		kit.frustum(0.75, 0.75, 1.3, tank + Vector3(0, 0.7, 0), Color(0.5, 0.42, 0.33), false, 10)
		kit.frustum(0.8, 0.1, 0.4, tank + Vector3(0, 2.0, 0), Color(0.36, 0.3, 0.25), false, 10)
	var dish := Vector3(size.x * 0.4, y, size.z * 0.32)
	kit.box(Vector3(0.06, 0.8, 0.06), dish + Vector3(0, 0.4, 0), METAL, false)
	kit.frustum(0.12, 0.45, 0.16, dish + Vector3(0, 0.8, 0), CONCRETE.lightened(0.3), false, 10, Vector3(55, 20, 0))


func _drain_pipes(kit: Kit, size: Vector3) -> void:
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * (size.x / 2.0 - 0.25), 0, -side * (size.z / 2.0 + 0.07))
		kit.frustum(0.05, 0.05, size.y, at, METAL.darkened(0.2), false, 6)
		for i in 3:
			kit.box(Vector3(0.16, 0.05, 0.12), at + Vector3(0, size.y * (0.15 + 0.33 * i), 0), METAL.darkened(0.4), false)


## Mái ngói của nhà nhỏ: trần phẳng bên dưới, hai mái dốc và ống khói bên trên.
func _house_roof(kit: Kit, size: Vector3, roof: Color, wall_color: Color) -> void:
	kit.box(Vector3(size.x, 0.2, size.z), Vector3(0, size.y + 0.1, 0), wall_color.darkened(0.35))
	kit.gable(Vector3(size.x, size.y + 0.2, size.z), HOUSE_RISE, roof, Color(wall_color, Kit.LOOK_BRICK))
	var stack := Vector3(size.x * 0.28, size.y + 0.9, -size.z * 0.2)
	kit.box(Vector3(0.7, 2.4, 0.7), stack + Vector3(0, 1.1, 0), Color(0.5, 0.3, 0.24, Kit.LOOK_BRICK), false)
	kit.box(Vector3(0.86, 0.14, 0.86), stack + Vector3(0, 2.3, 0), CONCRETE.darkened(0.2), false)
	kit.frustum(0.17, 0.14, 0.35, stack + Vector3(0, 2.37, 0), Color(0.45, 0.24, 0.17), false, 8)


## Bậc thềm, mái che cửa và đèn hiên cho nhà nhỏ; cửa ở `x`, mặt tiền +Z.
func _porch(kit: Kit, x: float, size: Vector3, roof: Color) -> void:
	var z := size.z / 2.0
	for side: float in [-1.0, 1.0]:
		kit.beam(Vector3(x + side * 0.75, 2.05, z), Vector3(x + side * 0.75, 2.42, z + 0.75), 0.07, WOOD)
		var edge := side * 0.95
		kit.add_sheet([Vector3(x + edge, 2.42, z), Vector3(x + edge, 2.42, z + 0.95), Vector3(x + edge, 2.75, z)], WOOD.darkened(0.1))
	kit.box(Vector3(2.0, 0.08, 1.05), Vector3(x, 2.58, z + 0.5), Color(roof, Kit.LOOK_TILE), false, Vector3(19, 0, 0))
	kit.box(Vector3(0.12, 0.2, 0.12), Vector3(x + 0.85, 1.85, z + 0.07), Color(0.85, 0.75, 0.5), false)


func _holes(list: Array) -> Array:
	return list.map(func(hole: Array) -> Array: return [hole[0], hole[1][0], hole[1][1], hole[1][2]])


func _build_buildings() -> void:
	var paints: Array[Color] = [Color(0.72, 0.62, 0.48), Color(0.58, 0.63, 0.62), Color(0.66, 0.44, 0.35)]
	for i in paints.size():
		var kit := _shell(Vector3(9, 3, 8), paints[i], [[2.4, DOOR], [6.6, WINDOW]], [[2.4, WINDOW], [6.6, WINDOW]],
				[[4.0, WINDOW]], [[4.0, WINDOW]], false)
		var tiles: Color = [Color(0.5, 0.2, 0.14), Color(0.27, 0.3, 0.34), Color(0.36, 0.25, 0.18)][i]
		_house_roof(kit, Vector3(9, 3, 8), tiles, paints[i])
		_porch(kit, -2.0, Vector3(9, 3, 8), tiles)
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
	kit.box(Vector3(11, height, 11), Vector3(0, 3.2 + height / 2.0, 0), Color(color, Kit.LOOK_BRICK))
	_roof_gear(kit, Vector3(11, 3.4 + height, 11))
	kit.box(Vector3(11.4, 0.4, 11.4), Vector3(0, 3.4 + height, 0), color.darkened(0.3))
	for level in floors:
		var y := 4.7 + level * 3.0
		# Gờ phân tầng.
		kit.box(Vector3(11.16, 0.14, 11.16), Vector3(0, y - 1.35, 0), color.lightened(0.08), false)
		for turn in 4:
			var basis := Basis(Vector3.UP, turn * PI / 2.0)
			for offset: float in [-3.6, 0.0, 3.6]:
				_upper_window(kit, basis, Vector3(offset, y, 5.5), (level * 5 + turn * 3 + int(offset)) % 7, color)
		if level % 2 == 0:
			_balcony(kit, Vector3(3.6, y - 0.9, 5.5), color)
			_balcony(kit, Vector3(-3.6, y - 0.9, 5.5), color)
		else:
			_balcony(kit, Vector3(0, y - 0.9, 5.5), color)
	_save_building(kit, "apartment_%d" % index, [
		["counter", -2.0, -4.9, 0, "food"], ["wardrobe", -4.9, -2.0, 90, "home"], ["fridge", 0.6, -4.8, 0, "food"],
		["wardrobe", 4.9, -3.0, -90, "home"], ["desk", 4.6, 2.6, -90, "home"], ["box", -4.5, 4.2, 10, "home"],
	])


## Cửa sổ tầng trên của khối đặc: khung lồi, kính, vài ô che ván, rèm hoặc gắn máy lạnh theo `style`.
func _upper_window(kit: Kit, basis: Basis, at: Vector3, style: int, color: Color) -> void:
	# Chỉ dựng mặt nhìn thấy từ ngoài: cả khu có hàng trăm cửa sổ.
	var no_back: Array[Vector3] = [Vector3.FORWARD]
	var only_front: Array[Vector3] = [Vector3.FORWARD, Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT]
	var place := func(size: Vector3, offset: Vector3, tint: Color, hidden: Array[Vector3]) -> void:
		kit.add_box(size, basis * (at + offset), tint, basis, hidden)
	place.call(Vector3(1.84, 1.64, 0.1), Vector3.ZERO, Kit.TRIM.darkened(0.1), no_back)
	place.call(Vector3(1.6, 1.4, 0.13), Vector3.ZERO, Color(GLASS, Kit.LOOK_GLASS), only_front)
	place.call(Vector3(2.0, 0.08, 0.34), Vector3(0, -0.84, 0.08), color.lightened(0.15), no_back)
	if style == 0:
		for i in 3:
			kit.add_box(Vector3(1.8, 0.22, 0.04), basis * (at + Vector3(0, -0.42 + i * 0.42, 0.09)), WOOD.darkened(0.08 * i), basis * Basis(Vector3.BACK, 0.12 * (i - 1)), only_front)
		return
	if style == 1 or style == 4:
		place.call(Vector3(0.72, 1.3, 0.135), Vector3(-0.41, 0, 0), Color(0.62, 0.5, 0.4) if style == 1 else Color(0.45, 0.52, 0.55), only_front)
	elif style == 3:
		place.call(Vector3(0.8, 0.5, 0.45), Vector3(0.3, -1.16, 0.25), METAL.lightened(0.2), no_back)
		place.call(Vector3(0.6, 0.34, 0.02), Vector3(0.3, -1.16, 0.48), DARK, only_front)
	place.call(Vector3(0.06, 1.4, 0.15), Vector3.ZERO, Kit.TRIM, only_front)
	place.call(Vector3(1.6, 0.05, 0.15), Vector3(0, 0.25, 0), Kit.TRIM, only_front)


func _balcony(kit: Kit, at: Vector3, color: Color) -> void:
	kit.add_box(Vector3(2.5, 0.14, 1.0), at + Vector3(0, -0.02, 0.5), color.darkened(0.2), Basis.IDENTITY, [Vector3.FORWARD])
	kit.add_box(Vector3(2.5, 0.06, 0.06), at + Vector3(0, 0.95, 0.96), DARK)
	for side: float in [-1.0, 1.0]:
		kit.add_box(Vector3(0.06, 0.06, 1.0), at + Vector3(side * 1.22, 0.95, 0.5), DARK, Basis.IDENTITY, [Vector3.FORWARD, Vector3.BACK])
		kit.add_sheet([at + Vector3(side * 1.1, -0.08, 0), at + Vector3(side * 1.1, -0.08, 0.7), at + Vector3(side * 1.1, -0.6, 0)], color.darkened(0.25))
	for i in 9:
		kit.add_box(Vector3(0.03, 0.95, 0.03), at + Vector3(-1.22 + i * 0.305, 0.48, 0.96), DARK, Basis.IDENTITY, [Vector3.UP, Vector3.DOWN])


## Phần thân cao ốc phía trên: khối đặc, mỗi tầng một dải kính chạy quanh, nên rất nhẹ.
func _glass_body(kit: Kit, size: Vector2, bottom: float, floors: int, frame: Color, glass: Color) -> void:
	var height := floors * STOREY
	kit.box(Vector3(size.x, height, size.y), Vector3(0, bottom + height / 2.0, 0), frame)
	for level in floors:
		var tint := glass.lightened(0.05 * (level % 3))
		kit.box(Vector3(size.x + 0.05, 2.15, size.y + 0.05), Vector3(0, bottom + level * STOREY + 1.75, 0), Color(tint, Kit.LOOK_GLASS), false)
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
	_roof_gear(kit, Vector3(size.x, top + 0.3, size.y))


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
		kit.box(Vector3(7.5, 6.0, 7.5), Vector3(0, top + 3.4, 0), Color(glass, Kit.LOOK_GLASS), false)
	if index > 0:
		kit.frustum(0.2, 0.05, 9.0, Vector3(-1.5, top + 3.5, 0), METAL, false, 6)
		for i in 3:
			kit.frustum(0.5 - i * 0.12, 0.5 - i * 0.12, 0.06, Vector3(-1.5, top + 7.0 + i * 1.6, 0), Color(0.6, 0.2, 0.15), false, 8)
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
	var furniture := []
	for level in 4:
		var y := level * STOREY
		kit.base = y
		var front := [[9.0, 1.4, 1.0, 2.1], [11.8, 1.4, 1.0, 2.1]]
		front.append_array([[3.7, 2.2, 0.0, 2.4]] if level == 0 else [[1.8, 1.4, 1.0, 2.1], [5.6, 1.4, 1.0, 2.1]])
		kit.wall_kind = BreakableWalls.Kind.BRICK
		kit.wall(Vector2(-7.4, 6.4), Vector2(7.4, 6.4), STOREY, paint, front)
		kit.wall(Vector2(-7.4, -6.4), Vector2(7.4, -6.4), STOREY, paint, [[2.4, 1.4, 1.0, 2.1], [6.4, 1.4, 1.0, 2.1]])
		kit.wall(Vector2(-7.4, -6.4), Vector2(-7.4, 6.4), STOREY, paint.darkened(0.06), [[2.7, 1.4, 1.0, 2.1], [10.1, 1.4, 1.0, 2.1]])
		kit.wall(Vector2(7.4, -6.4), Vector2(7.4, 6.4), STOREY, paint.darkened(0.06), [[10.4, 1.4, 1.0, 2.1]])
		kit.wall_kind = BreakableWalls.Kind.PARTITION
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
		furniture.append(["old_bed_0", Vector3(6.5, y, 5.2), 0.0])
		contents.append_array([
			["wardrobe", 6.95, 2.2, -90, "home", y],
			["wardrobe", -6.95, -4.8, 90, "home", y], ["desk", 1.6, -5.9, 0, "home", y], ["box", 2.8, -2.0, 15, "home", y],
		])
		if is_home:
			_furnish_home(kit, y)
			furniture.append_array([
				["home_table", Vector3(HOME_TABLE.x, y, HOME_TABLE.z), 0.0], ["dining_table", Vector3(-2.4, y, 4.4), 0.0],
				["sofa", Vector3(-6.8, y, 3.8), 0.0], ["potted_plant", Vector3(-6.95, y, 5.9), 0.0],
			])
			contents.append_array([
				["fridge", -0.2, 1.55, 0, "food", y], ["counter", -1.8, 1.5, 0, "food", y], ["wardrobe", -4.2, 1.4, 0, "home", y],
			])
			continue
		contents.append_array([["fridge", 0.55, 2.0, 90, "food", y], ["counter", 0.5, 3.6, 90, "food", y]])
		if level > 0:
			furniture.append(["old_bed_1", Vector3(-6.4, y, 5.2), 0.0])
			contents.append_array([["counter", -0.5, 4.4, -90, "food", y], ["wardrobe", -1.2, 1.4, 0, "home", y]])
		else:
			furniture.append(["lobby_desk", Vector3(-6.0, 0.0, 3.4), 0.0])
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
	_save_building(kit, "home_tower", contents, doors, furniture)


## Trang trí cố định của căn hộ người chơi. Bàn, ghế, chậu cây là đồ rời, xem _build_furniture().
func _furnish_home(kit: Kit, y: float) -> void:
	# Tất cả dưới đây nằm chung một mesh với tòa nhà nên không thêm lượt vẽ nào.
	var trim := Color(0.88, 0.85, 0.78)
	var rug := Color(0.52, 0.2, 0.17)
	for ring: Array in [[2.4, 3.0, rug], [2.1, 2.7, Color(0.85, 0.72, 0.5)], [1.9, 2.5, rug.darkened(0.25)], [0.9, 1.3, Color(0.8, 0.62, 0.4)]]:
		kit.box(Vector3(ring[0], 0.012, ring[1]), Vector3(-5.2, y + 0.045 + 0.004 * (2.4 - ring[0]) * 4.0, 3.8), ring[2], false)
	# Chân tường.
	for wall: Array in [[-3.05, 1.3, 8.4], [4.95, 1.3, 4.6]]:
		kit.box(Vector3(wall[2], 0.12, 0.03), Vector3(wall[0], y + 0.06, 1.115), trim, false)
	kit.box(Vector3(14.6, 0.12, 0.03), Vector3(0, y + 0.06, 6.285), trim, false)
	for x: float in [-7.285, 7.285]:
		kit.box(Vector3(0.03, 0.12, 5.2), Vector3(x, y + 0.06, 3.7), trim, false)
	# Khung cửa sổ, thanh treo và rèm vén hai bên.
	for x: float in [-5.6, -1.8, 1.6, 4.4]:
		kit.box(Vector3(1.6, 0.06, 0.16), Vector3(x, y + 0.97, 6.24), trim, false)
		kit.box(Vector3(2.1, 0.035, 0.035), Vector3(x, y + 2.3, 6.2), DARK, false)
		for side: float in [-1.0, 1.0]:
			for fold in 3:
				kit.box(Vector3(0.09, 1.5, 0.05 + 0.03 * (fold % 2)), Vector3(x + side * (0.78 + fold * 0.085), y + 1.54, 6.21), Color(0.62, 0.34, 0.26).lightened(0.08 * (fold % 2)), false)
	# Tranh treo tường: [vị trí, màu nền, màu giữa].
	for art: Array in [[Vector3(4.4, 1.75, 1.115), Color(0.3, 0.46, 0.55), Color(0.85, 0.66, 0.36)], [Vector3(3.2, 1.8, 1.115), Color(0.45, 0.55, 0.36), Color(0.82, 0.8, 0.66)], [Vector3(-5.9, 1.75, 1.115), Color(0.66, 0.4, 0.28), Color(0.25, 0.28, 0.4)]]:
		kit.box(Vector3(0.76, 0.56, 0.025), art[0] + Vector3(0, y, 0), WOOD.darkened(0.25), false)
		kit.box(Vector3(0.66, 0.46, 0.03), art[0] + Vector3(0, y, 0.002), art[1], false)
		kit.box(Vector3(0.66, 0.16, 0.032), art[0] + Vector3(0, y - 0.15, 0.003), art[1].darkened(0.35), false)
		kit.box(Vector3(0.14, 0.14, 0.034), art[0] + Vector3(0.14, y + 0.08, 0.004), art[2], false)
	# Đèn trần, phần sáng thật do _add_home_plaza đặt.
	for x: float in [-4.0, 3.6]:
		kit.box(Vector3(0.025, 0.5, 0.025), Vector3(x, y + 2.8, 3.7), DARK, false)
		kit.box(Vector3(0.44, 0.16, 0.44), Vector3(x, y + 2.5, 3.7), Color(0.98, 0.9, 0.7), false)
		kit.box(Vector3(0.5, 0.03, 0.5), Vector3(x, y + 2.59, 3.7), WOOD, false)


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
	bank.wall_kind = Kit.SOLID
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

func _build_city(wild: RefCounted, outskirts: RefCounted) -> void:
	var city := Node3D.new()
	city.name = "City"
	city.set_script(load("res://scripts/world/city.gd"))
	city.set("map_seed", 0)
	root.add_child(city)
	_add_environment(city)

	var ground := Kit.new()
	ground.box(Vector3(PITCH * 5 + 4, 0.4, PITCH * 5 + 4), Vector3(0, -0.2, 0), DUST, false)
	# Một khối va chạm duy nhất cho cả thế giới, không có mối nối để vấp.
	var world := PITCH * 15.0 + 46.0
	ground.shapes.append([Vector3(world, 0.4, world), Vector3(0, -0.2, 0), Basis()])
	_add_ring_roads()
	_add_cliffs()
	ground.box(Vector3(PITCH * 5 + 4, 0.012, PITCH * 5 + 4), Vector3(0, 0.0, 0), ASPHALT, false)
	for i in 6:
		var line := (i - 2.5) * PITCH
		for step in 28:
			var along := (step - 13.5) * 6.0
			ground.box(Vector3(0.16, 0.012, 2.2), Vector3(line, 0.004, along), Color(0.75, 0.7, 0.55), false)
			ground.box(Vector3(2.2, 0.012, 0.16), Vector3(along, 0.004, line), Color(0.75, 0.7, 0.55), false)

	for row in 5:
		for column in 5:
			var center := Vector3((column - 2) * PITCH, 0, (row - 2) * PITCH)
			ground.box(Vector3(BLOCK, 0.02, BLOCK), center + Vector3(0, 0.012, 0), SIDEWALK, false)
			_build_block(city, LAYOUT[row][column], center)
	_add_streets(city)
	_add_decor(city)
	var ground_node := Node3D.new()
	_add(city, ground_node, "Ground", city)
	var mesh := MeshInstance3D.new()
	mesh.mesh = _save_mesh(ground, "ground", load("res://assets/city/street.tres"))
	_add(ground_node, mesh, "Mesh", city)
	var body := StaticBody3D.new()
	body.add_to_group("nav_source", true)
	_add(ground_node, body, "Body", city)

	var player := _instance("res://scenes/player/player.tscn")
	player.transform = _start
	var gear: Array[ItemData] = [load("res://resources/items/knife.tres")]
	player.set("starting_gear", gear)
	_add(city, player, "Player", city)
	_add_survivors(city)
	_add_raiders(city)
	print("Thành phố xong lúc %d ms" % Time.get_ticks_msec())
	wild.build(city, ground_node)
	print("Rừng, nông trại xong lúc %d ms" % Time.get_ticks_msec())
	outskirts.build(city, ground_node)
	print("Vùng ngoài xong lúc %d ms" % Time.get_ticks_msec())
	_add_shapes(ground, body, city)
	var frame := MeshInstance3D.new()
	frame.mesh = _save_mesh(_frame, "frame")
	_add(ground_node, frame, "Frame", city)
	var cliffs := StaticBody3D.new()
	_add(ground_node, cliffs, "Cliffs", city)
	_add_shapes(_frame, cliffs, city)
	_add_spawner(city)
	city.set("footprints", _footprints)

	var chunks := _split_into_chunks(city)
	print("Ghép xong lúc %d ms" % Time.get_ticks_msec())
	await _bake_navigation(chunks)
	root.remove_child(city)
	var cells: Array[Vector2i] = []
	for chunk in chunks.get_children():
		if not chunk.name.begins_with("Chunk"):
			continue
		var cell := ChunkStreamer.cell_of(chunk.get_meta("center"))
		chunk.remove_meta("center")
		cells.append(cell)
		chunks.remove_child(chunk)
		_save_scene(chunk, ChunkStreamer.SCENE_PATH % [cell.x, cell.y])
	chunks.set("cells", cells)
	# Lúc chơi thì mỗi lần một bản đồ.
	city.set("map_seed", -1)
	var buildings := _footprints.size()
	_save_scene(city, "res://scenes/city/city.tscn")
	print("Xong: %d tòa nhà, %d điểm zombie" % [buildings, _spawns.size()])


## Đường vành đai chạy dọc ranh giới các vùng, để đường của vùng nào cũng nối được với nhau dù đổi chỗ.
func _add_ring_roads() -> void:
	var length := PITCH * 5.0
	for line: float in [-PITCH * 2.5, PITCH * 2.5]:
		for side: float in [-1.0, 1.0]:
			var middle := side * PITCH * 5.0
			_frame.box(Vector3(RING_ROAD, 0.01, length), Vector3(line, 0.05, middle), RING_COLOR, false)
			_frame.box(Vector3(length, 0.01, RING_ROAD), Vector3(middle, 0.052, line), RING_COLOR, false)
			for i in 28:
				var along := middle + (i - 13.5) * 6.0
				_frame.box(Vector3(0.16, 0.01, 1.8), Vector3(line, 0.056, along), RING_COLOR.lightened(0.25), false)
				_frame.box(Vector3(1.8, 0.01, 0.16), Vector3(along, 0.058, line), RING_COLOR.lightened(0.25), false)


## Vách đá bốn cạnh thế giới, mặt chắn đúng mép ô ngoài cùng. Không nằm trong nav_source: ô nướng cạnh vách
## sẽ hụt mép, và hở ra khi vùng xoay cạnh đó vào trong.
func _add_cliffs() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 263
	var half := PITCH * 7.5
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI / 2.0)
		_frame.shapes.append([Vector3(half * 2 + 12, 12, 4), turn * Vector3(0, 6, -half - 2), turn])
		var count := 74
		for i in count:
			var along := lerpf(-half - 8.0, half + 8.0, (i + 0.5) / count)
			var height := random.randf_range(6.0, 16.0)
			_frame.box(Vector3(random.randf_range(8, 11), height, random.randf_range(5, 9)), turn * Vector3(along, height / 2.0 - 0.8, -half - 5.0),
					ROCK.darkened(random.randf_range(0.0, 0.15)), false,
					Vector3(random.randf_range(-7, 7), side * 90.0 + random.randf_range(-18, 18), random.randf_range(-7, 7)))


## Ô chứa điểm; thứ nằm quá mép bản đồ thì tính vào ô gần nhất.
func _cell(point: Vector3) -> Vector2i:
	var cell := ChunkStreamer.cell_of(point)
	if _cells.has(cell):
		return cell
	var nearest := Vector2i.ZERO
	for other in _cells:
		if ChunkStreamer.distance_to_cell(other, point) < ChunkStreamer.distance_to_cell(nearest, point):
			nearest = other
	return nearest


func _add_far_boxes(parts: Array, at: Transform3D) -> void:
	var cell := _cell(at.origin)
	var boxes: Array = _far_boxes.get_or_add(cell, [])
	for part: Array in parts:
		boxes.append([part[0], at * (part[1] as Vector3), part[2], at.basis * (part[3] as Basis)] + part.slice(4))


## Chia mọi thứ đứng yên một chỗ vào ô chứa nó; chỉ nền đất, ánh sáng và người chơi luôn có mặt.
func _split_into_chunks(city: Node3D) -> Node3D:
	var chunks := Node3D.new()
	chunks.set_script(load("res://scripts/world/chunk_streamer.gd"))
	var moving := city.get_children().filter(func(child: Node) -> bool:
		return child is Node3D and not child.name in [&"Sun", &"Ground", &"Player"])
	_add(city, chunks, "Chunks", city)
	var by_cell: Dictionary[Vector2i, Node3D] = {}
	for child: Node3D in moving:
		var cell := _cell(child.position)
		if not by_cell.has(cell):
			var chunk := Node3D.new()
			chunk.name = "Chunk_%d_%d" % [cell.x, cell.y]
			chunk.set_meta("center", Vector3(cell.x, 0, cell.y) * PITCH)
			chunks.add_child(chunk)
			by_cell[cell] = chunk
		var owned := child.find_children("*", "", true, true).filter(func(node: Node) -> bool: return node.owner == city)
		owned.append(child)
		for node: Node in owned:
			node.owner = null
		city.remove_child(child)
		by_cell[cell].add_child(child, true)
		for node: Node in owned:
			node.owner = by_cell[cell]
	for cell in by_cell:
		_attach_decor(by_cell[cell], cell)
	for cell in _far_boxes:
		if _far_boxes[cell].is_empty():
			continue
		var kit := Kit.new()
		for part: Array in _far_boxes[cell]:
			if part.size() > 4:
				kit.add_frustum(part[0].x, part[0].z, part[0].y, part[1], part[2], part[4], part[3])
			else:
				kit.add_box(part[0], part[1], part[2], part[3])
		var far := MeshInstance3D.new()
		far.mesh = _save_mesh(kit, "far_%d_%d" % [cell.x, cell.y])
		far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_add(chunks, far, "Far_%d_%d" % [cell.x, cell.y], city)
	return chunks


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
		"F":
			_add_crash_site(city, props, center)
		"R":
			_add_raider_camp(city, props, center)
		"X":
			_add_checkpoint(city, props, center)
	for x: float in [-12.6, 12.6]:
		_light_pole(props, Vector3(x, 0, 12.6))
	_add_props(city, props, center)


## Phần đứng yên của một ô: mesh, va chạm, tường phá được và hình nhìn từ xa.
func _add_props(city: Node3D, props: Kit, center: Vector3) -> void:
	var holder := Node3D.new()
	holder.position = center
	_add(city, holder, "Props", city)
	var props_name := "props_%d_%d" % [roundi(center.x / PITCH) + 2, roundi(center.z / PITCH) + 2]
	if not props.vertices.is_empty():
		var mesh := MeshInstance3D.new()
		mesh.mesh = _save_mesh(props, props_name)
		_add(holder, mesh, "Mesh", city)
	var body := StaticBody3D.new()
	body.add_to_group("nav_source", true)
	_add(holder, body, "Body", city)
	_add_shapes(props, body, city)
	_add_walls(props, props_name, holder, city)
	_add_far_boxes(props.far, holder.transform)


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
		_add_clock_tower(props)
		return
	_add_radio_tower(props)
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
	# Hai đèn trần ấm, không đổ bóng, tắt hẳn khi đứng xa.
	for x: float in [-4.0, 3.6]:
		var lamp := OmniLight3D.new()
		lamp.position = tower + Vector3(x, 3 * STOREY + 2.2, 3.7)
		lamp.light_color = Color(1.0, 0.8, 0.55)
		lamp.light_energy = 0.9
		lamp.omni_range = 5.5
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 14.0
		lamp.distance_fade_length = 6.0
		_add(city, lamp, "HomeLamp", city)
	# Đứng cạnh bàn để đồ, lưng dựa vách hành lang.
	var safe := _instance("res://scenes/buildings/code_safe.tscn")
	safe.position = tower + Vector3(5.98, 3 * STOREY, 1.4)
	_add(city, safe, "CodeSafe", city)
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
	props.wall_kind = BreakableWalls.Kind.SHEET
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
	_add_far_boxes(_far_parts[id], building.transform)
	var bounds := (building.get_node("Mesh") as MeshInstance3D).mesh.get_aabb()
	var size := Vector2(bounds.size.x, bounds.size.z) if absf(angle) != 90.0 else Vector2(bounds.size.z, bounds.size.x)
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


## Khu phố đổi chỗ mỗi lần chơi, nên thứ gì trên đường cũng phải nằm trọn về một bên vạch giữa đường (cũng là mép ô).
## `line` là số thứ tự đường 0-5; hai đường ngoài cùng chỉ dùng nửa phía thành phố.
func _lane(line: int, offset: float) -> float:
	var side := 1.0 if line == 0 else (-1.0 if line == 5 else (1.0 if offset >= 0.0 else -1.0))
	return (line - 2.5) * PITCH + side * absf(offset)


## Độ lệch ngẫu nhiên trong một làn xe.
func _lane_offset(random: RandomNumberGenerator) -> float:
	return random.randf_range(2.0, 2.6) * (1.0 if random.randf() < 0.5 else -1.0)


func _add_streets(city: Node3D) -> void:
	for i in 6:
		for step in 5:
			var along := (step - 2) * PITCH
			for spot: Vector2 in [Vector2(0.8, _random.randf_range(-9, 9)), Vector2(-0.8, _random.randf_range(-9, 9)), Vector2(2.8, 12.0), Vector2(-2.8, -12.0)]:
				_spawns.append(Vector3(_lane(i, spot.x), 0.05, along + spot.y))
				_spawns.append(Vector3(along + spot.y, 0.05, _lane(i, spot.x)))
			if _random.randf() < 0.55:
				_prop(city, "car_%d" % _random.randi_range(0, 2), Vector3(_lane(i, _lane_offset(_random)), 0,
						along + _random.randf_range(-9, 9)), _random.randf_range(-35, 35), "street")
			if _random.randf() < 0.45:
				_prop(city, "car_%d" % _random.randi_range(0, 2), Vector3(along + _random.randf_range(-9, 9), 0,
						_lane(i, _lane_offset(_random))), 90 + _random.randf_range(-35, 35), "street")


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


# --- Trang trí và dấu vết chiến tranh ---
# Dùng bộ ngẫu nhiên riêng (_decor_random) để thêm bớt ở đây không làm đổi vị trí nhà và xe cũ.

## Đặt gốc và hướng cho các lệnh _deco() tiếp theo. Cả món nằm trong ô chứa gốc.
func _at(anchor: Vector3, yaw := 0.0) -> void:
	_anchor = anchor
	_yaw = yaw


func _deco(size: Vector3, at: Vector3, color: Color, solid := false, angles := Vector3.ZERO) -> void:
	var cell := _cell(_anchor)
	var kit: Kit = _decor.get_or_add(cell, Kit.new())
	var point := _anchor + at.rotated(Vector3.UP, deg_to_rad(_yaw)) - Vector3(cell.x, 0, cell.y) * PITCH
	kit.box(size, point, color, solid, angles + Vector3(0, _yaw, 0))


## Chỗ trống trên đường, cách xe cộ và các món đã đặt. Trả về [vị trí, hướng dọc đường].
func _free_road_spot(radius: float) -> Array:
	for attempt in 200:
		var line := _lane(_decor_random.randi_range(1, 4), 2.6 if _decor_random.randf() < 0.5 else -2.6)
		var along := (_decor_random.randi_range(0, 4) - 2) * PITCH + _decor_random.randf_range(-9, 9)
		var is_north := _decor_random.randf() < 0.5
		var spot := Vector3(line, 0, along) if is_north else Vector3(along, 0, line)
		if _claim(spot, radius):
			return [spot, 0.0 if is_north else 90.0]
	push_error("Hết chỗ trống trên đường")
	return [Vector3.ZERO, 0.0]


func _claim(spot: Vector3, radius: float) -> bool:
	for taken: Array in _road_items:
		if spot.distance_to(taken[0]) < radius + taken[1]:
			return false
	_road_items.append([spot, radius])
	return true


func _add_decor(city: Node3D) -> void:
	_decor_random.seed = 77
	for child in city.get_children():
		if child is Node3D and child.name.begins_with("Car"):
			_road_items.append([child.position, 2.6])
	_add_war_remains(city)
	for row in 5:
		for column in 5:
			var center := Vector3((column - 2) * PITCH, 0, (row - 2) * PITCH)
			_add_street_furniture(center, column < 4)
			_add_crosswalks(center)
			_add_greenery(center, LAYOUT[row][column])
	_add_billboards(city)


func _add_war_remains(city: Node3D) -> void:
	# Xe tăng đầu tiên chặn đường vào chốt quân sự.
	var gate := Vector3(-53.6, 0, 62)
	while not _claim(gate, 4.0):
		gate.z -= 1.0
	var tanks: Array[Array] = [[gate, 12.0], _free_road_spot(4.0), _free_road_spot(4.0)]
	for tank in tanks:
		_prop(city, "tank", tank[0], tank[1] + _decor_random.randf_range(-14, 14), "military")
		_scorch(tank[0], 3.4)
		for i in 2:
			_add_soldier(city, tank[0] + Vector3(i - 0.5, 0.05, -4.8 + i * 9.6).rotated(Vector3.UP, deg_to_rad(tank[1])))
	for i in 2:
		var spot := _free_road_spot(5.0)
		_prop(city, "bus", spot[0], spot[1] + _decor_random.randf_range(-10, 10), "street")
	for i in 12:
		_add_crater(_free_road_spot(2.6)[0], _decor_random.randf_range(1.5, 2.6))
	var checkpoint := Vector3.ZERO
	for row in 5:
		if LAYOUT[row].contains("X"):
			checkpoint = Vector3((LAYOUT[row].find("X") - 2) * PITCH, 0.05, (row - 2) * PITCH)
	for spot: Vector3 in [Vector3(-1, 0, -4), Vector3(1.5, 0, 6), Vector3(-7, 0, 6), Vector3(8, 0, -5)]:
		_add_soldier(city, checkpoint + spot)
	_add_smoke(city, tanks[1][0] + Vector3(0, 2.0, 0), 0.7)


func _add_soldier(city: Node3D, at: Vector3) -> void:
	var soldier := _instance("res://scenes/zombies/soldier_zombie.tscn")
	soldier.position = at + Vector3(0, 0.05 - at.y, 0)
	soldier.rotation.y = _decor_random.randf() * TAU
	_add(city, soldier, "SoldierZombie", city)


func _scorch(at: Vector3, radius: float) -> void:
	_at(at, _decor_random.randf() * 90.0)
	for i in 3:
		var size := radius * (1.5 - i * 0.35)
		_deco(Vector3(size, 0.012, size), Vector3(0, 0.03 + i * 0.014, 0), Color(0.15, 0.13, 0.12).darkened(0.15 * i), false, Vector3(0, i * 32.0, 0))


## Hố bom: lòng tối dần vào giữa, miệng hố là đất và nhựa đường bị hất lên. Chỉ để nhìn, đi qua được.
func _add_crater(at: Vector3, radius: float) -> void:
	_scorch(at, radius * 1.5)
	_at(at, _decor_random.randf() * 90.0)
	for i in 3:
		_deco(Vector3(radius, 0.012, radius) * Vector3(1.25 - i * 0.3, 1, 1.25 - i * 0.3), Vector3(0, 0.075 + i * 0.014, 0),
				Color(0.09, 0.075, 0.06).darkened(0.3 * i), false, Vector3(0, 45.0 * i, 0))
	var count := 14
	for i in count:
		var turn := i * 360.0 / count + _decor_random.randf_range(-6, 6)
		var out := Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(turn))
		var tint := ASPHALT if i % 3 else DUST.darkened(0.25)
		_deco(Vector3(radius * 0.55, 0.16, 0.75), out * radius + Vector3.UP * 0.12, tint.darkened(_decor_random.randf_range(0.0, 0.2)), false,
				Vector3(_decor_random.randf_range(18, 34), turn, _decor_random.randf_range(-8, 8)))
	for i in 9:
		var size := _decor_random.randf_range(0.12, 0.34)
		var out := Vector3.FORWARD.rotated(Vector3.UP, _decor_random.randf() * TAU) * radius * _decor_random.randf_range(1.3, 2.1)
		_deco(Vector3(size * 1.4, size, size), out + Vector3.UP * size * 0.4, ASPHALT.lightened(_decor_random.randf_range(0.0, 0.15)), false,
				Vector3(_decor_random.randf_range(-30, 30), _decor_random.randf() * 180.0, 0))


## Nửa sau của chiếc máy bay chở khách: chui vào được từ đầu gãy.
func _add_crash_site(city: Node3D, props: Kit, center: Vector3) -> void:
	var white := Color(0.8, 0.81, 0.8)
	var stripe := Color(0.2, 0.36, 0.55)
	var burnt := Color(0.2, 0.18, 0.17)
	props.box(Vector3(24, 0.02, 24), Vector3(0, 0.03, 0), DUST.darkened(0.1), false)
	# Vệt cày đất từ phía máy bay lao tới.
	for i in 7:
		props.box(Vector3(4.4 - i * 0.3, 0.014, 2.2), Vector3(sin(deg_to_rad(32.0)), 0, cos(deg_to_rad(32.0))) * (6.5 + i * 0.9) + Vector3.UP * 0.05,
				burnt.lightened(0.03 * i), false, Vector3(0, 32 + i * 7, 0))
	var turn := Basis(Vector3.UP, deg_to_rad(32.0))
	_wreck_floors.append(Transform3D(turn, center))
	var place := func(size: Vector3, at: Vector3, color: Color, solid: bool, angles := Vector3.ZERO) -> void:
		props.box(size, turn * at, color, solid, angles + Vector3(0, 32.0, 0))
	var radius := 1.95
	for segment in 6:
		var z := 4.6 - segment * 2.0
		for side in 8:
			# Vài mảng vỏ đã bay mất.
			if [segment, side] in [[0, 2], [0, 1], [1, 7], [3, 1], [0, 6]]:
				continue
			var angle := side * TAU / 8.0
			var color := burnt if segment == 0 else (stripe if side in [2, 6] else white.darkened(0.04 * (segment % 2)))
			place.call(Vector3(1.64, 0.1, 2.02), Vector3(sin(angle) * radius, 1.5 + cos(angle) * radius, z), color, true, Vector3(0, 0, -rad_to_deg(angle)))
			if side in [2, 6] and segment > 0:
				for window: float in [-0.5, 0.5]:
					place.call(Vector3(0.14, 0.42, 0.34), Vector3(sin(angle) * radius, 1.75, z + window), DARK, false)
	place.call(Vector3(3.0, 0.1, 12.0), Vector3(0, 0.1, -0.4), Color(0.35, 0.36, 0.38), true)
	# Ghế hai bên, lối đi giữa.
	for row in 3:
		for x: float in [-1.25, 1.25]:
			place.call(Vector3(0.95, 0.4, 0.5), Vector3(x, 0.35, 3.0 - row * 1.9), stripe.darkened(0.3), true)
			place.call(Vector3(0.95, 0.7, 0.12), Vector3(x, 0.85, 2.75 - row * 1.9), stripe.darkened(0.2), false, Vector3(-10, 0, 0))
	# Đuôi thuôn dần, cánh đuôi, một cánh gãy và động cơ văng ra.
	for i in 3:
		var size := 3.3 - i * 0.9
		place.call(Vector3(size, size, 1.5), Vector3(0, 1.7 + i * 0.35, -7.0 - i * 1.4), white.darkened(0.06 * i), true)
	place.call(Vector3(0.22, 3.8, 2.4), Vector3(0, 5.0, -8.4), stripe, false, Vector3(-24, 0, 0))
	place.call(Vector3(6.4, 0.18, 1.5), Vector3(0, 2.9, -9.2), white.darkened(0.1), false)
	place.call(Vector3(6.5, 0.3, 2.8), Vector3(-5.0, 0.95, -1.2), white.darkened(0.12), true, Vector3(0, -14, 10))
	place.call(Vector3(1.5, 0.34, 2.6), Vector3(-8.6, 0.4, -2.0), burnt, true, Vector3(0, -20, 16))
	for i in 2:
		place.call(Vector3(1.4, 1.4, 2.6), Vector3(5.6, 0.7, 1.5), METAL.darkened(0.1 + 0.15 * i), i == 0, Vector3(0, 40, 45 * i))
	place.call(Vector3(1.0, 1.0, 0.1), Vector3(6.5, 0.72, 2.55), DARK, false, Vector3(0, 40, 0))
	for i in 16:
		var out := Vector3.FORWARD.rotated(Vector3.UP, i * 1.9) * (5.0 + fmod(i * 2.7, 6.0))
		props.box(Vector3(0.3 + 0.12 * (i % 4), 0.08, 0.5), out + Vector3.UP * 0.08, white if i % 3 else burnt, false, Vector3(i * 7 % 25, i * 50, i * 11 % 20))
	_prop(city, "military_crate", center + turn * Vector3(-0.7, 0.15, -4.4), 32 + 90, "military")
	_prop(city, "medical_cabinet", center + turn * Vector3(1.0, 0.15, -5.6), 32, "medical")
	_prop(city, "box", center + turn * Vector3(3.6, 0, 7.4), 50, "food")
	_prop(city, "box", center + turn * Vector3(-4.6, 0, 5.6), 15, "warehouse")
	for spot: Vector3 in [Vector3(-3.5, 0, 2.5), Vector3(4.0, 0, -4.5)]:
		_add_soldier(city, center + turn * spot)
	_spawns.append_array([center + Vector3(8, 0.05, 6), center + Vector3(-8, 0.05, 8), center + Vector3(9, 0.05, -8)])
	_add_smoke(city, center + turn * Vector3(0, 3.6, 3.5), 1.0)


## Cột khói thưa, ít hạt để nhẹ máy.
func _add_smoke(city: Node3D, at: Vector3, scale: float) -> void:
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var texture := GradientTexture2D.new()
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.gradient = Gradient.new()
	texture.gradient.set_color(0, Color.WHITE)
	texture.gradient.set_color(1, Color(1, 1, 1, 0))
	material.albedo_texture = texture
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 2.4 * scale
	quad.material = material
	var fade := Gradient.new()
	fade.set_color(0, Color(0.12, 0.11, 0.1, 0.0))
	fade.add_point(0.15, Color(0.12, 0.11, 0.1, 0.55))
	fade.set_color(fade.get_point_count() - 1, Color(0.35, 0.32, 0.3, 0.0))
	var growth := Curve.new()
	growth.max_value = 3.0
	growth.add_point(Vector2(0, 0.5))
	growth.add_point(Vector2(1, 2.8))
	var smoke := CPUParticles3D.new()
	smoke.mesh = quad
	smoke.amount = 12
	smoke.lifetime = 7.0
	smoke.preprocess = 7.0
	smoke.direction = Vector3(0.25, 1, 0.1)
	smoke.spread = 8.0
	smoke.gravity = Vector3(0.12, 0.1, 0)
	smoke.initial_velocity_min = 1.3 * scale
	smoke.initial_velocity_max = 2.0 * scale
	smoke.scale_amount_curve = growth
	smoke.color_ramp = fade
	smoke.position = at
	_add(city, smoke, "Smoke", city)


## Cột điện có dây nối sang khu bên cạnh, đèn giao thông, trụ cứu hỏa, thùng rác, trạm xe buýt.
func _add_street_furniture(center: Vector3, has_next: bool) -> void:
	var edge := -12.7
	for x: float in [-8.5, 8.5]:
		_at(center + Vector3(x, 0, edge))
		_deco(Vector3(0.24, 8.2, 0.24), Vector3(0, 4.1, 0), WOOD.darkened(0.3), true)
		_deco(Vector3(0.12, 0.14, 2.0), Vector3(0, 7.7, 0), WOOD.darkened(0.4))
		_deco(Vector3(0.12, 0.12, 1.4), Vector3(0, 7.1, 0), WOOD.darkened(0.4))
		if x > 0.0:
			_deco(Vector3(0.45, 0.75, 0.45), Vector3(0, 6.3, 0.4), METAL.darkened(0.15))
		# Nhịp nối sang khu bên cạnh không thuộc ô nào: khu nào đứng đó cũng có cột ở đúng chỗ này.
		var is_link := x > 0.0
		if is_link and not has_next:
			continue
		# Dây võng: chia nhịp 17 m thành 6 đoạn theo đường parabol.
		for z: float in [-0.9, 0.0, 0.9]:
			for i in 6:
				var from := Vector3(i * 17.0 / 6.0, _sag(i / 6.0), z)
				var to := Vector3((i + 1) * 17.0 / 6.0, _sag((i + 1) / 6.0), z)
				var size := Vector3(from.distance_to(to) + 0.02, 0.03, 0.03)
				var angles := Vector3(0, 0, rad_to_deg(atan2(to.y - from.y, to.x - from.x)))
				if is_link:
					_frame.box(size, _anchor + (from + to) / 2.0, DARK, false, angles)
				else:
					_deco(size, (from + to) / 2.0, DARK, false, angles)
	_at(center + Vector3(12.7, 0, edge + 0.5))
	_deco(Vector3(0.16, 5.2, 0.16), Vector3(0, 2.6, 0), METAL.darkened(0.45), true)
	_deco(Vector3(3.4, 0.12, 0.12), Vector3(1.7, 5.1, 0), METAL.darkened(0.45))
	_deco(Vector3(0.34, 0.95, 0.3), Vector3(3.2, 4.65, 0), DARK)
	for i in 3:
		_deco(Vector3(0.2, 0.2, 0.05), Vector3(3.2, 4.95 - i * 0.3, 0.16), [Color(0.6, 0.12, 0.1), Color(0.6, 0.45, 0.1), Color(0.1, 0.4, 0.2)][i])
	_at(center + Vector3(-12.6, 0, _decor_random.randf_range(-4, 4)))
	_deco(Vector3(0.24, 0.6, 0.24), Vector3(0, 0.3, 0), Color(0.62, 0.14, 0.1), true)
	_deco(Vector3(0.42, 0.13, 0.13), Vector3(0, 0.42, 0), Color(0.62, 0.14, 0.1))
	_at(center + Vector3(12.6, 0, _decor_random.randf_range(-5, 5)))
	_deco(Vector3(0.5, 0.95, 0.5), Vector3(0, 0.475, 0), Color(0.2, 0.33, 0.24), true)
	_deco(Vector3(0.56, 0.08, 0.56), Vector3(0, 0.97, 0), DARK)
	for i in 5:
		var size := _decor_random.randf_range(0.12, 0.28)
		_deco(Vector3(size, size * 0.5, size * 1.3), Vector3(_decor_random.randf_range(-1, 1), size * 0.25 + 0.03, _decor_random.randf_range(-1, 1)),
				Color.from_hsv(_decor_random.randf(), 0.25, 0.6), false, Vector3(0, _decor_random.randf() * 180, 0))
	if _decor_random.randf() < 0.3:
		_at(center + Vector3(-13.6, 0, 8.0), 90.0)
		_deco(Vector3(3.4, 0.1, 1.4), Vector3(0, 2.4, 0), METAL.darkened(0.3))
		_deco(Vector3(3.2, 1.7, 0.06), Vector3(0, 1.35, 0.62), GLASS.lightened(0.15), true)
		for x: float in [-1.6, 1.6]:
			_deco(Vector3(0.08, 2.4, 0.08), Vector3(x, 1.2, 0.6), METAL.darkened(0.4), true)
		_deco(Vector3(2.4, 0.08, 0.4), Vector3(0, 0.48, 0.3), WOOD)


func _sag(t: float) -> float:
	return 7.78 - 0.9 * 4.0 * t * (1.0 - t)


## Vạch sang đường ở góc tây bắc mỗi khu; mòn nên thiếu vài vạch.
func _add_crosswalks(center: Vector3) -> void:
	_at(center)
	for i in 8:
		var offset := 13.6 + i * 0.95
		for is_along: bool in [true, false]:
			if _decor_random.randf() < 0.2:
				continue
			var size := Vector3(0.5, 0.012, 2.2) if is_along else Vector3(2.2, 0.012, 0.5)
			var spot := Vector3(offset, 0.014, -11.0) if is_along else Vector3(-11.0, 0.014, offset)
			_deco(size, spot, Color(0.72, 0.7, 0.64).darkened(_decor_random.randf_range(0.0, 0.25)))


## Cỏ mọc hoang, bụi cây và dây leo khắp khu phố, chừa mặt bằng nhà.
func _add_greenery(center: Vector3, kind: String) -> void:
	var cell := _cell(center)
	var grass: BoxMesher = _grass.get_or_add(cell, BoxMesher.new())
	var tufts: int = {"K": 420, "Z": 260, "F": 260, "R": 150, "X": 150}.get(kind, 170)
	for i in tufts:
		var spot := center + Vector3(_decor_random.randf_range(-13.4, 13.4), 0, _decor_random.randf_range(-13.4, 13.4))
		if _is_built_on(spot, 0.15):
			continue
		var tint := GRASS.lerp(Color(0.56, 0.5, 0.26), _decor_random.randf_range(0.0, 0.6))
		var height := _decor_random.randf_range(0.16, 0.5)
		for blade in 5:
			var out := Vector3.FORWARD.rotated(Vector3.UP, blade * 1.26 + i)
			var base := spot - center + out * 0.07 + Vector3.UP * 0.02
			grass.add_blade(base, out.cross(Vector3.UP) * 0.035, base + out * height * 0.45 + Vector3.UP * height, tint.lightened(0.05 * (blade % 3)))
	for i in 7:
		var spot := center + Vector3(_decor_random.randf_range(-12.5, 12.5), 0, _decor_random.randf_range(-12.5, 12.5))
		if _is_built_on(spot, 0.7):
			continue
		_at(spot)
		for part in 3:
			var size := _decor_random.randf_range(0.4, 0.85)
			_deco(Vector3(size, size * 0.75, size), Vector3(_decor_random.randf_range(-0.35, 0.35), size * 0.3, _decor_random.randf_range(-0.35, 0.35)),
					LEAF.darkened(_decor_random.randf_range(0.0, 0.25)), false, Vector3(_decor_random.randf_range(-14, 14), part * 35, 0))


func _is_built_on(spot: Vector3, margin: float) -> bool:
	for footprint in _footprints:
		if footprint.grow(margin).has_point(Vector2(spot.x, spot.z)):
			return true
	# Khoang máy bay cũng không mọc cỏ.
	for part in _wreck_floors:
		var local := part.affine_inverse() * spot
		if absf(local.x) < 2.6 and absf(local.z) < 9.0:
			return true
	return false


func _add_billboards(city: Node3D) -> void:
	var signs: Array[Array] = [
		[Vector3(-7, 0, 12.2), Color(0.62, 0.16, 0.12), "COLA SA MẠC\nmát tới giọt cuối"],
		[Vector3(-68 + 7, 0, 68 - 12.2), Color(0.18, 0.28, 0.2), "SƠ TÁN\nvề khu quân sự"],
		[Vector3(68 - 7, 0, 68 - 12.2), Color(0.16, 0.26, 0.42), "ĐÀI 97.5 FM\nvẫn đang phát sóng"],
		[Vector3(-68 - 6, 0, 34 - 12.2), Color(0.66, 0.5, 0.16), "BAY CÙNG SAO VIỆT\nan toàn tuyệt đối"],
	]
	for entry in signs:
		_at(entry[0])
		for x: float in [-2.0, 2.0]:
			_deco(Vector3(0.2, 4.4, 0.2), Vector3(x, 2.2, 0), METAL.darkened(0.4), true)
		_deco(Vector3(6.0, 2.6, 0.16), Vector3(0, 5.1, 0), entry[1])
		_deco(Vector3(6.2, 0.12, 0.24), Vector3(0, 6.45, 0), DARK)
		_deco(Vector3(6.2, 0.12, 0.24), Vector3(0, 3.75, 0), DARK)
		for turn: float in [0.0, PI]:
			var text := Label3D.new()
			text.text = entry[2]
			text.font_size = 72
			text.pixel_size = 0.007
			text.outline_size = 10
			text.modulate = Color(0.95, 0.92, 0.84)
			text.visibility_range_end = 70.0
			text.position = entry[0] + Vector3(0, 5.1, 0.1 if turn == 0.0 else -0.1)
			text.rotation.y = turn
			_add(city, text, "Billboard", city)


## Tháp đồng hồ giữa quảng trường, nhìn thấy từ xa để định hướng.
func _add_clock_tower(props: Kit) -> void:
	var stone := Color(0.72, 0.66, 0.54)
	props.box(Vector3(2.4, 1.6, 2.4), Vector3(0, 0.8, 0), stone.darkened(0.2))
	props.box(Vector3(1.8, 12.0, 1.8), Vector3(0, 7.0, 0), stone)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		props.box(Vector3(0.3, 12.0, 0.3), Vector3(corner.x * 0.88, 7.0, corner.y * 0.88), stone.lightened(0.12), false)
	props.box(Vector3(2.6, 2.6, 2.6), Vector3(0, 14.2, 0), stone.lightened(0.08), false)
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI / 2.0)
		var angles := Vector3(0, side * 90.0, 0)
		props.box(Vector3(1.9, 1.9, 0.06), turn * Vector3(0, 14.2, 1.32), Color(0.9, 0.88, 0.8), false, angles)
		props.box(Vector3(0.1, 0.75, 0.05), turn * Vector3(0.18, 14.45, 1.38), DARK, false, angles + Vector3(0, 0, -30))
		props.box(Vector3(0.1, 0.55, 0.05), turn * Vector3(-0.2, 14.1, 1.38), DARK, false, angles + Vector3(0, 0, 70))
		props.box(Vector3(0.9, 1.8, 0.05), turn * Vector3(0, 10.4, 0.91), DARK, false, angles)
	for i in 4:
		var size := 3.0 - i * 0.75
		props.box(Vector3(size, 0.6, size), Vector3(0, 15.8 + i * 0.6, 0), Color(0.36, 0.2, 0.16).lightened(0.04 * i), false)


## Tháp phát sóng sơn đỏ trắng cao 46 m.
func _add_radio_tower(props: Kit) -> void:
	var levels := 9
	for level in levels:
		var color := Color(0.68, 0.17, 0.13) if level % 2 == 0 else Color(0.82, 0.8, 0.76)
		var half := lerpf(1.7, 0.35, level / float(levels))
		var next := lerpf(1.7, 0.35, (level + 1) / float(levels))
		var y := level * 4.6
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var from := Vector3(corner.x * half, y, corner.y * half)
			var to := Vector3(corner.x * next, y + 4.6, corner.y * next)
			var middle := (from + to) / 2.0
			props.box(Vector3(0.2, 4.65, 0.2), middle, color, level == 0)
			props.far.append([Vector3(0.24, 4.65, 0.24), middle, color, Basis.IDENTITY])
		for side in 4:
			var turn := Basis(Vector3.UP, side * PI / 2.0)
			props.box(Vector3(half * 2.0, 0.1, 0.1), turn * Vector3(0, y + 0.3, half), color, false, Vector3(0, side * 90.0, 0))
			props.box(Vector3(Vector2(half * 2.0, 4.4).length(), 0.08, 0.08), turn * Vector3(0, y + 2.4, (half + next) / 2.0), color, false,
					Vector3(0, side * 90.0, rad_to_deg(atan2(4.4, half * 2.0)) * (1.0 if side % 2 else -1.0)))
	props.box(Vector3(0.12, 5.0, 0.12), Vector3(0, levels * 4.6 + 2.5, 0), METAL, false)
	props.box(Vector3(1.4, 1.4, 0.3), Vector3(0, 27, 1.0), Color(0.85, 0.85, 0.82), false)


## Mesh, va chạm và cỏ của phần trang trí, mỗi ô một bộ. Gọi khi các ô đã được chia.
func _attach_decor(chunk: Node3D, cell: Vector2i) -> void:
	var center := Vector3(cell.x, 0, cell.y) * PITCH
	if _decor.has(cell):
		var holder := Node3D.new()
		holder.position = center
		_add(chunk, holder, "Decor", chunk)
		var mesh := MeshInstance3D.new()
		mesh.mesh = _save_mesh(_decor[cell], "decor_%d_%d" % [cell.x, cell.y])
		_add(holder, mesh, "Mesh", chunk)
		var body := StaticBody3D.new()
		body.add_to_group("nav_source", true)
		_add(holder, body, "Body", chunk)
		_add_shapes(_decor[cell], body, chunk)
	if _grass.has(cell):
		var grass := MeshInstance3D.new()
		grass.mesh = _save_resource((_grass[cell] as BoxMesher).commit(load("res://assets/city/grass.tres")), "grass_%d_%d" % [cell.x, cell.y])
		grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		grass.visibility_range_end = 62.0
		grass.position = center
		_add(chunk, grass, "Grass", chunk)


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
	environment.ambient_light_color = Color(0.66, 0.7, 0.86)
	environment.ambient_light_energy = 0.55
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure = 1.12
	environment.tonemap_white = 5.0
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.06
	environment.adjustment_saturation = 1.08
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.78, 0.65, 0.55)
	environment.fog_density = 0.006
	environment.fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = environment
	_add(city, world, "Environment", city)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-32, -48, 0)
	sun.light_color = Color(1.0, 0.82, 0.6)
	sun.light_energy = 1.05
	sun.shadow_bias = 0.13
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
	for id: String in ["zombie", "runner", "crawler", "screamer", "brute", "soldier_zombie"]:
		types.append(load("res://scenes/zombies/%s.tscn" % id))
	spawner.set("types", types)
	spawner.set("weights", PackedFloat32Array([10.0, 3.8, 3.0, 1.2, 1.1, 2.0]))
	# Chừa khoảng trống quanh chỗ bắt đầu.
	var points := PackedVector3Array()
	for point in _spawns:
		var is_blocked := _road_items.any(func(item: Array) -> bool: return point.distance_to(item[0]) < item[1] + 0.6)
		if point.distance_to(_start.origin) > 16.0 and not is_blocked:
			points.append(point)
	_spawns = points
	spawner.set("points", points)
	spawner.set("max_alive", 50)
	spawner.set("respawn_seconds", 180.0)
	# Thu zombie trước khi ô dưới chân nó bị cất.
	spawner.set("despawn_distance", ChunkStreamer.LOAD_DISTANCE - 2.0)
	_add(city, spawner, "ZombieSpawner", city)


## Mỗi ô một navmesh riêng, mép ô khớp nhau nên máy chủ đường đi tự nối lại.
func _bake_navigation(chunks: Node3D) -> void:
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
	nav.border_size = nav.cell_size * 10.0
	var start := Time.get_ticks_msec()
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nav, source, chunks.get_parent())
	var polygons := 0
	var baking: Dictionary[Vector2i, Array] = {}
	for chunk in chunks.get_children():
		if not chunk.name.begins_with("Chunk"):
			continue
		var center: Vector3 = chunk.get_meta("center")
		var low := Vector2(center.x, center.z) - Vector2.ONE * PITCH / 2.0
		var high := low + Vector2.ONE * PITCH
		var cell := ChunkStreamer.cell_of(center)
		var mesh: NavigationMesh = nav.duplicate()
		var border := nav.border_size
		mesh.filter_baking_aabb = AABB(Vector3(low.x - border, -0.5, low.y - border),
				Vector3(high.x - low.x + border * 2, 3 * STOREY + 3.0, high.y - low.y + border * 2))
		NavigationServer3D.bake_from_source_geometry_data_async(mesh, source)
		baking[cell] = [chunk, mesh]
	# Nướng ở nhiều luồng cùng lúc, chờ xong hết rồi mới lưu.
	for cell in baking:
		var chunk: Node3D = baking[cell][0]
		var mesh: NavigationMesh = baking[cell][1]
		while NavigationServer3D.is_baking_navigation_mesh(mesh):
			await process_frame
			OS.delay_msec(2)
		polygons += mesh.get_polygon_count()
		var region := NavigationRegion3D.new()
		region.navigation_mesh = _save_resource(mesh, "nav_%d_%d" % [cell.x, cell.y])
		_add(chunk, region, "Navigation", chunk)
	print("Navmesh: %d đa giác, %d ms (xong lúc %d ms)" % [polygons, Time.get_ticks_msec() - start, Time.get_ticks_msec()])
