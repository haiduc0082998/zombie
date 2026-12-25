extends RefCounted
## Nền chung cho các script dựng vùng ngoài thành phố: mặt đất, cây cỏ, đường, hàng rào, chòi canh.
## Lúc chơi mỗi vùng có thể xoay và đứng ở bất kỳ phía nào quanh thành phố (WorldLayout), nên cả bốn cạnh phải như nhau:
## chừa đường vành đai, không đặt gì lấn qua mép vùng.
## Mỗi ô 34 m theo một chữ cái trong bố cục; hàng đầu là phía bắc, cột đầu là phía tây.

const Builder := preload("res://tools/build_city.gd")
const Kit := preload("res://tools/kit.gd")
const PITCH := Builder.PITCH
## Nửa cạnh của cả thế giới.
const HALF_WORLD := PITCH * 7.5
const DIRT := Color(0.41, 0.31, 0.2)
const PINE := Color(0.13, 0.25, 0.14)
const BARK := Color(0.28, 0.2, 0.14)
const WATER := Color(0.17, 0.3, 0.33)
const STONE := Color(0.42, 0.42, 0.4)
const SAND := Color(0.6, 0.48, 0.31)
const SANDSTONE := Color(0.58, 0.38, 0.25)
const CACTUS := Color(0.27, 0.38, 0.2)
## Góc mỗi ô luôn để trống, test dùng để kiểm tra đường đi.
const CLEAR_CORNER := Vector2(14.8, 13.5)

## Script đang chạy tools/build_city.gd; bản chạy bằng --script không cùng kiểu với bản preload.
var _builder: SceneTree
var _city: Node3D
var _random := RandomNumberGenerator.new()
## Đường mòn, mỗi đường là các điểm (x, z).
var _trails: Array[PackedVector2Array] = []
## Đường thẳng: [điểm đầu, điểm cuối, bề rộng].
var _lanes: Array[Array] = []
var _trees := PackedVector2Array()
var _patches := 0


func _init(builder: SceneTree) -> void:
	_builder = builder


## Nền, mảng màu và đường của một vùng 5 x 5 ô.
func _build_ground(ground_node: Node3D, area: Rect2i, id: String, color: Color, patches: Array[Color], count: int, road: Color) -> void:
	var kit := Kit.new()
	var rect := Rect2(Vector2(area.position) * PITCH - Vector2.ONE * PITCH / 2.0, Vector2(area.size) * PITCH)
	_patches = 0
	kit.box(Vector3(rect.size.x, 0.4, rect.size.y), Vector3(rect.get_center().x, -0.2, rect.get_center().y), color, false)
	_add_patches(kit, rect.grow(-7.5), count, patches, color)
	for trail in _trails:
		_draw_path(kit, trail, 2.6, road)
	for lane in _lanes:
		_draw_path(kit, [lane[0], lane[1]], lane[2], road.lightened(0.02 * lane[2]))
	_save_ground(ground_node, kit, id, WorldLayout.area_of(area.get_center()))


## Rải đồ vào chỗ trống của một ô: gọi `place` với vị trí tính từ tâm ô.
func _scatter(center: Vector3, clearing: float, attempts: int, spacing: float, place: Callable, reach := 15.5) -> void:
	for attempt in attempts:
		var spot := Vector2(_random.randf_range(-reach, reach), _random.randf_range(-reach, reach))
		if _is_free(spot, center, clearing, spacing):
			_trees.append(Vector2(center.x, center.z) + spot)
			place.call(Vector3(spot.x, 0, spot.y))


func _each_cell(area: Rect2i, layout: Array[String], build_cell: Callable) -> void:
	for row in area.size.y:
		for column in area.size.x:
			var cell := area.position + Vector2i(column, row)
			var props := Kit.new()
			var center := Vector3(cell.x, 0, cell.y) * PITCH
			build_cell.call(layout[row][column], cell, center, props)
			_builder._add_props(_city, props, center)


## Tên node theo vùng, để City xoay mặt đất cùng với các ô của vùng đó.
func _save_ground(ground_node: Node3D, kit: Kit, id: String, area: Vector2i) -> void:
	var mesh := MeshInstance3D.new()
	mesh.mesh = _builder._save_mesh(kit, "ground_" + id.to_snake_case())
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_builder._add(ground_node, mesh, "Area_%d_%d" % [area.x, area.y], _city)


## Mảng màu loang trên đất, mỗi mảng một độ cao để không chớp hình.
func _add_patches(kit: Kit, area: Rect2, count: int, colors: Array[Color], floor_color: Color) -> void:
	for i in count:
		var spot := area.position + Vector2(_random.randf(), _random.randf()) * area.size
		kit.frustum(_random.randf_range(2.5, 7.0), 2.0, 0.004, Vector3(spot.x, 0.012 + i * 0.0001, spot.y),
				colors[i % colors.size()].lerp(floor_color, _random.randf_range(0.2, 0.7)), false, 8, Vector3(0, _random.randf() * 90.0, 0))


func _draw_path(kit: Kit, points: PackedVector2Array, width: float, color: Color) -> void:
	for i in points.size() - 1:
		var from := points[i]
		var to := points[i + 1]
		var middle := (from + to) / 2.0
		_patches += 1
		kit.box(Vector3(width, 0.008, from.distance_to(to) + width * 0.4), Vector3(middle.x, 0.03 + _patches * 0.0008, middle.y), color, false,
				Vector3(0, rad_to_deg(atan2(to.x - from.x, to.y - from.y)), 0))


## Biển tên ở cả bốn phía vùng, quay ra ngoài, để đi từ hướng nào tới cũng thấy. Gọi trước khi trồng cây.
func _add_region_signs(area: Rect2i, words: String) -> void:
	var center := Vector3(area.get_center().x, 0, area.get_center().y) * PITCH
	for side in 4:
		var spot := center + Vector3(20.6, 0, 80.6).rotated(Vector3.UP, side * PI / 2.0)
		_trees.append(Vector2(spot.x, spot.z))
		_add_road_sign(spot, side * 90.0, words)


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
	# Đường vành đai chạy dọc cả bốn cạnh vùng.
	var best := INF
	for axis in 2:
		for line: float in [PITCH * 2.5, HALF_WORLD]:
			best = minf(best, absf(absf(point[axis]) - line) - (Builder.RING_ROAD - 2.6) / 2.0)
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


## Đồ mọc và rơi vãi của vùng khô. Ô `is_open` rải khắp, ô có công trình chỉ rải dải ngoài.
func _add_desert_growth(cell: Vector2i, center: Vector3, props: Kit, is_open: bool, count := 9) -> void:
	for i in 5 if is_open else 2:
		# Gợn cát thấp, chỉ để nhìn.
		var spot := Vector2(_random.randf_range(-13, 13), _random.randf_range(-13, 13)) if is_open else _rim_spot(13.0)
		if _trail_distance(Vector2(center.x, center.z) + spot) > 4.0:
			props.frustum(_random.randf_range(2.6, 4.2), 0.3, _random.randf_range(0.16, 0.34), Vector3(spot.x, 0, spot.y), SAND.lightened(_random.randf_range(0.03, 0.12)), false, 9,
					Vector3(0, _random.randf() * 90.0, 0))
	for attempt in count * 3:
		if count == 0:
			break
		var spot := Vector2(_random.randf_range(-13, 13), _random.randf_range(-13, 13)) if is_open else _rim_spot(14.0)
		if not _is_free(spot, center, 0.0, 3.4):
			continue
		count -= 1
		_trees.append(Vector2(center.x, center.z) + spot)
		var at := Vector3(spot.x, 0, spot.y)
		var roll := _random.randf()
		if roll < 0.4:
			_add_cactus(props, at)
		elif roll < 0.58:
			_add_dry_bush(props, at)
		elif roll < 0.7:
			_add_bones(props, at)
		elif roll < 0.82:
			_add_dead_tree(props, at)
		else:
			_add_boulder(props, at, _random.randf_range(0.4, 0.9), SANDSTONE)


## Điểm trên dải trống quanh ô, cách tâm chừng `distance`.
func _rim_spot(distance: float) -> Vector2:
	var along := _random.randf_range(-13.0, 13.0)
	var out := distance + _random.randf_range(-0.4, 0.4)
	return Vector2(along, out).rotated(_random.randi_range(0, 3) * PI / 2.0)


## Xương rồng khía thân tròn, vài nhánh chìa ra rồi mọc thẳng lên.
func _add_cactus(kit: Kit, at: Vector3) -> void:
	var height := _random.randf_range(2.0, 4.6)
	var color := CACTUS.lightened(_random.randf_range(0.0, 0.08))
	kit.frustum(0.26, 0.2, height, at, color, false, 8)
	kit.frustum(0.2, 0.05, 0.16, at + Vector3(0, height, 0), color.lightened(0.05), false, 8)
	kit.shapes.append([Vector3(0.44, height, 0.44), at + Vector3(0, height / 2.0, 0), Basis()])
	var yaw := _random.randf() * 360.0
	for i in _random.randi_range(0, 3):
		var turn := yaw + i * 130.0
		var out := Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(turn))
		var y := height * _random.randf_range(0.35, 0.6)
		var arm := height * _random.randf_range(0.22, 0.36)
		kit.box(Vector3(0.22, 0.22, 0.6), at + out * 0.4 + Vector3(0, y, 0), color, false, Vector3(0, turn, 0))
		kit.frustum(0.14, 0.1, arm, at + out * 0.66 + Vector3(0, y - 0.1, 0), color.lightened(0.03), false, 7)


func _add_dry_bush(kit: Kit, at: Vector3) -> void:
	var color := Color(0.5, 0.38, 0.22).darkened(_random.randf_range(0.0, 0.2))
	for i in 9:
		kit.box(Vector3(0.04, _random.randf_range(0.6, 1.0), 0.04), at + Vector3(0, 0.3, 0), color, false,
				Vector3(_random.randf_range(20, 62), i * 40.0, 0))


## Bộ xương thú: sọ có sừng và hàng xương sườn.
func _add_bones(kit: Kit, at: Vector3) -> void:
	var white := Color(0.82, 0.77, 0.66)
	var yaw := _random.randf() * 360.0
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	kit.box(Vector3(0.24, 0.2, 0.42), at + turn * Vector3(0, 0.1, 1.2), white, false, Vector3(8, yaw, 0))
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.32, 0.05, 0.06), at + turn * Vector3(side * 0.24, 0.22, 1.08), white.darkened(0.15), false, Vector3(0, yaw, side * 28.0))
		for i in 4:
			kit.box(Vector3(0.05, 0.55, 0.06), at + turn * Vector3(side * 0.26, 0.22, 0.6 - i * 0.28), white, false, Vector3(0, yaw, side * 24.0))
	kit.box(Vector3(0.08, 0.07, 1.6), at + turn * Vector3(0, 0.42, 0.25), white.darkened(0.08), false, Vector3(0, yaw, 0))


## Mỏm đá sa thạch nhiều tầng.
func _add_mesa(kit: Kit, at: Vector3, radius: float) -> void:
	var y := 0.0
	for i in 4:
		var height := radius * _random.randf_range(0.3, 0.5)
		kit.frustum(radius * (1.0 - 0.16 * i), radius * (0.94 - 0.16 * i), height, at + Vector3(0, y, 0), SANDSTONE.lightened(0.06 * (i % 2)), true, 8,
				Vector3(0, _random.randf() * 45.0, 0))
		y += height


## Hoa dại thành khóm cho nửa đồng bằng.
func _add_flowers(cell: Vector2i, center: Vector3, clearing: float, bunches: int) -> void:
	var colors: Array[Color] = [Color(0.86, 0.74, 0.2), Color(0.82, 0.82, 0.78), Color(0.62, 0.34, 0.62), Color(0.78, 0.26, 0.2)]
	for i in bunches:
		var middle := Vector2(_random.randf_range(-15, 15), _random.randf_range(-15, 15))
		if middle.length() < clearing or _trail_distance(Vector2(center.x, center.z) + middle) < 2.4:
			continue
		var tint := colors[_random.randi() % colors.size()]
		for flower in 7:
			_add_tuft(cell, middle + Vector2.from_angle(_random.randf() * TAU) * _random.randf_range(0.1, 1.1), _random.randf_range(0.25, 0.45), tint, 3, 0.045)


func _add_stump(kit: Kit, at: Vector3, radius: float) -> void:
	kit.frustum(radius * 1.25, radius, 0.45, at, BARK, true, 8)
	kit.frustum(radius * 0.9, radius * 0.9, 0.02, at + Vector3(0, 0.45, 0), Builder.WOOD.lightened(0.25), false, 8)


func _add_boulder(kit: Kit, at: Vector3, radius: float, stone := STONE) -> void:
	var tint := stone.darkened(_random.randf_range(0.0, 0.2))
	kit.frustum(radius, radius * 0.55, radius * 1.25, at + Vector3(0, -0.15, 0), tint, true, 6,
			Vector3(_random.randf_range(-9, 9), _random.randf() * 90.0, _random.randf_range(-9, 9)))


## Chòi canh cao 6,4 m, hai vế thang; trên đỉnh là chỗ có súng tốt.
func _add_watchtower(center: Vector3, props: Kit, wood := Builder.WOOD.darkened(0.1),
		containers: Array[String] = ["gun_rack", "military_crate", "box"], tables: Array[String] = ["hunter", "hunter", "farm"]) -> void:
	var top := 6.4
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
	_place_prop(containers[0], center + Vector3(-1.2, top, -2.0), 0, tables[0])
	_place_prop(containers[1], center + Vector3(-1.9, top, 1.2), 90, tables[1])
	_place_prop(containers[2], center + Vector3(-4.0, 0, 1.5), 20, tables[2])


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


func _add_wheel(kit: Kit, at: Vector3, radius: float) -> void:
	kit.frustum(radius, radius, 0.36, at + Vector3(0.18, 0, 0), Builder.DARK, false, 10, Vector3(0, 0, 90))
	kit.frustum(radius * 0.5, radius * 0.5, 0.4, at + Vector3(0.2, 0, 0), Color(0.7, 0.55, 0.15), false, 8, Vector3(0, 0, 90))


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


func _place_prop(id: String, at: Vector3, angle: float, table: String) -> void:
	_builder._prop(_city, id, at, angle, table)


func _add_footprint(center: Vector3, size: Vector2) -> void:
	_builder._footprints.append(Rect2(Vector2(center.x, center.z) - size / 2.0, size))


## Điểm thả zombie trên dải trống quanh mép ô, để không rơi vào giữa nhà cửa, đồ đạc.
func _add_spawn(center: Vector3) -> void:
	var spot := Vector3(_random.randf_range(-15.0, 15.0), 0.05, _random.randf_range(14.0, 16.0))
	var side := _random.randi_range(0, 3)
	_builder._spawns.append(center + spot.rotated(Vector3.UP, side * PI / 2.0))
	# Con đi cùng, ở cạnh đối diện.
	_builder._spawns.append(center + Vector3(-spot.x * 0.7, spot.y, spot.z).rotated(Vector3.UP, (side + 2) * PI / 2.0))
