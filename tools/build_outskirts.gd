extends "res://tools/region_builder.gd"
## Dựng 6 vùng ngoài cùng: mỏ đá, đầm lầy, sân bay, khu quân sự, khu công nghiệp, ngoại ô.
## Do tools/build_city.gd gọi, không chạy riêng.

## R đồi đá, P mỏ bậc thang, T hầm mỏ, C máy nghiền, B lán công nhân (kẻ cướp chiếm), O đống quặng và xe tải.
const QUARRY: Array[String] = ["RRTRR", "RPPCR", "OPPBR", "RSTOR", "RRORR"]
## M đầm nước, V xóm chài, I xác tàu, D cầu câu.
const SWAMP: Array[String] = ["MMIMM", "MVMMD", "IMVMM", "MMMVI", "DMMMM"]
## G bãi cỏ, J máy bay nhỏ gãy cánh, B ra đa, R đường băng, H nhà chứa máy bay, A máy bay chở khách, P sân đỗ,
## F bồn nhiên liệu, K thùng hàng, T nhà ga, U đài kiểm soát, C bãi xe.
const AIRPORT: Array[String] = ["GJGGB", "RRRRR", "HAPAH", "FKTUC", "GCGKG"]
## O bãi trống có công sự, G chòi gác, K trạm kiểm soát, B doanh trại, T lều, M kho vũ khí, V bãi xe, H trực thăng, L viện nghiên cứu, R trường bắn.
const MILITARY: Array[String] = ["GOKOG", "BTMBV", "OHLVO", "BTRBO", "GOOOG"]
## W nhà kho, C bãi thùng hàng, P trạm điện, S bồn chứa, F nhà máy, T bãi xe tải, E tháp làm mát, Y bãi phế liệu.
const INDUSTRY: Array[String] = ["WCPCW", "SFTFS", "CWECY", "PTFSP", "YCWCY"]
## H nhà ở, P sân chơi, S trường học, C nhà thờ, K trạm y tế, G trạm xăng, M siêu thị.
const SUBURB: Array[String] = ["HHGHH", "HPHHS", "HHCHH", "KHHPH", "HHMHH"]

const ASPHALT := Color(0.27, 0.27, 0.28)
const PAVING := Color(0.46, 0.45, 0.42)
const LAWN := Color(0.32, 0.4, 0.19)
const GRAVEL := Color(0.42, 0.37, 0.31)
const MUD := Color(0.25, 0.3, 0.14)
const OLIVE := Color(0.3, 0.33, 0.2)
const SANDBAG := Color(0.55, 0.49, 0.36)
const WHITE := Color(0.8, 0.81, 0.8)
const STEEL := Color(0.45, 0.47, 0.5)
const RUST := Color(0.45, 0.26, 0.17)
const CARGO_COLORS: Array[Color] = [Color(0.5, 0.2, 0.15), Color(0.2, 0.34, 0.46), Color(0.32, 0.4, 0.24), Color(0.62, 0.47, 0.18), Color(0.45, 0.46, 0.46)]


func build_assets() -> void:
	_build_truck()
	_build_cargo()
	_build_large_buildings()
	_build_small_buildings()


func build(city: Node3D, ground_node: Node3D) -> void:
	_city = city
	_random.seed = 2510

	_lanes = [_lane_x(-119, -255, -85, 3.0), _lane_x(-187, -255, -85, 3.0), _lane_z(-119, -255, -85, 3.0), _lane_z(-187, -255, -85, 3.0)]
	_build_ground(ground_node, Builder.QUARRY_CELLS, "Quarry", SAND.lerp(SANDSTONE, 0.35), [STONE.lerp(SAND, 0.4), SANDSTONE, SAND.darkened(0.2)], 120, DIRT.lightened(0.08))
	_add_region_signs(Builder.QUARRY_CELLS, "MỎ ĐÁ\nđang nổ mìn")
	_each_cell(Builder.QUARRY_CELLS, QUARRY, _build_quarry_cell)

	_lanes = [_lane_x(153, -255, -85, 1.6), _lane_x(221, -255, -85, 1.6), _lane_z(-119, 85, 255, 1.6), _lane_z(-187, 85, 255, 1.6)]
	_build_ground(ground_node, Builder.SWAMP_CELLS, "Swamp", MUD, [Color(0.18, 0.22, 0.12), Color(0.3, 0.27, 0.16), MUD.darkened(0.25)], 150, Color(0.33, 0.27, 0.18))
	_add_region_signs(Builder.SWAMP_CELLS, "ĐẦM LẦY\nkhông bơi")
	_each_cell(Builder.SWAMP_CELLS, SWAMP, _build_swamp_cell)

	_lanes = [_lane_z(17, -255, -84, 6.0), _lane_x(-119, -20, 85, 4.0), _lane_x(-187, -20, 85, 4.0), _lane_z(51, -255, -84, 4.0)]
	_build_ground(ground_node, Builder.AIRPORT_CELLS, "Airport", SAND, [SAND.lightened(0.12), SAND.darkened(0.15), Color(0.52, 0.45, 0.27)], 90, ASPHALT)
	_add_region_signs(Builder.AIRPORT_CELLS, "SÂN BAY\nSAO VIỆT")
	_each_cell(Builder.AIRPORT_CELLS, AIRPORT, _build_airport_cell)

	_lanes = [_lane_x(-119, 85, 255, 5.0), _lane_x(-187, 85, 255, 5.0), _lane_z(119, -255, -85, 5.0), _lane_z(187, -255, -85, 5.0)]
	_build_ground(ground_node, Builder.MILITARY_CELLS, "Military", SAND.darkened(0.06), [SAND.lightened(0.1), Color(0.5, 0.42, 0.26), SAND.darkened(0.2)], 110, ASPHALT)
	_add_region_signs(Builder.MILITARY_CELLS, "KHU QUÂN SỰ\nđiểm sơ tán số 3")
	_each_cell(Builder.MILITARY_CELLS, MILITARY, _build_military_cell)

	_lanes = [_lane_x(17, 84, 255, 5.0), _lane_x(-51, 84, 255, 5.0), _lane_z(119, -85, 85, 5.0), _lane_z(187, -85, 85, 5.0)]
	_build_ground(ground_node, Builder.INDUSTRY_CELLS, "Industry", SAND.darkened(0.16), [Color(0.4, 0.35, 0.28), SAND, Color(0.45, 0.4, 0.33)], 120, ASPHALT)
	_add_region_signs(Builder.INDUSTRY_CELLS, "KHU CÔNG NGHIỆP\ncấm người lạ")
	_each_cell(Builder.INDUSTRY_CELLS, INDUSTRY, _build_industry_cell)

	_lanes = []
	for line: float in [119.0, 153.0, 187.0, 221.0]:
		_lanes.append(_lane_x(line, 85, 255, 5.0))
		_lanes.append(_lane_z(line, 85, 255, 5.0))
	_build_ground(ground_node, Builder.SUBURB_CELLS, "Suburb", LAWN, [Color(0.4, 0.42, 0.22), LAWN.darkened(0.15), LAWN.lightened(0.05)], 90, ASPHALT)
	_add_region_signs(Builder.SUBURB_CELLS, "NGOẠI Ô\nyên bình")
	_each_cell(Builder.SUBURB_CELLS, SUBURB, _build_suburb_cell)



func _lane_x(x: float, from: float, to: float, width: float) -> Array:
	return [Vector2(x, from), Vector2(x, to), width]


func _lane_z(z: float, from: float, to: float, width: float) -> Array:
	return [Vector2(from, z), Vector2(to, z), width]


## Mặt nền lát của một ô.
func _pave(props: Kit, color: Color, size := Vector2(27, 27)) -> void:
	props.box(Vector3(size.x, 0.012, size.y), Vector3(0, 0.055, 0), color, false)


## Va chạm tròn: bốn hộp xoay chồng lên nhau, sát hơn một hộp vuông với khối lớn.
func _round_shape(props: Kit, radius: float, height: float, at: Vector3) -> void:
	for i in 4:
		props.shapes.append([Vector3(radius * 1.84, height, radius * 0.76), at + Vector3(0, height / 2.0, 0), Basis(Vector3.UP, i * PI / 4.0)])


func _add_tank(props: Kit, at: Vector3, radius: float, height: float, color: Color) -> void:
	props.frustum(radius, radius, height, at, color, false, 14)
	props.frustum(radius, radius * 0.2, radius * 0.25, at + Vector3(0, height, 0), color.darkened(0.12), false, 14)
	for i in 2:
		props.frustum(radius + 0.04, radius + 0.04, 0.14, at + Vector3(0, height * (0.33 + 0.33 * i), 0), color.darkened(0.2), false, 14)
	_round_shape(props, radius, height, at)


func _add_sandbags(props: Kit, at: Vector3, length: float, yaw: float) -> void:
	props.box(Vector3(length, 0.6, 0.9), at + Vector3(0, 0.3, 0), SANDBAG, true, Vector3(0, yaw, 0))
	props.box(Vector3(length * 0.92, 0.5, 0.65), at + Vector3(0, 0.85, 0), SANDBAG.lightened(0.06), true, Vector3(0, yaw, 0))


## Thùng hàng dựng cảnh, xếp được nhiều tầng.
func _add_stack(props: Kit, at: Vector3, yaw: float, levels: int) -> void:
	for level in levels:
		var color := CARGO_COLORS[_random.randi() % CARGO_COLORS.size()].darkened(_random.randf_range(0.0, 0.15))
		var turn := yaw + _random.randf_range(-3, 3) * level
		var y := level * 2.6
		props.box(Vector3(2.4, 2.56, 6.0), at + Vector3(0, y + 1.28, 0), color, true, Vector3(0, turn, 0))
		for i in 5:
			props.box(Vector3(2.48, 2.3, 0.12), at + Basis(Vector3.UP, deg_to_rad(turn)) * Vector3(0, 0, -2.4 + i * 1.2) + Vector3(0, y + 1.28, 0), color.darkened(0.12), false, Vector3(0, turn, 0))


func _add_raider(weapon: String, ammo: int, at: Vector3, radius: float) -> void:
	var raider: Node3D = _builder._instance("res://scenes/raiders/raider.tscn")
	raider.set("weapon", load("res://resources/items/%s.tres" % weapon))
	raider.set("ammo_dropped", ammo)
	raider.set("patrol_radius", radius)
	raider.set("shirt_color", Color(0.32, 0.27, 0.2))
	raider.position = at + Vector3(0, 0.05, 0)
	raider.rotation.y = _random.randf() * TAU
	_builder._add(_city, raider, "QuarryRaider", _city)


# --- Mỏ đá ---

func _build_quarry_cell(kind: String, cell: Vector2i, center: Vector3, props: Kit) -> void:
	var clearing := 14.0
	match kind:
		"R":
			clearing = 0.0
			_scatter(center, 0.0, 6, 6.0, func(at: Vector3) -> void: _add_boulder(props, at, _random.randf_range(1.6, 3.4), SANDSTONE), 10.5)
			_scatter(center, 0.0, 4, 8.0, func(at: Vector3) -> void: _add_mesa(props, at, _random.randf_range(2.6, 4.0)), 8.5)
			_scatter(center, 0.0, 12, 3.2, func(at: Vector3) -> void:
				if _random.randf() < 0.5:
					_add_boulder(props, at, _random.randf_range(0.5, 1.2), SANDSTONE)
				elif _random.randf() < 0.7:
					_add_cactus(props, at)
				else:
					_add_dead_tree(props, at))
		"P":
			_add_terraces(center, props)
		"T":
			_add_mine(center, props)
		"C":
			_add_crusher(center, props)
		"B":
			_builder._place(_city, "site_office", center + Vector3(-5, 0, -6), 0.0, false)
			_builder._place(_city, "site_office", center + Vector3(6, 0, -6), 0.0, false)
			_add_sandbags(props, Vector3(-4, 0, 6), 4.0, 10)
			_add_sandbags(props, Vector3(6, 0, 7), 4.0, -12)
			_place_prop("military_crate", center + Vector3(0.6, 0, -8.5), 5, "military")
			_place_prop("box", center + Vector3(-10.5, 0, 2.0), 20, "food")
			for entry: Array in [["rifle", 24, Vector3(-4, 0, 3)], ["shotgun", 8, Vector3(5, 0, 2)], ["smg", 25, Vector3(0, 0, 9)], ["pistol", 14, Vector3(10, 0, 4)]]:
				_add_raider(entry[0], entry[1], center + entry[2], 3.0)
		"O":
			_add_spoil(props, Vector3(-6, 0, -5), 4.4, RUST.darkened(0.2))
			_add_spoil(props, Vector3(4.5, 0, -6.5), 3.6, STONE)
			_place_prop("truck", center + Vector3(4.5, 0, 5.0), _random.randf_range(50, 110), "garage")
			_place_prop("box", center + Vector3(-5, 0, 6), 15, "warehouse")
		"S":
			for spot: Vector3 in [Vector3(-7, 0, -6), Vector3(6, 0, -7), Vector3(-6, 0, 6), Vector3(6, 0, 5)]:
				_add_spoil(props, spot, _random.randf_range(3.4, 4.6), GRAVEL.darkened(_random.randf_range(0.0, 0.25)))
	_add_undergrowth(cell, center, clearing, 50, Color(0.55, 0.46, 0.24), 0)
	_add_desert_growth(cell, center, props, kind == "R", 5)
	for i in 0 if kind == "B" else 2:
		_add_spawn(center)


func _add_spoil(props: Kit, at: Vector3, radius: float, color: Color) -> void:
	props.frustum(radius, radius * 0.25, radius * 0.75, at, color, false, 9, Vector3(0, _random.randf() * 40.0, 0))
	_round_shape(props, radius * 0.72, radius * 0.6, at)
	for i in 6:
		var size := _random.randf_range(0.2, 0.5)
		var out := Vector3.FORWARD.rotated(Vector3.UP, _random.randf() * TAU) * radius * _random.randf_range(1.0, 1.2)
		props.box(Vector3(size, size * 0.8, size), at + out + Vector3(0, size * 0.3, 0), color.lightened(0.08), false, Vector3(i * 9, i * 50, 0))


## Dốc phẳng dọc trục Z từ z0 (cao y0) tới z1 (cao y1).
func _add_ramp(props: Kit, x: float, width: float, y0: float, y1: float, z0: float, z1: float, color: Color) -> void:
	var run := absf(z1 - z0)
	var angle := atan2(y1 - y0, run) * signf(z0 - z1)
	var basis := Basis.from_euler(Vector3(angle, 0, 0))
	props.box(Vector3(width, 0.3, Vector2(run, y1 - y0).length() + 0.1), Vector3(x, (y0 + y1) / 2.0, (z0 + z1) / 2.0) + basis * Vector3(0, -0.15, 0), color, true, Vector3(rad_to_deg(angle), 0, 0))


## Hai bậc đá khai thác dở, có dốc cho xe lên.
func _add_terraces(center: Vector3, props: Kit) -> void:
	var rock := STONE.lerp(Builder.ROCK, _random.randf_range(0.2, 0.7))
	var side := 1.0 if _random.randf() < 0.5 else -1.0
	props.box(Vector3(22, 1.6, 18), Vector3(0, 0.8, -3), rock)
	props.box(Vector3(14, 1.8, 9), Vector3(-2.0 * side, 2.5, -6.5), rock.lightened(0.06))
	_add_ramp(props, 6.5 * side, 4.0, 0.0, 1.6, 11.0, 5.9, rock.darkened(0.12))
	_add_ramp(props, -5.0 * side, 3.2, 1.6, 3.4, 3.4, -2.1, rock.darkened(0.12))
	for i in 7:
		_add_boulder(props, Vector3(_random.randf_range(-11, 11), 0, _random.randf_range(8.0, 12.0)) if i < 2 else Vector3(-9.0 * side + _random.randf_range(-1, 1), 1.6, -10.0 + i * 1.6),
				_random.randf_range(0.4, 0.9))
	_place_prop("box", center + Vector3(-2.0 * side, 3.4, -8.0), 20, "warehouse")


## Hầm mỏ xuyên vào đồi: hành lang gỗ chống, cuối hầm có đồ.
func _add_mine(center: Vector3, props: Kit) -> void:
	var rock := Builder.ROCK.darkened(0.1)
	for side: float in [-1.0, 1.0]:
		props.box(Vector3(8.0, 5.0, 18.0), Vector3(side * 5.8, 2.5, -4.0), rock.darkened(0.04 * (side + 1.0)))
		props.box(Vector3(5.0, 3.0, 12.0), Vector3(side * 5.0, 6.0, -5.0), rock.lightened(0.05), false, Vector3(0, side * 9.0, side * 6.0))
		for i in 3:
			_add_boulder(props, Vector3(side * (4.5 + i * 2.6), 0, 6.2 + _random.randf_range(-0.6, 0.6)), _random.randf_range(0.8, 1.6))
	props.box(Vector3(5.0, 3.6, 18.0), Vector3(0, 4.6, -4.0), rock.lightened(0.03))
	props.box(Vector3(4.0, 5.0, 1.0), Vector3(0, 2.5, -12.6), rock.darkened(0.15))
	for i in 5:
		var z := 4.7 - i * 3.6
		for side: float in [-1.0, 1.0]:
			props.box(Vector3(0.22, 2.7, 0.22), Vector3(side * 1.65, 1.35, z), BARK)
		props.box(Vector3(3.6, 0.22, 0.26), Vector3(0, 2.62, z), BARK, false)
	for side: float in [-1.0, 1.0]:
		props.box(Vector3(0.08, 0.08, 20.0), Vector3(side * 0.5, 0.1, 0.5), STEEL.darkened(0.3), false)
	_place_prop("military_crate", center + Vector3(-0.7, 0, -11.4), 0, "guns")
	_place_prop("workbench", center + Vector3(-1.35, 0, -6.2), 90, "garage")
	# Xe goòng lật ngoài cửa hầm.
	props.box(Vector3(1.2, 0.8, 1.7), Vector3(2.6, 0.5, 10.0), RUST, true, Vector3(0, 25, 18))


func _add_crusher(center: Vector3, props: Kit) -> void:
	_pave(props, GRAVEL.darkened(0.15))
	for x: float in [-1.8, 1.8]:
		for z: float in [-1.8, 1.8]:
			props.box(Vector3(0.35, 5.0, 0.35), Vector3(x - 5.0, 2.5, z - 4.0), STEEL.darkened(0.25))
	props.box(Vector3(4.6, 3.0, 4.6), Vector3(-5, 6.0, -4), Color(0.6, 0.46, 0.16), false)
	props.frustum(1.0, 2.0, 1.6, Vector3(-5, 3.0, -4), STEEL.darkened(0.2), false, 8)
	# Băng chuyền chạy chéo từ máy nghiền xuống đống đá.
	props.box(Vector3(12.5, 0.3, 1.3), Vector3(2.4, 3.9, -4), Builder.DARK, false, Vector3(0, 0, -26))
	for i in 3:
		props.box(Vector3(0.2, 4.6 - i * 1.6, 0.2), Vector3(0.0 + i * 3.2, (4.6 - i * 1.6) / 2.0, -4), STEEL.darkened(0.3))
	_add_spoil(props, Vector3(9.0, 0, -4), 3.2, STONE.lightened(0.05))
	_place_prop("truck", center + Vector3(-6, 0, 6.5), 95, "warehouse")
	_place_prop("locker", center + Vector3(-9.6, 0, -4), 90, "garage")


# --- Đầm lầy ---

func _build_swamp_cell(kind: String, cell: Vector2i, center: Vector3, props: Kit) -> void:
	var clearing := 0.0
	match kind:
		"M":
			for i in 3:
				var out := Vector2.from_angle(i * 2.1 + _random.randf()) * _random.randf_range(4.0, 8.0)
				_add_pool(cell, props, out, _random.randf_range(3.0, 5.5))
			if _random.randf() < 0.35:
				_place_prop("box", center + Vector3(0, 0, 0), _random.randf_range(-30, 30), "hunter")
		"V":
			clearing = 11.5
			_builder._place(_city, "hut", center + Vector3(-6.2, 0, -5), 0.0, false)
			_builder._place(_city, "hut", center + Vector3(6.2, 0, -5), 0.0, false)
			_add_pool(cell, props, Vector2(0, 8.5), 4.5)
			props.box(Vector3(13.0, 0.08, 1.5), Vector3(0, 0.12, 1.4), Builder.WOOD.darkened(0.1))
			props.box(Vector3(1.5, 0.08, 6.0), Vector3(0, 0.13, 5.0), Builder.WOOD.darkened(0.1))
			# Giàn phơi cá.
			for x: float in [-1.6, 1.6]:
				props.box(Vector3(0.1, 1.8, 0.1), Vector3(x + 9.5, 0.9, 5.0), BARK)
			props.box(Vector3(3.6, 0.08, 0.08), Vector3(9.5, 1.75, 5.0), BARK, false)
			for i in 6:
				props.box(Vector3(0.12, 0.45, 0.04), Vector3(8.2 + i * 0.5, 1.48, 5.0), Color(0.55, 0.52, 0.46), false)
			_add_rowboat(props, Vector3(-7.0, 0, 5.5), 35.0)
			_place_prop("box", center + Vector3(9.5, 0, 1.6), 10, "food")
		"I":
			clearing = 12.0
			_add_pool(cell, props, Vector2.ZERO, 11.5)
			_add_shipwreck(center, props)
		"D":
			clearing = 12.0
			_add_pool(cell, props, Vector2(0, -2), 10.0)
			props.box(Vector3(1.8, 0.08, 12.0), Vector3(0, 0.14, 5.0), Builder.WOOD)
			props.box(Vector3(6.0, 0.08, 2.4), Vector3(0, 0.14, -2.0), Builder.WOOD.lightened(0.05))
			for i in 5:
				for x: float in [-0.85, 0.85]:
					props.box(Vector3(0.14, 0.8, 0.14), Vector3(x, 0.4, 0.4 + i * 2.4), BARK, false)
			_add_rowboat(props, Vector3(4.6, 0, -4.8), 80.0)
			_place_prop("box", center + Vector3(-2.2, 0.18, -2.2), 0, "hunter")
	_scatter(center, clearing, 16, 3.2, func(at: Vector3) -> void:
		if _random.randf() < 0.45:
			_add_dead_tree(props, at)
		else:
			_add_willow(props, at))
	_add_undergrowth(cell, center, clearing, 210, Color(0.26, 0.36, 0.14), 7)
	_add_flowers(cell, center, clearing, 4)
	for i in 2 if kind == "M" else 3:
		_add_spawn(center)


## Vũng nước nông có lau sậy quanh bờ.
func _add_pool(cell: Vector2i, props: Kit, at: Vector2, radius: float) -> void:
	_patches += 1
	var y := 0.05 + (_patches % 7) * 0.004
	props.frustum(radius + 0.8, radius + 0.7, 0.01, Vector3(at.x, y - 0.012, at.y), MUD.darkened(0.3), false, 12, Vector3(0, _patches * 17.0, 0))
	props.frustum(radius, radius, 0.01, Vector3(at.x, y, at.y), Color(0.16, 0.22, 0.17), false, 12, Vector3(0, _patches * 17.0, 0))
	for i in roundi(radius * 5.0):
		var spot := at + Vector2.from_angle(_random.randf() * TAU) * radius * _random.randf_range(0.85, 1.12)
		if spot.distance_to(CLEAR_CORNER) > 1.5:
			_add_tuft(cell, spot, _random.randf_range(0.9, 1.9), Color(0.36, 0.4, 0.18), 4, 0.03)


## Cây đước: rễ chống xòe ra, tán thấp rủ xuống.
func _add_willow(kit: Kit, at: Vector3) -> void:
	var height := _random.randf_range(3.0, 4.6)
	kit.frustum(0.26, 0.16, height, at, BARK.darkened(0.2), false, 6)
	kit.shapes.append([Vector3(0.42, 4.0, 0.42), at + Vector3(0, 2, 0), Basis()])
	for i in 4:
		kit.box(Vector3(0.09, 1.3, 0.09), at + Basis(Vector3.UP, i * PI / 2.0) * Vector3(0, 0.45, 0.4), BARK.darkened(0.2), false, Vector3(-38, i * 90.0, 0))
	var tint := Color(0.2, 0.29, 0.14).lightened(_random.randf_range(0.0, 0.08))
	kit.frustum(2.3, 0.9, 1.5, at + Vector3(0, height - 0.6, 0), tint, false, 7, Vector3(0, _random.randf() * 50.0, 0))
	kit.frustum(1.3, 0.2, 0.9, at + Vector3(0, height + 0.8, 0), tint.lightened(0.05), false, 7)


func _add_rowboat(props: Kit, at: Vector3, yaw: float) -> void:
	props.box(Vector3(1.3, 0.45, 3.4), at + Vector3(0, 0.3, 0), Builder.WOOD.darkened(0.15), true, Vector3(0, yaw, 0))
	props.box(Vector3(1.0, 0.05, 2.9), at + Vector3(0, 0.53, 0), Builder.DARK, false, Vector3(0, yaw, 0))


func _add_shipwreck(center: Vector3, props: Kit) -> void:
	var hull := Color(0.42, 0.24, 0.18)
	props.box(Vector3(4.0, 1.7, 9.0), Vector3(0, 0.75, -1.0), hull, true, Vector3(0, 24, 0))
	var turn := Basis(Vector3.UP, deg_to_rad(24.0))
	props.box(Vector3(2.8, 1.8, 2.8), turn * Vector3(0, 0.8, 0) + turn * Vector3(0, 0, 4.0), hull.darkened(0.1), true, Vector3(0, 69, 0))
	for side: float in [-1.0, 1.0]:
		props.box(Vector3(0.12, 0.5, 9.0), Vector3(0, 1.8, -1.0) + turn * Vector3(side * 1.95, 0, 0), WHITE.darkened(0.15), false, Vector3(0, 24, 0))
	props.box(Vector3(2.6, 2.0, 2.6), Vector3(0, 2.6, -1.0) + turn * Vector3(0, 0, -2.4), WHITE.darkened(0.1), true, Vector3(0, 24, 0))
	props.box(Vector3(2.64, 0.6, 1.6), Vector3(0, 3.0, -1.0) + turn * Vector3(0, 0, -2.0), Builder.DARK, false, Vector3(0, 24, 0))
	props.box(Vector3(0.14, 5.0, 0.14), Vector3(0, 4.0, -1.0) + turn * Vector3(0, 0, 1.0), BARK, false, Vector3(6, 24, 8))
	_place_prop("safe", center + turn * Vector3(3.6, 0, -1.0), 24.0 + 90.0, "bank")
	_place_prop("box", center + turn * Vector3(-3.6, 0, 1.6), 40, "hunter")


# --- Sân bay ---

func _build_airport_cell(kind: String, cell: Vector2i, center: Vector3, props: Kit) -> void:
	var tufts := 60
	match kind:
		"G":
			tufts = 240
		"J":
			tufts = 200
			_add_light_plane(props, Vector3(0, 0, 0), 40.0, true)
			_builder._scorch(center + Vector3(2, 0, 2), 3.0)
			_place_prop("box", center + Vector3(-5.5, 0, 3), 20, "hunter")
		"B":
			tufts = 200
			_add_radar(center, props)
		"R":
			_add_runway(cell, props)
		"H":
			_builder._place(_city, "hangar", center + Vector3(0, 0, -2), 0.0, false)
			_pave(props, PAVING)
		"A":
			_pave(props, PAVING, Vector2(34, 32))
			_add_airliner(props, Vector3(0, 0, 0), 8.0 if cell.x < -5 else -10.0)
			_place_prop("cargo", center + Vector3(-9.0, 0, 9.0), 70, "home")
			_place_prop("box", center + Vector3(6.5, 0, 9.5), 12, "food")
		"P":
			_pave(props, PAVING, Vector2(34, 32))
			_add_stairs_truck(props, Vector3(-6, 0, -5), 20.0)
			for i in 3:
				props.box(Vector3(1.5, 0.5, 2.4), Vector3(5.0, 0.55, -8.0 + i * 3.0), Color(0.6, 0.46, 0.16), true, Vector3(0, i * 6, 0))
				props.box(Vector3(1.1, 0.5, 1.6), Vector3(5.0, 1.0, -8.0 + i * 3.0), CARGO_COLORS[i].lightened(0.1), false, Vector3(0, i * 14, 0))
			_add_light_plane(props, Vector3(-3, 0, 6), 110.0, false)
			_place_prop("bus", center + Vector3(9.5, 0, 4), 10, "street")
		"F":
			_pave(props, PAVING.darkened(0.1))
			for spot: Vector3 in [Vector3(-6, 0, -6), Vector3(5, 0, -6), Vector3(-6, 0, 5)]:
				_add_tank(props, spot, 3.8, 5.0, WHITE.darkened(0.08))
			_place_prop("truck", center + Vector3(6, 0, 5.5), 15, "garage")
			_place_prop("workbench", center + Vector3(0, 0, -11.5), 0, "garage")
		"K":
			_add_cargo_yard(center, props, "home")
		"T":
			_pave(props, PAVING)
			_builder._place(_city, "terminal", center + Vector3(0, 0, 0), 0.0, false)
		"U":
			_pave(props, PAVING)
			_add_control_tower(center, props)
		"C":
			_add_car_park(center, props)
	_add_undergrowth(cell, center, 0.0 if kind == "G" else 14.0, roundi(tufts * 0.5), Color(0.6, 0.5, 0.26), 0)
	if kind != "R":
		_add_desert_growth(cell, center, props, kind == "G", 11 if kind == "G" else 4)
	for i in 5 if kind == "T" else 2:
		_add_spawn(center)


func _add_runway(cell: Vector2i, props: Kit) -> void:
	props.box(Vector3(34, 0.012, 22), Vector3(0, 0.055, 0), ASPHALT.darkened(0.2), false)
	for i in 3:
		props.box(Vector3(6.0, 0.01, 0.7), Vector3(-11.3 + i * 11.3, 0.068, 0), WHITE, false)
	for z: float in [-10.2, 10.2]:
		props.box(Vector3(34, 0.01, 0.35), Vector3(0, 0.068, z), WHITE, false)
		for x: float in [-11.0, 0.0, 11.0]:
			props.box(Vector3(0.25, 0.3, 0.25), Vector3(x, 0.15, z * 1.12), Color(0.75, 0.6, 0.2), false)
	if cell.x in [-7, -3]:
		for i in 8:
			props.box(Vector3(7.0, 0.01, 1.0), Vector3(0, 0.074, -8.0 + i * 2.3), WHITE, false)
	if cell.x == -5:
		_builder._add_crater(Vector3(cell.x, 0, cell.y) * PITCH + Vector3(4, 0.05, 3), 3.0)


func _add_wing(props: Kit, origin: Vector3, turn: Basis, side: float, at: Vector3, span: float, chord: float, sweep: float, color: Color, solid: bool) -> void:
	props.box(Vector3(span, 0.28, chord), origin + turn * (at + Vector3(side * span / 2.0, 0, 0)), color, solid,
			Vector3(0, rad_to_deg(turn.get_euler().y) - side * sweep, side * 3.0))


## Máy bay chở khách còn nguyên, đỗ trên sân.
func _add_airliner(props: Kit, at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	var stripe := Color(0.2, 0.36, 0.55)
	var y := 3.1
	props.frustum(1.8, 1.8, 17.0, at + turn * Vector3(0, y, -8.0), WHITE, false, 12, Vector3(90, yaw, 0))
	props.frustum(1.8, 0.7, 2.6, at + turn * Vector3(0, y, 9.0), WHITE, false, 12, Vector3(90, yaw, 0))
	props.frustum(1.8, 0.4, 4.4, at + turn * Vector3(0, y, -8.0), WHITE.darkened(0.05), false, 12, Vector3(-90, yaw, 0))
	props.shapes.append([Vector3(3.2, 3.4, 23.0), at + turn * Vector3(0, y, -0.6), turn])
	for side: float in [-1.0, 1.0]:
		props.box(Vector3(0.1, 0.5, 17.0), at + turn * Vector3(side * 1.78, y, 0.5), stripe, false, Vector3(0, yaw, 0))
		for i in 11:
			props.box(Vector3(0.1, 0.36, 0.28), at + turn * Vector3(side * 1.72, y + 0.55, -6.5 + i * 1.3), Builder.DARK, false, Vector3(0, yaw, 0))
		_add_wing(props, at, turn, side, Vector3(side * 1.2, y - 0.9, 0.0), 9.6, 3.0, 18.0, WHITE.darkened(0.12), true)
		_add_wing(props, at, turn, side, Vector3(side * 0.4, y + 0.6, -11.0), 3.6, 1.5, 18.0, WHITE.darkened(0.12), false)
		props.frustum(0.7, 0.55, 2.4, at + turn * Vector3(side * 5.0, y - 1.7, -0.6), STEEL, true, 9, Vector3(90, yaw, 0))
		props.box(Vector3(0.25, 1.5, 0.25), at + turn * Vector3(side * 2.2, 0.9, -1.0), STEEL.darkened(0.3))
		_add_wheel(props, at + turn * Vector3(side * 2.2, 0.45, -1.0), 0.45)
	props.box(Vector3(0.22, 1.5, 0.22), at + turn * Vector3(0, 0.8, 7.5), STEEL.darkened(0.3))
	_add_wheel(props, at + turn * Vector3(0, 0.4, 7.5), 0.4)
	props.box(Vector3(0.22, 4.4, 2.6), at + turn * Vector3(0, y + 3.2, -11.0), stripe, false, Vector3(-22, yaw, 0))
	props.box(Vector3(2.0, 0.5, 0.1), at + turn * Vector3(0, y + 0.75, 10.35), Builder.DARK, false, Vector3(-30, yaw, 0))


## Máy bay cánh quạt một động cơ; bản gãy thì cánh trái rơi xuống đất.
func _add_light_plane(props: Kit, at: Vector3, yaw: float, is_broken: bool) -> void:
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	var paint := Color(0.75, 0.72, 0.62)
	var red := Color(0.6, 0.18, 0.14)
	props.box(Vector3(1.2, 1.2, 3.2), at + turn * Vector3(0, 1.2, 0.8), paint, true, Vector3(0, yaw, 0))
	props.box(Vector3(1.1, 0.7, 1.4), at + turn * Vector3(0, 2.0, 0.5), Builder.GLASS, false, Vector3(0, yaw, 0))
	props.frustum(0.5, 0.18, 3.6, at + turn * Vector3(0, 1.3, -0.6), paint.darkened(0.05), false, 7, Vector3(-90, yaw, 0))
	props.box(Vector3(0.1, 1.3, 0.8), at + turn * Vector3(0, 2.0, -3.9), red, false, Vector3(-15, yaw, 0))
	props.box(Vector3(2.8, 0.08, 0.7), at + turn * Vector3(0, 1.45, -3.8), red, false, Vector3(0, yaw, 0))
	props.box(Vector3(4.6, 0.14, 1.3), at + turn * Vector3(2.6, 2.4, 0.6), paint.darkened(0.08), false, Vector3(0, yaw, 0))
	props.box(Vector3(4.6, 0.14, 1.3), at + turn * (Vector3(-3.4, 0.5, 1.6) if is_broken else Vector3(-2.6, 2.4, 0.6)), paint.darkened(0.08), is_broken,
			Vector3(0, yaw + (30.0 if is_broken else 0.0), 12.0 if is_broken else 0.0))
	props.box(Vector3(2.2, 0.16, 0.06), at + turn * Vector3(0, 1.25, 2.5), Builder.DARK, false, Vector3(0, yaw, 24))
	for x: float in [-0.7, 0.7]:
		_add_wheel(props, at + turn * Vector3(x, 0.32, 0.9), 0.32)


func _add_stairs_truck(props: Kit, at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	props.box(Vector3(1.9, 0.8, 5.0), at + Vector3(0, 0.75, 0), WHITE.darkened(0.1), true, Vector3(0, yaw, 0))
	props.box(Vector3(1.4, 0.2, 5.2), at + turn * Vector3(0, 2.0, -0.2), STEEL, false, Vector3(28, yaw, 0))
	for x: float in [-0.95, 0.95]:
		for z: float in [-1.7, 1.7]:
			_add_wheel(props, at + turn * Vector3(x, 0.42, z), 0.42)


func _add_radar(center: Vector3, props: Kit) -> void:
	props.box(Vector3(5.0, 3.0, 5.0), Vector3(0, 1.5, 0), Builder.CONCRETE)
	props.frustum(0.6, 0.4, 5.0, Vector3(0, 3.0, 0), STEEL, false, 8)
	props.box(Vector3(6.4, 2.6, 0.3), Vector3(0, 9.0, 0.6), Color(0.68, 0.17, 0.13), false, Vector3(-12, 0, 0))
	for i in 5:
		props.box(Vector3(6.4, 0.08, 0.4), Vector3(0, 7.9 + i * 0.55, 0.75), WHITE, false, Vector3(-12, 0, 0))
	_place_prop("locker", center + Vector3(0, 0, 2.85), 0, "garage")
	_place_prop("military_crate", center + Vector3(-4.0, 0, 1.5), 30, "military")


func _add_control_tower(center: Vector3, props: Kit) -> void:
	_add_watchtower(center, props, Builder.CONCRETE, ["locker", "military_crate", "box"], ["police", "military", "food"])
	# Ăng ten cao để nhận ra đài kiểm soát từ xa.
	props.box(Vector3(0.16, 9.0, 0.16), Vector3(-1.6, 13.4, -1.6), Color(0.68, 0.17, 0.13), false)
	props.add_far_frustum(0.12, 0.12, 9.0, Vector3(-1.6, 8.9, -1.6), Color(0.68, 0.17, 0.13), 4)
	props.box(Vector3(1.6, 0.9, 0.2), Vector3(-1.6, 11.0, -1.6), WHITE, false, Vector3(0, 30, 0))


func _add_car_park(center: Vector3, props: Kit) -> void:
	_pave(props, ASPHALT)
	for i in 8:
		for z: float in [-7.0, 7.0]:
			props.box(Vector3(0.12, 0.01, 5.0), Vector3(-11.2 + i * 3.2, 0.068, z), WHITE.darkened(0.1), false)
	for i in 7:
		for z: float in [-7.0, 7.0]:
			if _random.randf() < 0.4:
				_place_prop("car_%d" % (_random.randi() % 3), center + Vector3(-9.6 + i * 3.2, 0, z), _random.randf_range(-7, 7) + (180.0 if z > 0.0 else 0.0), "street")


func _add_cargo_yard(center: Vector3, props: Kit, table: String) -> void:
	_pave(props, PAVING.darkened(0.15))
	for x: float in [-10.0, -3.4, 3.4, 10.0]:
		for z: float in [-8.0, 1.5]:
			var roll := _random.randf()
			if roll < 0.62:
				_add_stack(props, Vector3(x, 0, z), _random.randf_range(-6, 6), 1 + _random.randi() % 3)
	_place_prop("cargo", center + Vector3(-7.0, 0, 9.8), 88, table)
	_place_prop("cargo", center + Vector3(5.0, 0, 9.4), 100, "warehouse")


# --- Khu quân sự ---

func _build_military_cell(kind: String, cell: Vector2i, center: Vector3, props: Kit) -> void:
	var soldiers := 0
	match kind:
		"O":
			_add_sandbags(props, Vector3(-6, 0, -4), 5.0, _random.randf_range(-20, 20))
			_add_sandbags(props, Vector3(6, 0, 5), 5.0, _random.randf_range(60, 120))
			for i in 4:
				_add_tank_trap(props, Vector3(-3.0 + i * 3.0, 0, 9.5))
			_builder._add_crater(center + Vector3(5, 0, -5), _random.randf_range(1.6, 2.6))
			if _random.randf() < 0.5:
				_place_prop("military_crate", center + Vector3(-6, 0, -2.4), 10, "military")
		"G":
			_add_watchtower(center, props, OLIVE.darkened(0.1), ["gun_rack", "military_crate", "box"], ["guns", "military", "food"])
			soldiers = 1
		"K":
			_pave(props, ASPHALT)
			for side: float in [-1.0, 1.0]:
				props.box(Vector3(2.6, 2.6, 2.6), Vector3(side * 6.5, 1.3, 0), Builder.CONCRETE)
				props.box(Vector3(2.64, 0.8, 1.6), Vector3(side * 6.5, 1.7, 0.3), Builder.GLASS, false)
				props.box(Vector3(3.0, 0.2, 3.0), Vector3(side * 6.5, 2.7, 0), OLIVE, false)
				_add_sandbags(props, Vector3(side * 4.6, 0, -7), 4.0, side * 15.0)
				_add_sandbags(props, Vector3(side * 10.0, 0, 6), 4.0, 0)
			props.box(Vector3(5.0, 0.14, 0.14), Vector3(-2.0, 2.4, 0), Color(0.7, 0.2, 0.15), false, Vector3(0, 0, 32))
			_place_prop("tank", center + Vector3(0.5, 0, 9.0), 80, "military")
			_place_prop("locker", center + Vector3(-9.0, 0, 0), 0, "police")
			soldiers = 2
		"B":
			_builder._place(_city, "barracks", center + Vector3(0, 0, -7), 0.0, false)
			_builder._place(_city, "barracks", center + Vector3(0, 0, 7), 180.0, false)
			soldiers = 1
		"T":
			for x: float in [-7.0, 0.0, 7.0]:
				for z: float in [-6.5, 5.0]:
					_add_army_tent(props, Vector3(x, 0, z))
			_place_prop("medical_cabinet", center + Vector3(-7, 0, -8.6), 0, "medical")
			_place_prop("military_crate", center + Vector3(0, 0, -8.4), 0, "military")
			_place_prop("box", center + Vector3(7, 0, 3.4), 15, "food")
			_place_prop("medical_cabinet", center + Vector3(0, 0, 3.0), 0, "medical")
			soldiers = 1
		"M":
			_builder._place(_city, "armory", center + Vector3(0, 0, -3), 0.0, false)
			_add_sandbags(props, Vector3(-6, 0, 6.5), 6.0, 0)
			_add_sandbags(props, Vector3(6, 0, 6.5), 6.0, 0)
			soldiers = 3
		"V":
			_pave(props, PAVING.darkened(0.1))
			_place_prop("tank", center + Vector3(-7, 0, -4), 4, "military")
			_place_prop("truck", center + Vector3(-0.5, 0, -4), -3, "military")
			_place_prop("truck", center + Vector3(6, 0, -4), 5, "warehouse")
			_place_prop("workbench", center + Vector3(-5, 0, 8), 180, "garage")
			_add_tank(props, Vector3(6, 0, 7), 2.0, 3.0, OLIVE)
			soldiers = 1
		"H":
			_pave(props, PAVING)
			props.frustum(8.0, 8.0, 0.01, Vector3(0, 0.062, 0), WHITE.darkened(0.2), false, 20)
			props.frustum(7.4, 7.4, 0.01, Vector3(0, 0.07, 0), PAVING.darkened(0.1), false, 20)
			_add_helicopter(props, 25.0)
			_place_prop("military_crate", center + Vector3(4.6, 0, 2.6), 40, "military")
			_place_prop("medical_cabinet", center + Vector3(-9.5, 0, -7), 45, "medical")
			soldiers = 2
		"L":
			_pave(props, PAVING)
			_builder._place(_city, "lab", center + Vector3(0, 0, -2), 0.0, false)
			soldiers = 2
		"R":
			for i in 5:
				var x := -9.0 + i * 4.5
				props.box(Vector3(0.6, 1.5, 0.08), Vector3(x, 1.05, -9.0), Color(0.75, 0.7, 0.55))
				props.box(Vector3(0.28, 0.28, 0.1), Vector3(x, 1.3, -8.98), Color(0.65, 0.15, 0.12), false)
				props.box(Vector3(1.6, 0.95, 0.5), Vector3(x, 0.475, 7.0), Builder.WOOD)
			props.box(Vector3(25, 2.6, 1.6), Vector3(0, 1.0, -11.6), DIRT.darkened(0.1), true, Vector3(12, 0, 0))
			_place_prop("gun_rack", center + Vector3(-5, 0, 10.5), 180, "guns")
			_place_prop("military_crate", center + Vector3(2, 0, 10.2), -170, "military")
	_add_undergrowth(cell, center, 10.0, 60, Color(0.58, 0.48, 0.26), 0)
	_add_desert_growth(cell, center, props, false, 5)
	for i in soldiers:
		_builder._add_soldier(_city, center + Vector3(_random.randf_range(-3, 3), 0.05, 13.8 + _random.randf() * 2.0))
	for i in 3:
		_add_spawn(center)


func _add_tank_trap(props: Kit, at: Vector3) -> void:
	for angles: Vector3 in [Vector3(45, 0, 30), Vector3(-45, 60, 20), Vector3(10, 120, 50)]:
		props.box(Vector3(0.18, 1.9, 0.18), at + Vector3(0, 0.6, 0), RUST.darkened(0.15), false, angles)
	props.shapes.append([Vector3(1.1, 1.1, 1.1), at + Vector3(0, 0.55, 0), Basis()])


func _add_army_tent(props: Kit, at: Vector3) -> void:
	for side: float in [-1.0, 1.0]:
		props.box(Vector3(2.9, 0.07, 6.0), at + Vector3(side * 1.12, 2.25, 0), OLIVE.lightened(0.04 * (side + 1.0)), true, Vector3(0, 0, -side * 32.0))
		props.box(Vector3(0.07, 1.5, 6.0), at + Vector3(side * 2.3, 0.75, 0), OLIVE.darkened(0.08))
		props.box(Vector3(0.1, 3.0, 0.1), at + Vector3(0, 1.5, side * 2.9), STEEL.darkened(0.3), false)


func _add_helicopter(props: Kit, yaw: float) -> void:
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	props.box(Vector3(2.2, 1.9, 5.0), turn * Vector3(0, 1.7, 0), OLIVE, true, Vector3(0, yaw, 0))
	props.box(Vector3(2.0, 1.1, 1.6), turn * Vector3(0, 1.8, 2.9), Builder.GLASS, true, Vector3(14, yaw, 0))
	props.box(Vector3(2.26, 1.3, 1.8), turn * Vector3(0, 1.8, -0.2), Builder.DARK, false, Vector3(0, yaw, 0))
	props.frustum(0.6, 0.2, 5.4, turn * Vector3(0, 2.1, -2.4), OLIVE.darkened(0.1), true, 7, Vector3(-90, yaw, 0))
	props.box(Vector3(0.14, 1.8, 0.9), turn * Vector3(0, 2.9, -7.6), OLIVE.darkened(0.2), false, Vector3(-20, yaw, 0))
	props.frustum(0.5, 0.3, 0.7, turn * Vector3(0, 2.6, 0), OLIVE.darkened(0.25), false, 8)
	# Một cánh quạt gãy gục.
	for blade: Array in [[35.0, 0.0], [125.0, -3.0], [215.0, -24.0], [305.0, 0.0]]:
		var spin := Basis(Vector3.UP, deg_to_rad(blade[0]))
		props.box(Vector3(5.0, 0.06, 0.35), Vector3(0, 3.35 + blade[1] * 0.04, 0) + spin * Vector3(2.5, 0, 0), Builder.DARK, false, Vector3(0, blade[0], blade[1]))
	for side: float in [-1.0, 1.0]:
		props.box(Vector3(0.12, 0.12, 4.4), turn * Vector3(side * 1.2, 0.12, 0.2), Builder.DARK, false, Vector3(0, yaw, 0))
		for z: float in [-1.2, 1.4]:
			props.box(Vector3(0.1, 0.8, 0.1), turn * Vector3(side * 1.1, 0.5, z), Builder.DARK, false, Vector3(0, yaw, side * 10.0))


# --- Khu công nghiệp ---

func _build_industry_cell(kind: String, cell: Vector2i, center: Vector3, props: Kit) -> void:
	match kind:
		"W":
			_builder._place(_city, "warehouse", center + Vector3(0, 0, -3), 0.0, false)
			_place_prop("cargo", center + Vector3(-6, 0, 10.5), 88, "warehouse")
		"C":
			_add_cargo_yard(center, props, "garage")
		"P":
			_add_substation(center, props)
		"S":
			_pave(props, PAVING.darkened(0.2))
			for x: float in [-7.0, 0.0, 7.0]:
				_add_tank(props, Vector3(x, 0, -6), 2.9, 9.0, STEEL.lightened(0.22))
				props.box(Vector3(0.3, 0.3, 7.0), Vector3(x, 2.4, -0.5), RUST, false)
			for z: float in [2.4, 3.0]:
				props.box(Vector3(22, 0.3, 0.3), Vector3(0, 2.4, z), RUST, false)
			for x: float in [-10.0, -3.4, 3.4, 10.0]:
				props.box(Vector3(0.25, 2.4, 0.9), Vector3(x, 1.2, 2.7), STEEL.darkened(0.3))
			_place_prop("locker", center + Vector3(-8, 0, 8), 170, "garage")
			_place_prop("box", center + Vector3(5, 0, 8.4), 15, "warehouse")
		"F":
			_builder._place(_city, "factory", center + Vector3(0, 0, -2), 0.0, false)
		"T":
			_pave(props, ASPHALT)
			for i in 3:
				_place_prop("truck", center + Vector3(-7.5 + i * 6.5, 0, -5), _random.randf_range(-6, 6), ["warehouse", "garage", "lumber"][i])
			_add_stack(props, Vector3(-5, 0, 7), 90, 1)
			_place_prop("box", center + Vector3(6, 0, 8), 25, "food")
		"E":
			_add_cooling_tower(center, props)
		"Y":
			_add_scrapyard(center, props)
	_add_undergrowth(cell, center, 14.0, 45, Color(0.52, 0.45, 0.25), 0)
	_add_desert_growth(cell, center, props, false, 4)
	for i in 4 if kind in ["F", "W"] else 2:
		_add_spawn(center)


func _add_substation(center: Vector3, props: Kit) -> void:
	_pave(props, GRAVEL)
	for x: float in [-6.5, 0.0, 6.5]:
		props.box(Vector3(2.6, 2.2, 1.8), Vector3(x, 1.2, -5), STEEL.darkened(0.1))
		for i in 3:
			props.frustum(0.16, 0.1, 0.9, Vector3(x - 0.8 + i * 0.8, 2.3, -5), Color(0.5, 0.3, 0.2), false, 6)
		props.box(Vector3(2.9, 1.6, 0.3), Vector3(x, 1.2, -3.9), STEEL.darkened(0.25), false)
	# Cột điện cao thế.
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var from := Vector3(corner.x * 1.6, 0, 5.0 + corner.y * 1.6)
		var to := Vector3(corner.x * 0.25, 17.0, 5.0 + corner.y * 0.25)
		var basis := Basis(Quaternion(Vector3.UP, (to - from).normalized()))
		props.add_frustum(0.12, 0.08, from.distance_to(to), from, STEEL, 4, basis)
		props.add_far_frustum(0.14, 0.12, from.distance_to(to), from, STEEL, 4, basis)
		props.shapes.append([Vector3(0.25, 3.0, 0.25), from + (to - from) * 0.09, Basis()])
	for level in 3:
		var width := 8.0 - level * 1.8
		props.box(Vector3(width, 0.2, 0.2), Vector3(0, 11.5 + level * 2.2, 5), STEEL, false)
		props.add_far_frustum(0.12, 0.12, width, Vector3(-width / 2.0, 11.5 + level * 2.2, 5), STEEL, 4, Basis(Vector3.BACK, -PI / 2.0))
		for side: float in [-1.0, 1.0]:
			props.box(Vector3(0.14, 0.8, 0.14), Vector3(side * width * 0.48, 11.0 + level * 2.2, 5), Color(0.5, 0.3, 0.2), false)
	_place_prop("locker", center + Vector3(-9.5, 0, 6), 90, "garage")


## Tháp làm mát 26 m: mốc định hướng của phía nam.
func _add_cooling_tower(center: Vector3, props: Kit) -> void:
	_pave(props, PAVING.darkened(0.15))
	var concrete := Color(0.66, 0.64, 0.6)
	var at := Vector3(-3, 0, -3)
	var rings: Array[Vector3] = [Vector3(8.6, 6.6, 9.0), Vector3(6.6, 5.4, 8.0), Vector3(5.4, 6.0, 9.0)]
	var y := 0.0
	for i in rings.size():
		props.frustum(rings[i].x, rings[i].y, rings[i].z, at + Vector3(0, y, 0), concrete.darkened(0.03 * i), false, 16)
		y += rings[i].z
	for i in 2:
		props.frustum(5.75 + i * 0.25, 5.85 + i * 0.25, 1.2, at + Vector3(0, 20.0 + i * 3.4, 0), Color(0.62, 0.17, 0.13), false, 16)
	_round_shape(props, 8.2, 6.0, at)
	_round_shape(props, 6.8, 18.0, at)
	_place_prop("workbench", center + Vector3(9.5, 0, -8), -90, "garage")
	_place_prop("cargo", center + Vector3(9.8, 0, 2), 5, "warehouse")
	_place_prop("locker", center + Vector3(-9, 0, 9.5), 150, "medical")


func _add_scrapyard(center: Vector3, props: Kit) -> void:
	props.box(Vector3(26, 0.012, 26), Vector3(0, 0.055, 0), DIRT.darkened(0.25), false)
	for x: float in [-9.0, -3.0, 3.0, 9.0]:
		for z: float in [-8.5, -1.5]:
			var yaw := _random.randf_range(-15, 15)
			for level in 1 + _random.randi() % 3:
				var paint := CARGO_COLORS[_random.randi() % CARGO_COLORS.size()].lerp(RUST, 0.5)
				var turn := yaw + level * 8.0
				props.box(Vector3(1.8, 0.6, 4.1), Vector3(x, 0.4 + level * 1.05, z), paint, false, Vector3(0, turn, 0))
				props.box(Vector3(1.55, 0.45, 2.0), Vector3(x, 0.88 + level * 1.05, z), Builder.DARK, false, Vector3(0, turn, 0))
				props.shapes.append([Vector3(1.8, 1.05, 4.1), Vector3(x, 0.52 + level * 1.05, z), Basis(Vector3.UP, deg_to_rad(turn))])
	_add_spoil(props, Vector3(-7, 0, 7.5), 3.2, RUST)
	_place_prop("car_0", center + Vector3(0.5, 0, 7.5), 70, "garage")
	_place_prop("box", center + Vector3(6.5, 0, 6), 20, "warehouse")
	_place_prop("workbench", center + Vector3(9.5, 0, 9.6), 180, "garage")


# --- Ngoại ô ---

func _build_suburb_cell(kind: String, cell: Vector2i, center: Vector3, props: Kit) -> void:
	match kind:
		"H":
			_add_house_lots(center, props)
		"P":
			_add_playground(center, props)
		"S":
			_builder._place(_city, "school", center + Vector3(0, 0, -3), 0.0, false)
			_place_prop("bus", center + Vector3(0, 0, 10.0), 90, "school")
		"C":
			# Nhà thờ dựng dọc trục X, xoay lại cho cửa hướng ra đường phía nam.
			_builder._place(_city, "church", center + Vector3(0, 0, -2), -90.0, false)
			for row in 3:
				for i in 3:
					var at := Vector3(-11.5 + i * 2.2, 0, -8.0 + row * 3.2)
					props.box(Vector3(0.7, 1.0, 0.18), at + Vector3(0, 0.5, 0), STONE.lightened(0.1), true, Vector3(_random.randf_range(-8, 8), 0, 0))
					props.box(Vector3(0.9, 0.12, 1.7), at + Vector3(0, 0.06, 1.0), DIRT, false)
			_builder._tree(props, Vector3(10, 0, -8))
			_builder._tree(props, Vector3(10.5, 0, 6))
		"K":
			_builder._place(_city, "clinic", center + Vector3(0, 0, -4), 0.0, false)
			_place_prop("car_1", center + Vector3(-6, 0, 7.5), 85, "medical")
			_builder._tree(props, Vector3(9.5, 0, 6))
		"G":
			_add_gas_station(center, props)
		"M":
			_builder._place(_city, "market", center + Vector3(0, 0, -4), 0.0, false)
			for x: float in [-7.0, 0.0, 6.0]:
				_place_prop("car_%d" % (_random.randi() % 3), center + Vector3(x, 0, 9.5), 90 + _random.randf_range(-12, 12), "street")
	_builder._light_pole(props, Vector3(12.6, 0, 12.6))
	_add_undergrowth(cell, center, 5.0 if kind == "P" else 12.5, 170, Color(0.3, 0.44, 0.17), 5)
	_add_flowers(cell, center, 5.0 if kind == "P" else 12.5, 8)
	for i in 2 if kind == "H" else 3:
		_add_spawn(center)


## Hai căn nhà có sân trước, hàng rào trắng, lối đi và đường xe vào.
func _add_house_lots(center: Vector3, props: Kit) -> void:
	for side: float in [-1.0, 1.0]:
		var x := side * 6.8
		_builder._place(_city, "house_%d" % (_random.randi() % 3), center + Vector3(x, 0, -5), 0.0, false)
		props.box(Vector3(1.3, 0.012, 13.0), Vector3(x - 2.0, 0.055, 5.6), PAVING, false)
		props.box(Vector3(2.6, 0.012, 13.0), Vector3(x + 3.2, 0.055, 5.6), PAVING.darkened(0.12), false)
		_picket_fence(props, Vector2(x - 6.0, 10.4), Vector2(x - 3.2, 10.4))
		_picket_fence(props, Vector2(x - 1.0, 10.4), Vector2(x + 1.6, 10.4))
		if _random.randf() < 0.55:
			_place_prop("car_%d" % (_random.randi() % 3), center + Vector3(x + 3.2, 0, 4.0), _random.randf_range(-6, 6), "street")
		if _random.randf() < 0.6:
			_builder._tree(props, Vector3(x - 4.6, 0, 6.0))
		props.box(Vector3(0.12, 1.0, 0.12), Vector3(x - 0.8, 0.5, 11.2), Builder.WOOD)
		props.box(Vector3(0.3, 0.28, 0.5), Vector3(x - 0.8, 1.1, 11.2), CARGO_COLORS[_random.randi() % 5], false)
	if _random.randf() < 0.4:
		_place_prop("box", center + Vector3(0, 0, -7.0), 8, "garage")


func _picket_fence(props: Kit, a: Vector2, b: Vector2) -> void:
	var length := b.x - a.x
	for y: float in [0.35, 0.75]:
		props.box(Vector3(length, 0.08, 0.05), Vector3((a.x + b.x) / 2.0, y, a.y), WHITE, false)
	for i in roundi(length / 0.35) + 1:
		props.box(Vector3(0.14, 0.95, 0.04), Vector3(minf(a.x + i * 0.35, b.x), 0.5, a.y + 0.04), WHITE, false)
	props.shapes.append([Vector3(length, 0.95, 0.12), Vector3((a.x + b.x) / 2.0, 0.475, a.y), Basis()])


func _add_playground(center: Vector3, props: Kit) -> void:
	props.box(Vector3(14, 0.012, 12), Vector3(0, 0.055, 0), Color(0.6, 0.52, 0.36), false)
	# Cầu trượt.
	props.box(Vector3(1.4, 0.12, 1.4), Vector3(-3.5, 1.6, -2.5), Color(0.75, 0.25, 0.2))
	for corner: Vector2 in [Vector2(-0.6, -0.6), Vector2(0.6, -0.6), Vector2(-0.6, 0.6), Vector2(0.6, 0.6)]:
		props.box(Vector3(0.1, 2.4, 0.1), Vector3(-3.5 + corner.x, 1.2, -2.5 + corner.y), Color(0.25, 0.4, 0.6))
	props.box(Vector3(0.7, 0.06, 2.9), Vector3(-3.5, 0.85, -0.65), Color(0.85, 0.7, 0.25), true, Vector3(33, 0, 0))
	# Xích đu và bập bênh.
	props.box(Vector3(3.4, 0.1, 0.1), Vector3(3.5, 2.3, -3), STEEL)
	for x: float in [1.9, 5.1]:
		props.box(Vector3(0.1, 2.3, 0.1), Vector3(x, 1.15, -3), STEEL)
	for x: float in [2.8, 4.2]:
		props.box(Vector3(0.5, 0.06, 0.25), Vector3(x, 0.55, -3), Builder.DARK, false)
		for rope: float in [-0.22, 0.22]:
			props.box(Vector3(0.02, 1.75, 0.02), Vector3(x + rope, 1.42, -3), Builder.DARK, false)
	props.box(Vector3(3.4, 0.1, 0.35), Vector3(2.5, 0.5, 3), Color(0.3, 0.5, 0.3), true, Vector3(0, 0, 12))
	for spot: Vector3 in [Vector3(-10, 0, -9), Vector3(10, 0, -9), Vector3(-10.5, 0, 8), Vector3(9, 0, 9), Vector3(0, 0, -10.5)]:
		_builder._tree(props, spot)
	for x: float in [-4.0, 4.0]:
		props.box(Vector3(1.8, 0.45, 0.5), Vector3(x, 0.225, 7.5), Builder.WOOD)
	_place_prop("box", center + Vector3(-8, 0, 0), 15, "school")


func _add_gas_station(center: Vector3, props: Kit) -> void:
	_pave(props, PAVING.darkened(0.1))
	_builder._place(_city, "grocery", center + Vector3(0, 0, -7.5), 0.0, false)
	var red := Color(0.66, 0.18, 0.13)
	props.box(Vector3(15, 0.5, 7.0), Vector3(0, 4.4, 5.0), WHITE)
	props.box(Vector3(15.1, 0.25, 7.1), Vector3(0, 4.4, 5.0), red, false)
	for x: float in [-5.0, 5.0]:
		props.box(Vector3(0.4, 4.2, 0.4), Vector3(x, 2.1, 5.0), WHITE.darkened(0.15))
		for z: float in [3.4, 6.6]:
			props.box(Vector3(0.8, 1.6, 0.5), Vector3(x, 0.8, z), red)
			props.box(Vector3(0.6, 0.4, 0.54), Vector3(x, 1.2, z), Builder.DARK, false)
	props.box(Vector3(0.3, 7.0, 0.3), Vector3(-11, 3.5, 10), STEEL)
	props.box(Vector3(0.3, 1.8, 2.8), Vector3(-11, 6.6, 10), red, false)
	_place_prop("car_2", center + Vector3(-2.0, 0, 5.0), 3, "garage")
	_place_prop("workbench", center + Vector3(9.0, 0, -8), -90, "garage")


# --- Đồ và nhà dựng một lần ---

func _build_truck() -> void:
	var kit := Kit.new()
	kit.box(Vector3(2.2, 1.7, 1.9), Vector3(0, 1.6, 2.4), OLIVE, false)
	kit.box(Vector3(2.24, 0.7, 1.0), Vector3(0, 2.0, 2.7), Builder.GLASS, false)
	kit.box(Vector3(2.1, 0.9, 1.0), Vector3(0, 1.1, 3.6), OLIVE.darkened(0.08), false)
	kit.box(Vector3(2.3, 0.35, 4.6), Vector3(0, 0.95, -0.9), OLIVE.darkened(0.25), false)
	kit.box(Vector3(2.3, 1.8, 4.4), Vector3(0, 2.0, -0.9), Color(0.42, 0.4, 0.28), false)
	for i in 4:
		kit.box(Vector3(2.36, 1.84, 0.1), Vector3(0, 2.02, -2.8 + i * 1.3), Color(0.36, 0.34, 0.24), false)
	for x: float in [-1.0, 1.0]:
		for z: float in [-2.4, -1.2, 2.9]:
			_add_wheel(kit, Vector3(x, 0.5, z), 0.5)
	kit.leaf([[Vector3(2.1, 1.65, 0.05), Vector3(0, 1.98, -3.14), Color(0.46, 0.44, 0.31)]], Vector3(0, 2.8, -3.14), Vector3(100, 0, 0))
	kit.recess(Vector3(1.95, 1.5, 0.02), Vector3(0, 1.98, -3.115))
	kit.shapes.append([Vector3(2.4, 2.9, 6.4), Vector3(0, 1.45, 0.05), Basis()])
	kit.shapes.append([Vector3(2.1, 1.5, 1.0), Vector3(0, 0.75, 3.6), Basis()])
	_builder._save_container(kit, "truck", "xe tải")


func _build_cargo() -> void:
	var kit := Kit.new()
	var color := Color(0.56, 0.32, 0.16)
	kit.box(Vector3(2.4, 2.56, 6.0), Vector3(0, 1.28, 0), color)
	for i in 5:
		kit.box(Vector3(2.48, 2.3, 0.12), Vector3(0, 1.28, -2.4 + i * 1.2), color.darkened(0.12), false)
	for x: float in [-0.6, 0.6]:
		kit.leaf([[Vector3(1.1, 2.3, 0.06), Vector3(x, 1.28, 3.05), color.lightened(0.1)], [Vector3(0.05, 2.2, 0.06), Vector3(x * 0.4, 1.28, 3.11), WHITE]],
				Vector3(signf(x) * 1.15, 0, 3.05), Vector3(0, 115 * signf(x), 0))
	kit.recess(Vector3(2.2, 2.25, 0.015), Vector3(0, 1.28, 3.008))
	_builder._save_container(kit, "cargo", "thùng hàng")


func _build_large_buildings() -> void:
	var window: Array = Builder.WINDOW
	var kit: Kit = _builder._shell(Vector3(24, 7, 18), Color(0.5, 0.53, 0.56), [[11.9, [14.0, 0.0, 5.6]]], [[4.0, Builder.DOOR]],
			[[8.9, [4.0, 3.6, 5.0]]], [[8.9, [4.0, 3.6, 5.0]]], true, BreakableWalls.Kind.SHEET)
	for x: float in [-9.8, 9.8]:
		for z: float in [-4.0, 4.0]:
			kit.box(Vector3(0.35, 7.0, 0.35), Vector3(x, 3.5, z), STEEL.darkened(0.2))
	_add_light_plane(kit, Vector3(0, 0, 0), 15.0, false)
	_builder._save_building(kit, "hangar", [
		["workbench", -5.0, -8.3, 0, "garage"], ["shelf", 0.0, -8.3, 0, "garage"], ["shelf", 4.0, -8.3, 0, "warehouse"],
		["locker", 11.4, -2.0, -90, "police"], ["box", 9.4, 6.5, 12, "warehouse"], ["box", -9.2, 6.4, -8, "warehouse"],
	])

	kit = _builder._shell(Vector3(26, 6, 16), Color(0.7, 0.72, 0.73), [[12.9, [3.4, 0.0, 2.8]], [6.0, [7.0, 0.6, 4.4]], [20.0, [7.0, 0.6, 4.4]]],
			[[12.9, [3.0, 0.0, 2.8]], [4.0, window], [21.0, window]], [[5.0, window]], [[5.0, window]])
	kit.wall(Vector2(-12.8, -3.0), Vector2(12.8, -3.0), 6.0, Color(0.62, 0.65, 0.68), [[12.8, 3.6, 0.0, 3.0], [4.0, 1.3, 0.0, 2.2], [21.6, 1.3, 0.0, 2.2]])
	for x: float in [-9.0, -5.2, 5.2, 9.0]:
		kit.box(Vector3(2.6, 1.1, 0.7), Vector3(x, 0.55, -0.6), Color(0.2, 0.36, 0.55))
	for row in 2:
		for x: float in [-9.0, -5.0, 5.0, 9.0]:
			kit.box(Vector3(2.8, 0.42, 0.6), Vector3(x, 0.21, 2.8 + row * 2.4), Builder.DARK)
			kit.box(Vector3(2.8, 0.5, 0.1), Vector3(x, 0.65, 2.5 + row * 2.4), Builder.DARK, false)
	kit.box(Vector3(6.0, 1.4, 0.2), Vector3(0, 4.0, -2.8), Builder.DARK, false)
	_builder._save_building(kit, "terminal", [
		["shelf", -11.0, -7.3, 0, "food"], ["fridge", -8.4, -7.4, 0, "food"], ["desk", -5.0, -7.2, 0, "home"],
		["locker", 5.0, -7.4, 0, "police"], ["medical_cabinet", 8.0, -7.5, 0, "medical"], ["desk", 11.8, -5.4, -90, "police"],
		["box", -11.8, 5.6, 10, "home"], ["wardrobe", 12.4, 1.0, -90, "home"], ["box", 2.6, -5.2, -14, "home"],
	])

	kit = _builder._shell(Vector3(24, 7, 16), Color(0.45, 0.36, 0.32), [[6.0, [4.0, 0.0, 4.0]], [17.0, [3.0, 0.0, 2.8]]], [[12.0, Builder.WIDE_DOOR]],
			[[4.0, [3.0, 3.6, 5.2]], [11.0, [3.0, 3.6, 5.2]]], [[4.0, [3.0, 3.6, 5.2]], [11.0, [3.0, 3.6, 5.2]]])
	# Lò nung, máy cán và ống khói sau nhà.
	kit.frustum(2.0, 1.4, 4.4, Vector3(-8.0, 0, -4.0), RUST.darkened(0.3), true, 10)
	for x: float in [0.0, 5.0]:
		kit.box(Vector3(3.0, 1.5, 4.6), Vector3(x, 0.75, 0.6), Color(0.3, 0.4, 0.36))
		kit.frustum(0.5, 0.5, 2.8, Vector3(x - 1.4, 1.9, 0.0), STEEL, false, 9, Vector3(0, 0, -90))
	for x: float in [-9.5, -5.5]:
		kit.frustum(1.0, 0.75, 17.0, Vector3(x, 0, -9.4), Color(0.5, 0.3, 0.24), true, 10)
		kit.frustum(0.86, 0.82, 1.4, Vector3(x, 14.0, -9.4), WHITE, false, 10)
	_builder._save_building(kit, "factory", [
		["workbench", 3.0, -7.2, 0, "garage"], ["shelf", 7.0, -7.3, 0, "warehouse"], ["locker", 11.4, -4.5, -90, "garage"],
		["locker", 11.4, 3.0, -90, "home"], ["box", 9.5, 6.0, 15, "warehouse"], ["box", -10.8, 2.0, -6, "warehouse"], ["wood_pile", -11.0, 5.4, 90, "lumber"],
	])

	kit = _builder._shell(Vector3(22, 3.6, 15), WHITE, [[10.9, Builder.WIDE_DOOR], [3.6, window], [18.2, window]], [[10.9, Builder.DOOR]], [[3.6, window]], [[3.6, window]])
	var panel := Color(0.66, 0.74, 0.74)
	kit.wall(Vector2(-10.8, 0), Vector2(10.8, 0), 3.6, panel, [[4.6, 1.2, 0.0, 2.2], [10.8, 1.6, 0.0, 2.3], [17.0, 1.2, 0.0, 2.2]])
	for x: float in [-3.4, 3.4]:
		kit.wall(Vector2(x, -7.3), Vector2(x, 0), 3.6, panel, [[3.6, 1.2, 0.0, 2.2]])
	for x: float in [-7.4, 7.4]:
		kit.box(Vector3(3.0, 0.9, 1.0), Vector3(x, 0.45, -3.6), WHITE.darkened(0.12))
		for i in 4:
			kit.frustum(0.1, 0.07, 0.3, Vector3(x - 1.0 + i * 0.6, 0.9, -3.6), [Color(0.3, 0.6, 0.4), Color(0.6, 0.3, 0.3), Color(0.3, 0.45, 0.7), Color(0.7, 0.6, 0.25)][i], false, 6)
	# Bể kính nuôi mẫu.
	for x: float in [-1.8, 1.8]:
		kit.frustum(0.6, 0.6, 2.2, Vector3(x, 0.3, -5.4), Color(0.3, 0.55, 0.45), true, 10)
		for y: float in [0.0, 2.5]:
			kit.frustum(0.75, 0.75, 0.3, Vector3(x, y, -5.4), STEEL.darkened(0.3), false, 10)
	kit.box(Vector3(3.4, 1.0, 0.7), Vector3(0, 0.5, 3.2), WHITE.darkened(0.2))
	_builder._save_building(kit, "lab", [
		["medical_cabinet", -9.0, -7.0, 0, "medical"], ["medical_cabinet", -6.0, -7.0, 0, "medical"], ["medical_cabinet", 6.0, -7.0, 0, "medical"],
		["desk", 9.6, -6.8, 0, "school"], ["safe", 10.2, -2.0, -90, "bank"], ["desk", -9.8, 4.8, 90, "school"], ["locker", 10.2, 4.8, -90, "police"],
		["locker", -10.2, -2.0, 90, "medical"],
	])


func _build_small_buildings() -> void:
	var window: Array = Builder.WINDOW
	var kit: Kit = _builder._shell(Vector3(20, 3, 8), OLIVE.lightened(0.12), [[9.9, Builder.WIDE_DOOR], [4.0, window], [16.0, window]], [[4.0, window], [16.0, window]], [], [])
	for x: float in [-8.0, -5.4, 3.6, 6.2]:
		kit.box(Vector3(1.0, 0.45, 2.0), Vector3(x, 0.225, -2.6), Color(0.4, 0.42, 0.36))
		kit.box(Vector3(1.0, 0.1, 2.0), Vector3(x, 1.4, -2.6), Color(0.4, 0.42, 0.36), false)
		for z: float in [-3.5, -1.65]:
			kit.box(Vector3(0.08, 1.8, 0.08), Vector3(x + 0.48, 0.9, z), STEEL, false)
	_builder._save_building(kit, "barracks", [
		["locker", -2.2, -3.6, 0, "home"], ["locker", 0.0, -3.6, 0, "police"], ["military_crate", 8.6, 1.6, -90, "military"],
		["wardrobe", -9.5, 1.6, 90, "home"], ["desk", 5.4, 3.3, 180, "home"],
	])

	kit = _builder._shell(Vector3(14, 3.4, 11), Color(0.44, 0.45, 0.4), [[6.9, Builder.WIDE_DOOR]], [], [], [])
	kit.wall_kind = Kit.SOLID
	kit.wall(Vector2(-6.8, -0.6), Vector2(6.8, -0.6), 3.4, STEEL.darkened(0.15), [[2.6, 1.3, 0.0, 2.2]])
	_builder._save_building(kit, "armory", [
		["gun_rack", -1.6, -5.0, 0, "guns"], ["gun_rack", 1.0, -5.0, 0, "guns"], ["gun_rack", 3.6, -5.0, 0, "guns"],
		["military_crate", 6.2, -2.8, -90, "military"], ["military_crate", 3.0, -1.4, 180, "military"], ["military_crate", 0.6, -1.4, 180, "military"],
		["desk", 4.6, 1.6, 0, "police"], ["locker", -6.5, 2.4, 90, "police"],
	])

	var plaster := Color(0.82, 0.8, 0.74)
	var size := Vector3(16, 5, 9)
	kit = _builder._shell(size, plaster, [[3.0, [1.2, 1.4, 3.6]], [7.0, [1.2, 1.4, 3.6]], [11.0, [1.2, 1.4, 3.6]]], [[3.0, [1.2, 1.4, 3.6]], [7.0, [1.2, 1.4, 3.6]], [11.0, [1.2, 1.4, 3.6]]],
			[], [[4.4, Builder.WIDE_DOOR]], false)
	_add_gable(kit, size, 3.6, Color(0.32, 0.24, 0.24), plaster)
	kit.box(Vector3(2.6, 6.0, 2.6), Vector3(5.6, 9.0, 0), plaster, false)
	kit.frustum(2.1, 0.0, 5.0, Vector3(5.6, 12.0, 0), Color(0.32, 0.24, 0.24), false, 4, Vector3(0, 45, 0))
	kit.box(Vector3(0.14, 1.8, 0.14), Vector3(5.6, 17.6, 0), Color(0.8, 0.68, 0.3), false)
	kit.box(Vector3(0.14, 0.14, 1.0), Vector3(5.6, 17.8, 0), Color(0.8, 0.68, 0.3), false)
	for i in 5:
		for z: float in [-2.4, 2.4]:
			kit.box(Vector3(0.5, 0.45, 2.8), Vector3(-3.0 + i * 1.9, 0.225, z), Builder.WOOD)
			kit.box(Vector3(0.1, 0.9, 2.8), Vector3(-2.75 + i * 1.9, 0.45, z), Builder.WOOD.darkened(0.1), false)
	kit.box(Vector3(1.0, 1.0, 2.4), Vector3(-5.4, 0.5, 0), WHITE)
	_builder._save_building(kit, "church", [["wardrobe", -7.55, 3.2, 90, "home"], ["box", -7.0, -3.4, 5, "food"], ["safe", -7.3, 0.0, 90, "bank"]])

	var boards := Color(0.4, 0.34, 0.26)
	size = Vector3(7, 2.6, 6)
	kit = _builder._shell(size, boards, [[2.2, Builder.DOOR], [5.0, window]], [[3.4, window]], [], [[2.9, window]], false, BreakableWalls.Kind.PARTITION)
	_add_gable(kit, size, 1.6, Color(0.44, 0.38, 0.24), boards)
	kit.box(Vector3(1.2, 0.35, 1.9), Vector3(2.6, 0.175, -1.8), Color(0.4, 0.36, 0.3))
	_builder._save_building(kit, "hut", [["box", -2.7, 0.6, 8, "hunter"], ["counter", -1.8, -2.5, 0, "food"]], [[-1.2, 2.9, 0]])

	kit = _builder._shell(Vector3(9, 2.7, 4.4), Color(0.62, 0.6, 0.52), [[2.4, Builder.DOOR], [6.4, window]], [[4.4, window]], [], [], true, BreakableWalls.Kind.SHEET)
	kit.box(Vector3(1.0, 0.45, 2.0), Vector3(3.6, 0.225, -0.9), Color(0.36, 0.42, 0.52))
	_builder._save_building(kit, "site_office", [["desk", -0.4, -1.65, 0, "garage"], ["locker", -3.4, -1.75, 0, "guns"], ["fridge", 1.6, -1.7, 0, "food"]], [[-2.0, 2.1, 0]])
