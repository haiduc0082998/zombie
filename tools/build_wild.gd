extends RefCounted
## Dựng rừng thông (phía bắc) và nông trại (phía đông) quanh thành phố. Do tools/build_city.gd gọi, không chạy riêng.
## Mỗi ô 34 m theo một chữ cái trong bố cục; hàng đầu là phía bắc, cột đầu là phía tây.

const Builder := preload("res://tools/build_city.gd")
const Kit := preload("res://tools/kit.gd")
const PITCH := Builder.PITCH
## D rừng rậm, T chòi canh, H nhà thợ săn, L hồ, C trại cắm, S xưởng cưa, Q bãi đá.
const FOREST: Array[String] = ["DCDDQ", "DDLHD", "SDDDD", "DDDTD", "DQDDD"]
## F nhà nông dân, B kho thóc, W lúa mì, C ngô, V vườn rau, P đồng cỏ rào, G nhà kính, M cối gió, O vườn cây, T bãi máy.
const FARM: Array[String] = ["OOWWG", "PMCCW", "VFBCW", "WPTFP", "CWWOO"]
const FOREST_FLOOR := Color(0.27, 0.27, 0.15)
const FARM_FLOOR := Color(0.43, 0.42, 0.22)
const DIRT := Color(0.41, 0.31, 0.2)
const PINE := Color(0.13, 0.25, 0.14)
const BARK := Color(0.28, 0.2, 0.14)
const WHEAT := Color(0.74, 0.6, 0.27)
const CORN := Color(0.3, 0.44, 0.16)
const HAY := Color(0.72, 0.58, 0.3)
const WATER := Color(0.17, 0.3, 0.33)
const STONE := Color(0.42, 0.42, 0.4)
const BARN_RED := Color(0.5, 0.17, 0.13)
## Góc mỗi ô luôn để trống, test dùng để kiểm tra đường đi.
const CLEAR_CORNER := Vector2(14.8, 13.5)
## Bán kính không mọc cây của từng loại ô.
const CLEARINGS: Dictionary[String, float] = {"T": 8.5, "H": 9.0, "L": 13.0, "C": 8.0, "S": 11.5, "Q": 7.0}

## Script đang chạy tools/build_city.gd; bản chạy bằng --script không cùng kiểu với bản preload.
var _builder: SceneTree
var _city: Node3D
var _random := RandomNumberGenerator.new()
## Đường mòn trong rừng, mỗi đường là các điểm (x, z).
var _trails: Array[PackedVector2Array] = [
	[Vector2(17, -84), Vector2(15, -108), Vector2(19, -128), Vector2(16, -150), Vector2(18, -172), Vector2(21, -190), Vector2(31, -197)],
	[Vector2(16, -150), Vector2(-6, -154), Vector2(-30, -164), Vector2(-56, -167)],
	[Vector2(-30, -164), Vector2(-38, -188), Vector2(-34, -230)],
	[Vector2(19, -128), Vector2(28, -131)],
	[Vector2(21, -190), Vector2(11, -199)],
]
## Đường đất nông trại: [điểm đầu, điểm cuối, bề rộng].
var _lanes: Array[Array] = [
	[Vector2(119, -82), Vector2(119, 82), 3.0], [Vector2(187, -82), Vector2(187, 82), 3.0],
	[Vector2(90, -51), Vector2(252, -51), 2.4], [Vector2(90, -17), Vector2(252, -17), 2.4], [Vector2(90, 51), Vector2(252, 51), 2.4],
	[Vector2(84, 17), Vector2(252, 17), 4.6],
]
var _trees := PackedVector2Array()
var _patches := 0


func _init(builder: SceneTree) -> void:
	_builder = builder
	_random.seed = 510


## Nhà và đồ lục được dùng riêng cho hai vùng này.
func build_assets() -> void:
	_build_tractor()
	_build_cabin()
	_build_farmhouse()
	_build_barn()


func build(city: Node3D, ground_node: Node3D, ground: Kit) -> void:
	_city = city
	var half := Builder.CLIFF
	# Khối đá bịt góc giữa rừng và nông trại.
	ground.shapes.append([Vector3(10, 14, 10), Vector3(half - 3.0, 7, -half + 3.0), Basis()])

	var forest := Kit.new()
	var north := -half - PITCH * 5
	var edge := -PITCH * 2.5 - 2.0
	forest.box(Vector3(half * 2 + 30, 0.4, edge - north + 15), Vector3(0, -0.19, (edge + north - 15) / 2.0), FOREST_FLOOR, false)
	_add_patches(forest, Rect2(-half, north, half * 2, edge - north - 3.0), 150, [DIRT.darkened(0.3), Color(0.2, 0.25, 0.12), Color(0.33, 0.28, 0.15)])
	for trail in _trails:
		_draw_path(forest, trail, 2.6, DIRT)
	_add_cliff_row(forest, ground, Vector2(-half, north), Vector2(half, north))
	_add_cliff_row(forest, ground, Vector2(-half, north), Vector2(-half, -half))
	_add_cliff_row(forest, ground, Vector2(half, north), Vector2(half, -half))
	_save_ground(ground_node, forest, "Forest")
	_each_cell(Builder.FOREST_CELLS, FOREST, _build_forest_cell)

	var farm := Kit.new()
	var east := half + PITCH * 5
	farm.box(Vector3(east + edge + 15, 0.4, half * 2 + 30), Vector3((east + 15 - edge) / 2.0, -0.2, 0), FARM_FLOOR, false)
	_add_patches(farm, Rect2(-edge + 3.0, -half, east + edge - 3.0, half * 2), 110, [DIRT, Color(0.36, 0.4, 0.18), Color(0.5, 0.46, 0.26)])
	for lane in _lanes:
		_draw_path(farm, [lane[0], lane[1]], lane[2], DIRT.lightened(0.02 * lane[2]))
	_add_cliff_row(farm, ground, Vector2(half, -half), Vector2(east, -half))
	_add_cliff_row(farm, ground, Vector2(half, half), Vector2(east, half))
	_add_cliff_row(farm, ground, Vector2(east, -half), Vector2(east, half))
	_save_ground(ground_node, farm, "Farm")
	_each_cell(Builder.FARM_CELLS, FARM, _build_farm_cell)

	_add_road_sign(Vector3(20.6, 0, -89.5), 0.0, "RỪNG THÔNG\ncoi chừng lạc")
	_add_road_sign(Vector3(90.0, 0, 21.4), -90.0, "NÔNG TRẠI\nđường cụt")


func _each_cell(area: Rect2i, layout: Array[String], build_cell: Callable) -> void:
	for row in area.size.y:
		for column in area.size.x:
			var cell := area.position + Vector2i(column, row)
			var props := Kit.new()
			var center := Vector3(cell.x, 0, cell.y) * PITCH
			build_cell.call(layout[row][column], cell, center, props)
			_builder._add_props(_city, props, center)


# --- Mặt đất và vách đá ---

func _save_ground(ground_node: Node3D, kit: Kit, id: String) -> void:
	var mesh := MeshInstance3D.new()
	mesh.mesh = _builder._save_mesh(kit, "ground_" + id.to_lower())
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_builder._add(ground_node, mesh, id, _city)


## Mảng màu loang trên đất, mỗi mảng một độ cao để không chớp hình.
func _add_patches(kit: Kit, area: Rect2, count: int, colors: Array[Color]) -> void:
	for i in count:
		var spot := area.position + Vector2(_random.randf(), _random.randf()) * area.size
		kit.frustum(_random.randf_range(2.5, 7.0), 2.0, 0.004, Vector3(spot.x, 0.012 + i * 0.0001, spot.y),
				colors[i % colors.size()].lerp(FOREST_FLOOR, _random.randf_range(0.2, 0.7)), false, 8, Vector3(0, _random.randf() * 90.0, 0))


func _draw_path(kit: Kit, points: PackedVector2Array, width: float, color: Color) -> void:
	for i in points.size() - 1:
		var from := points[i]
		var to := points[i + 1]
		var middle := (from + to) / 2.0
		_patches += 1
		kit.box(Vector3(width, 0.008, from.distance_to(to) + width * 0.4), Vector3(middle.x, 0.03 + _patches * 0.0008, middle.y), color, false,
				Vector3(0, rad_to_deg(atan2(to.x - from.x, to.y - from.y)), 0))


## Vách đá từ a tới b, dọc theo một trục, mặt chắn nằm đúng trên đường nối.
func _add_cliff_row(kit: Kit, ground: Kit, a: Vector2, b: Vector2) -> void:
	var middle := (a + b) / 2.0
	var length := a.distance_to(b)
	var is_along_x := absf(b.x - a.x) > absf(b.y - a.y)
	ground.shapes.append([Vector3(length + 8, 12, 2) if is_along_x else Vector3(2, 12, length + 8), Vector3(middle.x, 6, middle.y), Basis()])
	# Đẩy đá ra phía ngoài vùng đi lại.
	var center := Vector2(0, -PITCH * 5) if kit.vertices[0].z < -PITCH * 3 else Vector2(PITCH * 5, 0)
	var out := (middle - center) * (Vector2(0, 1) if is_along_x else Vector2(1, 0))
	out = out.normalized() * 4.0
	var count := roundi(length / 7.0)
	for i in count:
		var spot := a.lerp(b, (i + 0.5) / count) + out
		var height := _random.randf_range(6.0, 16.0)
		kit.box(Vector3(_random.randf_range(8, 11), height, _random.randf_range(5, 9)), Vector3(spot.x, height / 2.0 - 0.8, spot.y),
				Builder.ROCK.darkened(_random.randf_range(0.0, 0.15)), false,
				Vector3(_random.randf_range(-7, 7), (0.0 if is_along_x else 90.0) + _random.randf_range(-18, 18), _random.randf_range(-7, 7)))


func _add_road_sign(at: Vector3, yaw: float, words: String) -> void:
	_builder._at(at, yaw)
	for x: float in [-1.0, 1.0]:
		_builder._deco(Vector3(0.12, 2.6, 0.12), Vector3(x, 1.3, 0), Builder.WOOD.darkened(0.3), true)
	_builder._deco(Vector3(2.6, 1.0, 0.1), Vector3(0, 2.2, 0), Builder.WOOD)
	var text := Label3D.new()
	text.text = words
	text.font_size = 64
	text.pixel_size = 0.005
	text.outline_size = 8
	text.modulate = Color(0.95, 0.92, 0.82)
	text.visibility_range_end = 50.0
	text.rotation_degrees.y = yaw
	text.position = at + Vector3(0, 2.2, 0) + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, 0, 0.07)
	_builder._add(_city, text, "RoadSign", _city)


# --- Rừng ---

func _build_forest_cell(kind: String, cell: Vector2i, center: Vector3, props: Kit) -> void:
	match kind:
		"T":
			_add_watchtower(center, props)
		"H":
			_builder._place(_city, "cabin", center, 180.0, false)
			_place_prop("wood_pile", center + Vector3(6.2, 0, -1), 90, "lumber")
			_add_stump(props, Vector3(-5.6, 0, 3.4), 0.45)
		"L":
			_add_lake(cell, center, props)
		"C":
			_add_campsite(center, props)
		"S":
			_add_sawmill(center, props)
		"Q":
			_add_boulders(center, props)
	_plant_forest(kind, cell, center, props)
	for i in 2 if kind == "D" else 3:
		_add_spawn(center, 12.0)


func _plant_forest(kind: String, cell: Vector2i, center: Vector3, props: Kit) -> void:
	var clearing: float = CLEARINGS.get(kind, 0.0)
	var low := Vector2(-16.4, -16.4)
	var high := Vector2(16.4, 16.4)
	# Ô rìa trồng lấn ra tới chân vách đá.
	for axis in 2:
		var step := Vector2i.ZERO
		step[axis] = 1
		if not _builder._cells.has(cell - step):
			low[axis] -= 6.0
		if not _builder._cells.has(cell + step):
			high[axis] += 6.0
	for attempt in 95:
		var spot := Vector2(_random.randf_range(low.x, high.x), _random.randf_range(low.y, high.y))
		if not _is_free(spot, center, clearing, 2.5):
			continue
		var point := Vector2(center.x, center.z) + spot
		_trees.append(point)
		var at := Vector3(spot.x, 0, spot.y)
		var roll := _random.randf()
		if roll < 0.78:
			_add_pine(props, at)
		elif roll < 0.88:
			_builder._tree(props, at)
		elif roll < 0.94:
			_add_dead_tree(props, at)
		else:
			_add_stump(props, at, _random.randf_range(0.25, 0.45))
	for i in 4:
		var spot := Vector2(_random.randf_range(-14, 14), _random.randf_range(-14, 14))
		if not _is_free(spot, center, clearing, 2.2):
			continue
		_trees.append(Vector2(center.x, center.z) + spot)
		if i == 0:
			props.frustum(0.32, 0.24, 4.5, Vector3(spot.x, 0.28, spot.y), BARK, true, 7, Vector3(90, _random.randf() * 360.0, 0))
		else:
			_add_boulder(props, Vector3(spot.x, 0, spot.y), _random.randf_range(0.5, 1.1))
	_add_undergrowth(cell, center, clearing, 330, Color(0.2, 0.31, 0.12), 9)


## Bụi cây, dương xỉ và cỏ của một ô.
func _add_undergrowth(cell: Vector2i, center: Vector3, clearing: float, tufts: int, tint: Color, bushes: int) -> void:
	for i in tufts:
		var spot := Vector2(_random.randf_range(-16.8, 16.8), _random.randf_range(-16.8, 16.8))
		if spot.length() < clearing * 0.8 or _trail_distance(Vector2(center.x, center.z) + spot) < 1.4:
			continue
		_add_tuft(cell, spot, _random.randf_range(0.2, 0.6), tint.lerp(Color(0.5, 0.45, 0.2), _random.randf_range(0.0, 0.5)))
	var planted := 0
	for attempt in 120:
		if planted == bushes:
			break
		var spot := Vector2(_random.randf_range(-15, 15), _random.randf_range(-15, 15))
		if spot.length() < clearing or _trail_distance(Vector2(center.x, center.z) + spot) < 2.0:
			continue
		planted += 1
		_builder._at(center + Vector3(spot.x, 0, spot.y), _random.randf() * 360.0)
		for part in 2:
			var size := _random.randf_range(0.5, 1.0)
			_builder._deco(Vector3(size, size * 0.7, size), Vector3(part * 0.45, size * 0.28, part * 0.2), tint.darkened(_random.randf_range(0.0, 0.3)), false,
					Vector3(_random.randf_range(-14, 14), part * 40, 0))


func _add_tuft(cell: Vector2i, spot: Vector2, height: float, tint: Color, blades := 5, width := 0.035) -> void:
	var grass: BoxMesher = _builder._grass.get_or_add(cell, BoxMesher.new())
	var turn := _random.randf() * TAU
	for blade in blades:
		var out := Vector3.FORWARD.rotated(Vector3.UP, turn + blade * TAU / blades)
		var base := Vector3(spot.x, 0.04, spot.y) + out * 0.07
		grass.add_blade(base, out.cross(Vector3.UP) * width, base + out * height * 0.4 + Vector3.UP * height, tint.lightened(0.05 * (blade % 3)))


func _is_free(spot: Vector2, center: Vector3, clearing: float, spacing: float) -> bool:
	if spot.length() < clearing or spot.distance_to(CLEAR_CORNER) < 2.2:
		return false
	var point := Vector2(center.x, center.z) + spot
	if _trail_distance(point) < 2.4:
		return false
	for tree in _trees:
		if absf(tree.x - point.x) < spacing and tree.distance_to(point) < spacing:
			return false
	return true


func _trail_distance(point: Vector2) -> float:
	var best := INF
	for trail in _trails:
		for i in trail.size() - 1:
			best = minf(best, point.distance_to(Geometry2D.get_closest_point_to_segment(point, trail[i], trail[i + 1])))
	for lane in _lanes:
		best = minf(best, point.distance_to(Geometry2D.get_closest_point_to_segment(point, lane[0], lane[1])) - (lane[2] - 2.6) / 2.0)
	return best


func _add_pine(kit: Kit, at: Vector3) -> void:
	var height := _random.randf_range(7.0, 13.5)
	var yaw := _random.randf() * 90.0
	var tint := PINE.lightened(_random.randf_range(0.0, 0.09))
	kit.frustum(0.24, 0.14, height * 0.5, at, BARK, false, 6)
	kit.add_far_frustum(0.24, 0.14, height * 0.3, at, BARK, 4)
	kit.shapes.append([Vector3(0.42, 4.0, 0.42), at + Vector3(0, 2.0, 0), Basis()])
	for i in 3:
		var radius := height * (0.215 - 0.05 * i)
		var base := at + Vector3(0, height * (0.24 + 0.22 * i), 0)
		var color := tint.lightened(0.035 * i)
		kit.add_frustum(radius, 0.0, height * 0.36, base, color, 7, Basis.from_euler(Vector3(0, deg_to_rad(yaw + i * 25.0), 0)))
		kit.add_far_frustum(radius, 0.0, height * 0.36, base, color)


func _add_dead_tree(kit: Kit, at: Vector3) -> void:
	var height := _random.randf_range(4.0, 7.0)
	var color := Color(0.36, 0.32, 0.28)
	kit.frustum(0.22, 0.05, height, at, color, false, 6, Vector3(_random.randf_range(-5, 5), 0, _random.randf_range(-5, 5)))
	kit.shapes.append([Vector3(0.4, 4.0, 0.4), at + Vector3(0, 2.0, 0), Basis()])
	for i in 4:
		kit.frustum(0.07, 0.01, _random.randf_range(0.9, 1.7), at + Vector3(0, height * (0.4 + 0.13 * i), 0), color, false, 4,
				Vector3(_random.randf_range(45, 70), i * 100.0, 0))


func _add_stump(kit: Kit, at: Vector3, radius: float) -> void:
	kit.frustum(radius * 1.25, radius, 0.45, at, BARK, true, 8)
	kit.frustum(radius * 0.9, radius * 0.9, 0.02, at + Vector3(0, 0.45, 0), Builder.WOOD.lightened(0.25), false, 8)


func _add_boulder(kit: Kit, at: Vector3, radius: float) -> void:
	var tint := STONE.darkened(_random.randf_range(0.0, 0.2))
	kit.frustum(radius, radius * 0.55, radius * 1.25, at + Vector3(0, -0.15, 0), tint, true, 6,
			Vector3(_random.randf_range(-9, 9), _random.randf() * 90.0, _random.randf_range(-9, 9)))


func _add_boulders(center: Vector3, props: Kit) -> void:
	for i in 9:
		var out := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 9.0 + _random.randf_range(-0.15, 0.15))
		# Chừa một lối vào giữa vòng đá.
		if i == 4:
			continue
		_add_boulder(props, out * _random.randf_range(4.6, 5.6), _random.randf_range(1.2, 2.4))
	_place_prop("military_crate", center + Vector3(0.4, 0, -0.6), 25, "hunter")
	_place_prop("box", center + Vector3(-1.6, 0, 0.8), -15, "food")


## Chòi canh cao 6,4 m, hai vế thang; trên đỉnh là chỗ có súng tốt.
func _add_watchtower(center: Vector3, props: Kit) -> void:
	var top := 6.4
	var wood := Builder.WOOD.darkened(0.1)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		props.box(Vector3(0.28, top + 2.6, 0.28), Vector3(corner.x * 2.3, (top + 2.6) / 2.0, corner.y * 2.3), wood.darkened(0.2))
		props.add_far_frustum(0.2, 0.2, top, Vector3(corner.x * 2.3, 0, corner.y * 2.3), wood.darkened(0.2), 4)
	for side in 4:
		for tilt: float in [-48.0, 48.0]:
			props.box(Vector3(0.12, 6.2, 0.08), Basis(Vector3.UP, side * PI / 2.0) * Vector3(0, 3.2, 2.3), wood, false, Vector3(0, side * 90.0, tilt))
	props.box(Vector3(5.0, 0.15, 5.0), Vector3(0, top - 0.075, 0), wood.lightened(0.08))
	# Lan can, chừa lối vào từ chiếu nghỉ ở mặt trước bên phải.
	props.box(Vector3(5.0, 1.0, 0.08), Vector3(0, top + 0.5, -2.46), wood)
	props.box(Vector3(0.08, 1.0, 5.0), Vector3(-2.46, top + 0.5, 0), wood)
	props.box(Vector3(0.08, 1.0, 4.9), Vector3(2.46, top + 0.5, -0.05), wood)
	props.box(Vector3(3.3, 1.0, 0.08), Vector3(-0.85, top + 0.5, 2.46), wood)
	_add_flight(props, 4.95, 0.0, 3.2, 2.3, -2.3)
	props.box(Vector3(3.2, 0.15, 1.6), Vector3(4.12, 3.125, -3.1), wood)
	props.box(Vector3(3.2, 1.0, 0.08), Vector3(4.12, 3.7, -3.86), wood)
	props.box(Vector3(0.08, 1.0, 1.6), Vector3(5.68, 3.7, -3.1), wood)
	props.box(Vector3(0.08, 1.0, 1.6), Vector3(2.56, 3.7, -3.1), wood)
	_add_flight(props, 3.3, 3.2, top, -2.3, 2.3)
	props.box(Vector3(3.2, 0.15, 1.5), Vector3(2.5, top - 0.075, 3.05), wood)
	props.box(Vector3(3.2, 1.0, 0.08), Vector3(2.5, top + 0.5, 3.76), wood)
	for post: Vector3 in [Vector3(5.6, 0, -3.8), Vector3(2.6, 0, -3.8)]:
		props.box(Vector3(0.18, 3.1, 0.18), post + Vector3(0, 1.55, 0), wood.darkened(0.2))
	props.box(Vector3(0.18, top, 0.18), Vector3(4.0, top / 2.0, 3.7), wood.darkened(0.2))
	props.box(Vector3(5.8, 0.14, 3.3), Vector3(0, top + 3.0, -1.45), wood.darkened(0.3), false, Vector3(-18, 0, 0))
	props.box(Vector3(5.8, 0.14, 3.3), Vector3(0, top + 3.0, 1.45), wood.darkened(0.3), false, Vector3(18, 0, 0))
	_place_prop("gun_rack", center + Vector3(-1.2, top, -2.0), 0, "hunter")
	_place_prop("military_crate", center + Vector3(-1.9, top, 1.2), 90, "hunter")
	_place_prop("box", center + Vector3(-4.0, 0, 1.5), 20, "farm")


## Một vế thang gỗ dọc trục Z từ z0 (cao y0) tới z1 (cao y1). Va chạm là mặt dốc trơn.
func _add_flight(kit: Kit, x: float, y0: float, y1: float, z0: float, z1: float) -> void:
	var run := absf(z1 - z0)
	var rise := y1 - y0
	var basis := Basis.from_euler(Vector3(atan2(rise, run) * signf(z0 - z1), 0, 0))
	var middle := Vector3(x, (y0 + y1) / 2.0, (z0 + z1) / 2.0) + basis * Vector3(0, -0.075, 0)
	kit.shapes.append([Vector3(1.5, 0.15, Vector2(run, rise).length()), middle, basis])
	for step in 14:
		var along := (step + 0.5) / 14.0
		kit.box(Vector3(1.5, 0.08, run / 14.0 + 0.04), Vector3(x, lerpf(y0, y1, along) - 0.02, lerpf(z0, z1, along)), Builder.WOOD.lightened(0.05 * (step % 2)), false)


func _add_lake(cell: Vector2i, center: Vector3, props: Kit) -> void:
	props.frustum(12.4, 12.2, 0.02, Vector3(0, 0.045, 0), Color(0.42, 0.36, 0.24), false, 18)
	props.frustum(10.8, 10.7, 0.02, Vector3(0, 0.06, 0), WATER, false, 18)
	props.frustum(6.5, 6.4, 0.015, Vector3(1.0, 0.075, -1.0), WATER.darkened(0.25), false, 14)
	# Cầu gỗ thấp để bước lên được từ bờ.
	props.box(Vector3(9.0, 0.08, 1.7), Vector3(7.6, 0.16, 1.5), Builder.WOOD)
	for i in 5:
		for z: float in [-0.8, 0.8]:
			props.box(Vector3(0.14, 0.7, 0.14), Vector3(3.6 + i * 2.0, 0.35, 1.5 + z), BARK, false)
	# Thuyền úp bên bờ.
	props.box(Vector3(1.3, 0.45, 3.2), Vector3(11.6, 0.25, -4.2), Color(0.25, 0.36, 0.4), true, Vector3(0, 28, 0))
	props.box(Vector3(0.7, 0.2, 2.6), Vector3(11.6, 0.55, -4.2), Color(0.2, 0.3, 0.34), false, Vector3(0, 28, 0))
	for i in 110:
		var out := Vector2.from_angle(_random.randf() * TAU) * _random.randf_range(9.6, 12.2)
		if out.x > 8.0 and absf(out.y - 1.5) < 2.0:
			continue
		_add_tuft(cell, out, _random.randf_range(0.8, 1.6), Color(0.32, 0.4, 0.18), 4)
	_place_prop("box", center + Vector3(12.9, 0, 4.0), 15, "hunter")


func _add_campsite(center: Vector3, props: Kit) -> void:
	var canvas: Array[Color] = [Color(0.62, 0.35, 0.16), Color(0.24, 0.36, 0.42), Color(0.42, 0.42, 0.22)]
	for i in 3:
		var turn := i * 95.0 + 130.0
		var spot := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(turn)) * 5.4
		var basis := Basis(Vector3.UP, deg_to_rad(turn))
		for side: float in [-1.0, 1.0]:
			props.box(Vector3(1.9, 0.06, 2.6), spot + basis * Vector3(side * 0.62, 0.72, 0), canvas[i].darkened(0.08 * (side + 1.0)), true, Vector3(0, turn, -side * 50.0))
		props.box(Vector3(1.6, 0.05, 2.2), spot + Vector3(0, 0.06, 0), canvas[i].darkened(0.4), false, Vector3(0, turn, 0))
	for i in 5:
		props.box(Vector3(0.14, 0.14, 0.9), Vector3(0, 0.12, 0), BARK.darkened(0.3), false, Vector3(0, i * 36, 0))
	for i in 8:
		var out := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 8.0) * 0.75
		props.frustum(0.17, 0.1, 0.2, out, STONE, false, 5)
	for x: float in [-2.0, 2.0]:
		props.frustum(0.22, 0.22, 1.8, Vector3(x, 0.2, -0.9), BARK, true, 7, Vector3(90, 0, 0))
	_place_prop("box", center + Vector3(1.6, 0, 3.2), 30, "food")
	_place_prop("box", center + Vector3(-3.4, 0, 2.4), -10, "hunter")
	_place_prop("medical_cabinet", center + Vector3(4.6, 0, 1.6), -70, "medical")


func _add_sawmill(center: Vector3, props: Kit) -> void:
	props.box(Vector3(20, 0.012, 18), Vector3(0, 0.05, 0), DIRT.lightened(0.12), false)
	for x: float in [-5.0, 0.0, 5.0]:
		for z: float in [-3.4, 3.4]:
			props.box(Vector3(0.25, 3.6, 0.25), Vector3(x, 1.8, z - 2.0), Builder.WOOD.darkened(0.2))
	for side: float in [-1.0, 1.0]:
		props.box(Vector3(11.4, 0.12, 4.3), Vector3(0, 4.05, -2.0 + side * 2.0), Color(0.4, 0.27, 0.22), true, Vector3(side * 13.0, 0, 0))
	_add_footprint(center + Vector3(0, 0, -2), Vector2(11, 8))
	# Bàn cưa và khúc gỗ đang xẻ dở.
	props.box(Vector3(5.0, 0.85, 1.0), Vector3(0, 0.425, -2.0), Builder.METAL.darkened(0.3))
	props.frustum(0.32, 0.3, 3.4, Vector3(-2.3, 1.15, -2.0), Builder.WOOD, false, 8, Vector3(0, 0, -90))
	props.frustum(0.6, 0.6, 0.04, Vector3(1.4, 1.1, -1.98), Builder.METAL.lightened(0.2), false, 12, Vector3(90, 0, 0))
	# Ba đống thân cây tròn.
	for pile in 2:
		for row in 3:
			for i in 4 - row:
				props.frustum(0.36, 0.33, 6.0, Vector3(-8.2 + pile * 11.5 + (i + row * 0.5) * 0.72, 0.34 + row * 0.6, 4.4), BARK.lightened(0.04 * i), false, 7, Vector3(90, 0, 0))
		props.shapes.append([Vector3(2.9, 1.7, 6.0), Vector3(-7.1 + pile * 11.5, 0.85, 7.4), Basis()])
	_place_prop("wood_pile", center + Vector3(-3.6, 0, -5.4), 0, "lumber")
	_place_prop("wood_pile", center + Vector3(-0.8, 0, -5.4), 0, "lumber")
	_place_prop("wood_pile", center + Vector3(-7.4, 0, -2.6), 90, "lumber")
	_place_prop("workbench", center + Vector3(3.0, 0, -5.3), 0, "garage")
	_place_prop("box", center + Vector3(6.8, 0, -1.0), 12, "farm")


# --- Nông trại ---

func _build_farm_cell(kind: String, cell: Vector2i, center: Vector3, props: Kit) -> void:
	# Nhà quay mặt ra con đường chính ở z = 17.
	var facing := 0.0 if center.z < 17.0 else 180.0
	var front := 1.0 if facing == 0.0 else -1.0
	match kind:
		"F":
			_builder._place(_city, "farmhouse", center + Vector3(0, 0, -2.0 * front), facing, false)
			_builder._tree(props, Vector3(-10, 0, 7.0 * front))
			_builder._tree(props, Vector3(10.5, 0, -8.0 * front))
			_add_well(props, Vector3(9.0, 0, 7.0 * front))
			_place_prop("wood_pile", center + Vector3(-8.4, 0, -4.0 * front), 90, "lumber")
			_place_prop("car_1", center + Vector3(-5.5, 0, 9.0 * front), 80, "street")
		"B":
			_builder._place(_city, "barn", center + Vector3(-2.5, 0, -2.0), facing, false)
			props.frustum(2.2, 2.2, 9.5, Vector3(9.0, 0, -5.0), Builder.METAL.lightened(0.18), true, 12)
			props.frustum(2.35, 0.2, 1.5, Vector3(9.0, 9.5, -5.0), Builder.METAL, false, 12)
			for i in 4:
				props.frustum(2.24, 2.24, 0.12, Vector3(9.0, 1.8 + i * 2.1, -5.0), Builder.METAL.darkened(0.1), false, 12)
			_add_round_bale(props, Vector3(9.4, 0, 3.0), 20.0)
			_add_round_bale(props, Vector3(8.6, 0, 6.0), 75.0)
			_place_prop("tractor", center + Vector3(4.0, 0, 9.4), 70, "garage")
		"W":
			_add_field(props, Color(0.5, 0.4, 0.2))
			_plant_rows(cell, 0.72, 0.62, func(spot: Vector2) -> void:
				_add_tuft(cell, spot, _random.randf_range(0.7, 0.95), WHEAT.darkened(_random.randf_range(0.0, 0.2)), 2, 0.07))
			_add_scarecrow(props, Vector3(_random.randf_range(-4, 4), 0, _random.randf_range(-4, 4)))
		"C":
			_add_field(props, Color(0.32, 0.24, 0.15))
			_plant_rows(cell, 1.3, 0.75, _add_corn.bind(cell))
		"V":
			_add_vegetables(center, props)
		"P":
			_add_pasture(center, props)
		"G":
			_add_greenhouse(center, props)
		"M":
			_add_windmill(center, props)
		"O":
			_add_orchard(center, props)
		"T":
			_add_machine_yard(center, props)
	_add_undergrowth(cell, center, 14.2, 260, Color(0.36, 0.43, 0.18), 5)
	for i in 2 if kind in ["W", "C", "O", "P"] else 4:
		_add_spawn(center, 11.0)


func _add_field(props: Kit, color: Color) -> void:
	props.box(Vector3(26, 0.012, 26), Vector3(0, 0.055, 0), color, false)


## Gọi `plant` theo hàng thẳng trong ruộng, thỉnh thoảng thiếu vài gốc.
func _plant_rows(_cell: Vector2i, row_gap: float, plant_gap: float, plant: Callable) -> void:
	for row in floori(25.0 / row_gap):
		for i in floori(25.0 / plant_gap):
			if _random.randf() < 0.1:
				continue
			plant.call(Vector2(-12.5 + (row + 0.5) * row_gap, -12.5 + (i + 0.5) * plant_gap) + Vector2(_random.randf_range(-0.12, 0.12), _random.randf_range(-0.15, 0.15)))


## Cây ngô cao hơn đầu người: thân, ba lá rủ và một bắp.
func _add_corn(spot: Vector2, cell: Vector2i) -> void:
	var grass: BoxMesher = _builder._grass.get_or_add(cell, BoxMesher.new())
	var base := Vector3(spot.x, 0.04, spot.y)
	var height := _random.randf_range(1.7, 2.3)
	var tint := CORN.lerp(WHEAT, _random.randf_range(0.0, 0.45))
	var turn := _random.randf() * TAU
	grass.add_blade(base, Vector3(cos(turn), 0, sin(turn)) * 0.05, base + Vector3(0, height, 0), tint)
	for i in 3:
		var out := Vector3.FORWARD.rotated(Vector3.UP, turn + i * 2.1)
		var joint := base + Vector3(0, height * (0.25 + 0.2 * i), 0)
		grass.add_blade(joint, out.cross(Vector3.UP) * 0.07, joint + out * 0.6 + Vector3.UP * 0.25, tint.lightened(0.05))


func _add_scarecrow(props: Kit, at: Vector3) -> void:
	props.box(Vector3(0.1, 2.0, 0.1), at + Vector3(0, 1.0, 0), Builder.WOOD)
	props.box(Vector3(1.6, 0.08, 0.08), at + Vector3(0, 1.45, 0), Builder.WOOD, false)
	props.box(Vector3(0.55, 0.7, 0.3), at + Vector3(0, 1.3, 0), Color(0.45, 0.2, 0.17), false)
	props.box(Vector3(0.3, 0.32, 0.3), at + Vector3(0, 1.9, 0), HAY, false)
	props.frustum(0.36, 0.08, 0.3, at + Vector3(0, 2.05, 0), HAY.darkened(0.35), false, 8)


func _add_round_bale(props: Kit, at: Vector3, yaw: float) -> void:
	var basis := Basis(Vector3.UP, deg_to_rad(yaw))
	props.frustum(0.75, 0.75, 1.3, at + Vector3(0, 0.72, 0) + basis * Vector3(0, 0, -0.65), HAY, true, 12, Vector3(90, yaw, 0))


func _add_well(props: Kit, at: Vector3) -> void:
	props.frustum(0.95, 0.95, 0.85, at, STONE, true, 10)
	props.frustum(0.72, 0.72, 0.02, at + Vector3(0, 0.85, 0), Builder.DARK, false, 10)
	for x: float in [-0.8, 0.8]:
		props.box(Vector3(0.12, 2.3, 0.12), at + Vector3(x, 1.15, 0), Builder.WOOD)
	for side: float in [-1.0, 1.0]:
		props.box(Vector3(2.2, 0.07, 1.0), at + Vector3(0, 2.4, side * 0.4), Builder.WOOD.darkened(0.25), false, Vector3(side * 32.0, 0, 0))


func _add_vegetables(center: Vector3, props: Kit) -> void:
	_add_field(props, Color(0.34, 0.25, 0.16))
	var crops: Array[Color] = [Color(0.35, 0.5, 0.22), Color(0.28, 0.42, 0.3), Color(0.5, 0.52, 0.2)]
	for row in 9:
		var x := -11.0 + row * 2.6
		props.box(Vector3(1.0, 0.16, 20.0), Vector3(x, 0.08, -2.0), Color(0.29, 0.2, 0.13), false)
		for i in 17:
			if _random.randf() < 0.2:
				continue
			var size := _random.randf_range(0.28, 0.5)
			props.box(Vector3(size, size * 0.7, size), Vector3(x, 0.16 + size * 0.3, -11.4 + i * 1.18), crops[row % 3].darkened(_random.randf_range(0.0, 0.25)), false,
					Vector3(0, _random.randf() * 90.0, _random.randf_range(-10, 10)))
			if row % 3 == 2:
				props.box(Vector3.ONE * 0.26, Vector3(x + 0.3, 0.26, -11.1 + i * 1.18), Color(0.8, 0.4, 0.12), false)
	_place_prop("box", center + Vector3(-9.0, 0, 11.0), 10, "food")
	_place_prop("box", center + Vector3(-7.4, 0, 11.2), -20, "farm")
	_add_scarecrow(props, Vector3(3.3, 0, 0))


func _rail_fence(props: Kit, a: Vector2, b: Vector2) -> void:
	var length := a.distance_to(b)
	var yaw := rad_to_deg(atan2(-(b.y - a.y), b.x - a.x))
	var middle := Vector3((a.x + b.x) / 2.0, 0, (a.y + b.y) / 2.0)
	for y: float in [0.5, 0.95]:
		props.box(Vector3(length, 0.1, 0.06), middle + Vector3(0, y, 0), Builder.WOOD.lightened(0.1), false, Vector3(0, yaw, 0))
	props.shapes.append([Vector3(length, 1.1, 0.12), middle + Vector3(0, 0.55, 0), Basis(Vector3.UP, deg_to_rad(yaw))])
	var count := maxi(roundi(length / 2.5), 1)
	for i in count + 1:
		var spot := a.lerp(b, i / float(count))
		props.box(Vector3(0.14, 1.2, 0.14), Vector3(spot.x, 0.6, spot.y), Builder.WOOD.darkened(0.15), false)


func _add_pasture(center: Vector3, props: Kit) -> void:
	props.box(Vector3(26, 0.012, 26), Vector3(0, 0.055, 0), Color(0.36, 0.42, 0.19), false)
	var half := 12.8
	_rail_fence(props, Vector2(-half, -half), Vector2(half, -half))
	_rail_fence(props, Vector2(-half, -half), Vector2(-half, half))
	_rail_fence(props, Vector2(half, -half), Vector2(half, half))
	# Hai cổng: một phía nam, một phía bắc đã gãy đổ.
	_rail_fence(props, Vector2(-half, half), Vector2(-2.0, half))
	_rail_fence(props, Vector2(2.0, half), Vector2(half, half))
	for i in 4:
		_add_round_bale(props, Vector3(-8.0 + i * 5.2, 0, -7.0 + 4.0 * (i % 2)), _random.randf() * 180.0)
	props.box(Vector3(3.0, 0.55, 0.8), Vector3(-6.0, 0.28, 6.0), Builder.METAL.darkened(0.1))
	props.box(Vector3(2.8, 0.02, 0.6), Vector3(-6.0, 0.56, 6.0), WATER, false)
	_place_prop("box", center + Vector3(8.0, 0, 7.5), 25, "farm")


func _add_greenhouse(center: Vector3, props: Kit) -> void:
	var frame := Color(0.76, 0.78, 0.76)
	props.box(Vector3(9.0, 0.012, 18.0), Vector3(0, 0.055, 0), DIRT.darkened(0.2), false)
	for i in 7:
		var z := -9.0 + i * 3.0
		for side: float in [-1.0, 1.0]:
			props.box(Vector3(0.1, 2.3, 0.1), Vector3(side * 4.5, 1.15, z), frame)
			props.box(Vector3(4.8, 0.08, 0.08), Vector3(side * 2.25, 3.05, z), frame, false, Vector3(0, 0, -side * 18.5))
	for side: float in [-1.0, 1.0]:
		props.box(Vector3(0.12, 0.7, 18.0), Vector3(side * 4.5, 0.35, 0), Builder.CONCRETE)
		props.box(Vector3(0.08, 0.08, 18.0), Vector3(side * 4.5, 2.3, 0), frame, false)
	props.box(Vector3(0.08, 0.08, 18.0), Vector3(0, 3.8, 0), frame, false)
	# Vài tấm kính còn sót lại.
	for pane: Array in [[-1.0, -7.5], [-1.0, 1.5], [1.0, -4.5], [1.0, 4.5], [1.0, 7.5]]:
		props.box(Vector3(0.04, 1.55, 2.8), Vector3(pane[0] * 4.5, 1.5, pane[1]), Color(0.55, 0.66, 0.66))
	for x: float in [-2.3, 2.3]:
		props.box(Vector3(1.3, 0.6, 13.0), Vector3(x, 0.3, -0.5), Builder.WOOD.darkened(0.15))
		for i in 15:
			var size := _random.randf_range(0.35, 0.8)
			props.box(Vector3(0.6, size, 0.5), Vector3(x + _random.randf_range(-0.2, 0.2), 0.6 + size / 2.0, -6.6 + i * 0.85),
					Builder.LEAF.lightened(_random.randf_range(-0.05, 0.12)), false, Vector3(0, _random.randf() * 90.0, 0))
	_add_footprint(center, Vector2(9, 18))
	_place_prop("shelf", center + Vector3(-2.4, 0, -8.5), 0, "farm")
	_place_prop("shelf", center + Vector3(2.4, 0, -8.5), 0, "food")
	_place_prop("box", center + Vector3(7.0, 0, 5.0), 15, "farm")


## Cối gió bơm nước và bồn nước, nhìn thấy từ xa để định hướng.
func _add_windmill(center: Vector3, props: Kit) -> void:
	var steel := Builder.METAL.lightened(0.1)
	var top := 12.0
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var from := Vector3(corner.x * 1.5, 0, corner.y * 1.5)
		var to := Vector3(corner.x * 0.25, top, corner.y * 0.25)
		var basis := Basis(Quaternion(Vector3.UP, (to - from).normalized()))
		props.add_frustum(0.1, 0.07, from.distance_to(to), from, steel, 4, basis)
		props.add_far_frustum(0.12, 0.1, from.distance_to(to), from, steel, 4, basis)
		props.shapes.append([Vector3(0.2, 3.0, 0.2), from + (to - from) * 0.12, Basis()])
	for level in 4:
		var half := lerpf(1.5, 0.25, (level + 0.5) / 4.0)
		for side in 4:
			props.box(Vector3(half * 2.0, 0.07, 0.07), Basis(Vector3.UP, side * PI / 2.0) * Vector3(0, (level + 0.5) * 3.0, half), steel, false, Vector3(0, side * 90.0, 0))
	var hub := Vector3(0, top + 0.2, 0.7)
	for i in 12:
		var spin := i * TAU / 12.0
		var at := hub + Vector3(-sin(spin), cos(spin), 0) * 1.4
		props.box(Vector3(0.5, 2.0, 0.04), at, steel.lightened(0.12 * (i % 2)), false, Vector3(0, 0, i * 30.0))
		props.far.append([Vector3(0.5, 2.0, 0.04), at, steel, Basis.from_euler(Vector3(0, 0, spin))])
	props.box(Vector3(0.08, 1.1, 1.8), Vector3(0, top + 0.2, -1.4), BARN_RED, false)
	props.box(Vector3(0.1, 0.1, 1.9), Vector3(0, top + 0.2, -0.2), steel, false)
	var tank := Vector3(7.0, 0, -5.0)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		props.box(Vector3(0.2, 4.2, 0.2), tank + Vector3(corner.x * 1.2, 2.1, corner.y * 1.2), Builder.WOOD.darkened(0.2))
	props.frustum(1.9, 1.9, 2.4, tank + Vector3(0, 4.2, 0), Builder.WOOD.lightened(0.05), true, 12)
	props.frustum(2.1, 0.1, 1.0, tank + Vector3(0, 6.6, 0), BARN_RED.darkened(0.2), false, 12)
	props.box(Vector3(3.4, 0.6, 1.2), Vector3(-5.0, 0.3, 3.0), Builder.METAL.darkened(0.15))
	props.box(Vector3(3.2, 0.02, 1.0), Vector3(-5.0, 0.61, 3.0), WATER, false)
	_place_prop("locker", center + Vector3(7.0, 0, -7.2), 0, "farm")
	_place_prop("box", center + Vector3(3.2, 0, 4.0), -12, "farm")


func _add_orchard(center: Vector3, props: Kit) -> void:
	props.box(Vector3(26, 0.012, 26), Vector3(0, 0.055, 0), Color(0.33, 0.38, 0.18), false)
	for row in 4:
		for column in 4:
			if _random.randf() < 0.12:
				continue
			var at := Vector3(-10.2 + column * 6.8, 0, -10.2 + row * 6.8)
			props.frustum(0.2, 0.14, 1.9, at, BARK, false, 6)
			props.shapes.append([Vector3(0.36, 3.0, 0.36), at + Vector3(0, 1.5, 0), Basis()])
			for i in 2:
				var size := _random.randf_range(1.9, 2.5) - i * 0.6
				props.box(Vector3(size, size * 0.6, size), at + Vector3(0, 2.2 + i * 0.85, 0), Builder.LEAF.lightened(_random.randf_range(0.0, 0.1)), false,
						Vector3(_random.randf_range(-6, 6), i * 40.0, 0))
			for i in 7:
				var out := Vector3.FORWARD.rotated(Vector3.UP, i * 0.9) * 1.12
				props.box(Vector3.ONE * 0.16, at + out + Vector3(0, 1.75 + 0.2 * (i % 4), 0), Color(0.72, 0.16, 0.1), false)
	_place_prop("box", center + Vector3(0.2, 0, 3.4), 20, "food")


func _add_machine_yard(center: Vector3, props: Kit) -> void:
	props.box(Vector3(26, 0.012, 24), Vector3(0, 0.055, 1), DIRT.lightened(0.06), false)
	# Mái che mở ba mặt.
	for x: float in [-9.0, -3.0, 3.0]:
		for z: float in [4.5, 10.5]:
			props.box(Vector3(0.2, 3.4, 0.2), Vector3(x, 1.7, z), Builder.METAL.darkened(0.3))
	props.box(Vector3(13.0, 0.12, 7.0), Vector3(-3.0, 3.5, 7.5), Color(0.42, 0.44, 0.45), true, Vector3(5, 0, 0))
	props.box(Vector3(12.0, 2.6, 0.12), Vector3(-3.0, 1.3, 10.6), Color(0.45, 0.32, 0.26))
	_add_footprint(center + Vector3(-3, 0, 7.5), Vector2(13, 7))
	_place_prop("workbench", center + Vector3(-7.4, 0, 9.9), 180, "garage")
	_place_prop("shelf", center + Vector3(-4.2, 0, 9.9), 180, "garage")
	_place_prop("locker", center + Vector3(1.8, 0, 9.9), 180, "farm")
	_place_prop("tractor", center + Vector3(-1.4, 0, 6.6), 15, "garage")
	_place_prop("tractor", center + Vector3(8.4, 0, -2.0), -40, "garage")
	# Máy gặt cũ.
	var paint := Color(0.3, 0.42, 0.2)
	props.box(Vector3(2.4, 1.8, 4.6), Vector3(-6.0, 1.7, -4.0), paint)
	props.box(Vector3(1.8, 1.2, 1.5), Vector3(-6.0, 3.2, -2.6), Builder.GLASS, false)
	props.box(Vector3(5.4, 0.8, 1.2), Vector3(-6.0, 0.6, -0.9), Color(0.7, 0.55, 0.15))
	for x: float in [-1.35, 1.35]:
		_add_wheel(props, Vector3(-6.0 + x, 0.85, -2.8), 0.85)
		_add_wheel(props, Vector3(-6.0 + x, 0.5, -5.6), 0.5)
	# Bồn dầu.
	props.frustum(0.8, 0.8, 2.8, Vector3(9.5, 1.5, 7.0), BARN_RED, true, 10, Vector3(90, 0, 0))
	for z: float in [7.5, 9.3]:
		props.box(Vector3(1.2, 0.8, 0.15), Vector3(9.5, 0.4, z), Builder.METAL.darkened(0.3))


func _add_wheel(kit: Kit, at: Vector3, radius: float) -> void:
	kit.frustum(radius, radius, 0.36, at + Vector3(0.18, 0, 0), Builder.DARK, false, 10, Vector3(0, 0, 90))
	kit.frustum(radius * 0.5, radius * 0.5, 0.4, at + Vector3(0.2, 0, 0), Color(0.7, 0.55, 0.15), false, 8, Vector3(0, 0, 90))


# --- Nhà và đồ dựng một lần ---

func _build_tractor() -> void:
	var kit := Kit.new()
	var paint := Color(0.56, 0.2, 0.13)
	kit.box(Vector3(0.9, 0.8, 1.9), Vector3(0, 1.05, 1.0), paint, false)
	kit.box(Vector3(1.3, 0.35, 1.5), Vector3(0, 0.95, -0.7), paint.darkened(0.2), false)
	kit.box(Vector3(0.6, 0.12, 0.5), Vector3(0, 1.3, -0.7), Builder.DARK, false)
	kit.box(Vector3(0.6, 0.6, 0.1), Vector3(0, 1.55, -1.0), Builder.DARK, false)
	for x: float in [-0.65, 0.65]:
		for z: float in [-1.3, 0.0]:
			kit.box(Vector3(0.07, 1.4, 0.07), Vector3(x, 1.8, z), Builder.DARK, false)
		_add_wheel(kit, Vector3(x * 1.45, 0.8, -0.8), 0.8)
		_add_wheel(kit, Vector3(x * 1.1, 0.45, 1.55), 0.45)
	kit.box(Vector3(1.5, 0.08, 1.6), Vector3(0, 2.52, -0.65), paint.darkened(0.1), false)
	kit.box(Vector3(0.09, 0.9, 0.09), Vector3(0.3, 1.85, 1.3), Builder.DARK, false)
	kit.shapes.append([Vector3(2.2, 1.5, 3.4), Vector3(0, 0.75, 0.1), Basis()])
	_builder._save_container(kit, "tractor", "máy kéo")


## Mái dốc hai bên, sống mái dọc trục X, đầu hồi bịt kín.
func _add_gable(kit: Kit, size: Vector3, rise: float, roof: Color, wall: Color) -> void:
	var half := size.z / 2.0 + 0.5
	var length := Vector2(half, rise).length() + 0.1
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(size.x + 0.9, 0.16, length), Vector3(0, size.y + rise / 2.0, side * half / 2.0), roof.darkened(0.05 * (side + 1.0)), true,
				Vector3(rad_to_deg(atan2(rise, half)) * side, 0, 0))
	var steps := 10
	for i in steps:
		var width := minf(half * 2.0 * (1.0 - (i + 0.6) / steps), size.z)
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(0.16, rise / steps, width), Vector3(side * (size.x / 2.0 - 0.1), size.y + rise * (i + 0.5) / steps, 0), wall, false)


func _build_cabin() -> void:
	var logs := Color(0.42, 0.29, 0.18)
	var size := Vector3(8, 2.8, 7)
	var kit: Kit = _builder._shell(size, logs, [[2.4, Builder.DOOR], [5.6, Builder.WINDOW]], [[3.9, Builder.WINDOW]], [[3.4, Builder.WINDOW]], [], false, BreakableWalls.Kind.PARTITION)
	_add_gable(kit, size, 2.0, Color(0.25, 0.27, 0.22), logs)
	kit.box(Vector3(0.9, 5.4, 0.9), Vector3(4.4, 2.7, -1.0), STONE)
	kit.box(Vector3(1.4, 0.45, 2.0), Vector3(-3.0, 0.225, -2.2), Color(0.35, 0.22, 0.2))
	kit.box(Vector3(1.2, 0.72, 0.8), Vector3(1.2, 0.36, 0.4), Builder.WOOD.lightened(0.1))
	_builder._save_building(kit, "cabin", [
		["gun_rack", 1.6, -3.05, 0, "hunter"], ["wardrobe", -0.9, -3.05, 0, "home"], ["counter", 3.45, 1.4, -90, "food"], ["box", -3.2, 0.9, 5, "hunter"],
	], [[-1.5, 3.4, 0]])


func _build_farmhouse() -> void:
	var paint := Color(0.74, 0.71, 0.62)
	var size := Vector3(12, 3, 9)
	var kit: Kit = _builder._shell(size, paint, [[5.9, Builder.DOOR], [2.4, Builder.WINDOW], [9.6, Builder.WINDOW]], [[2.4, Builder.WINDOW], [8.6, Builder.WINDOW]],
			[[4.4, Builder.WINDOW]], [[4.4, Builder.WINDOW]], false)
	kit.box(Vector3(11.8, 0.1, 8.8), Vector3(0, 3.0, 0), paint.darkened(0.2))
	_add_gable(kit, size, 2.6, Color(0.38, 0.2, 0.16), paint)
	kit.wall(Vector2(1.4, -4.3), Vector2(1.4, 4.3), 2.95, paint.lightened(0.08), [[5.6, 1.1, 0.0, 2.2]])
	# Hiên trước.
	kit.box(Vector3(8.0, 0.12, 2.2), Vector3(0, 2.75, 5.5), Color(0.38, 0.2, 0.16), false, Vector3(8, 0, 0))
	for x: float in [-3.8, 3.8]:
		kit.box(Vector3(0.16, 2.6, 0.16), Vector3(x, 1.3, 6.4), paint.lightened(0.1))
	kit.box(Vector3(1.4, 0.74, 0.9), Vector3(-3.0, 0.37, 0.6), Builder.WOOD)
	kit.box(Vector3(1.5, 0.45, 2.0), Vector3(4.9, 0.225, -3.2), Color(0.36, 0.42, 0.52))
	_builder._save_building(kit, "farmhouse", [
		["counter", -2.6, -3.95, 0, "food"], ["fridge", -5.3, -3.9, 0, "food"], ["box", -5.2, 2.6, 5, "farm"],
		["wardrobe", 2.6, -4.0, 0, "home"], ["wardrobe", 5.55, 1.6, -90, "home"], ["desk", 3.4, 3.9, 180, "farm"],
	], [[0.0, 4.4, 0]])


func _build_barn() -> void:
	var size := Vector3(14, 4.2, 12)
	var kit: Kit = _builder._shell(size, BARN_RED, [[6.9, [4.0, 0.0, 3.3]]], [[6.9, [3.0, 0.0, 3.0]]], [[5.9, [2.0, 1.8, 2.9]]], [[5.9, [2.0, 1.8, 2.9]]], false, BreakableWalls.Kind.SHEET)
	_add_gable(kit, size, 3.4, Color(0.3, 0.3, 0.32), BARN_RED)
	var trim := Color(0.8, 0.77, 0.7)
	for x: float in [-2.1, 2.1]:
		kit.box(Vector3(0.2, 3.4, 0.08), Vector3(x, 1.7, 6.04), trim, false)
	kit.box(Vector3(4.4, 0.2, 0.08), Vector3(0, 3.4, 6.04), trim, false)
	for x: float in [-3.4, 3.4]:
		for z: float in [-2.6, 2.6]:
			kit.box(Vector3(0.25, 5.4, 0.25), Vector3(x, 2.7, z), Builder.WOOD.darkened(0.2))
		# Vách chuồng thấp.
		kit.box(Vector3(3.2, 1.2, 0.1), Vector3(x + 1.7 * signf(x), 0.6, 1.2), Builder.WOOD)
	for i in 5:
		kit.box(Vector3(1.3, 0.7, 0.75), Vector3(4.6 + 0.9 * (i % 2), 0.35 + 0.7 * floorf(i / 2.0), -5.2), HAY.darkened(0.05 * i), true, Vector3(0, i * 4 - 8, 0))
	_builder._save_building(kit, "barn", [
		["shelf", -6.45, -2.4, 90, "farm"], ["workbench", 6.4, -1.6, -90, "garage"], ["box", -5.4, 4.2, 10, "farm"],
		["box", 5.4, 4.0, -12, "farm"], ["wood_pile", -4.4, -5.2, 0, "lumber"],
	])


# --- Tiện ích ---

func _place_prop(id: String, at: Vector3, angle: float, table: String) -> void:
	_builder._prop(_city, id, at, angle, table)


func _add_footprint(center: Vector3, size: Vector2) -> void:
	_builder._footprints.append(Rect2(Vector2(center.x, center.z) - size / 2.0, size))


func _add_spawn(center: Vector3, reach: float) -> void:
	_builder._spawns.append(center + Vector3(_random.randf_range(-reach, reach), 0.05, _random.randf_range(-reach, reach)))
