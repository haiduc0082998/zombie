extends RefCounted
## Hình các xe hỏng dựng từ mảnh tam giác. Chỉ thêm hình vẽ; va chạm và phần mở được do nơi gọi đặt.
## Alpha của màu là chất liệu của solid.gdshader: 1 nhám, 0.5 kim loại.

const Kit := preload("res://tools/kit.gd")
const TYRE := Color(0.09, 0.09, 0.1)
const RIM := Color(0.5, 0.51, 0.53, 0.5)
const CHROME := Color(0.6, 0.61, 0.63, 0.5)
const GLASS := Color(0.13, 0.19, 0.23, 0.5)
const BLACK := Color(0.1, 0.1, 0.11)
const RUST := Color(0.36, 0.19, 0.11)
const LAMP := Color(0.85, 0.83, 0.74, 0.5)
const RED := Color(0.55, 0.08, 0.06, 0.6)
const AMBER := Color(0.8, 0.42, 0.08, 0.6)


## Mặt cắt ngang của thân xe tại `z`, vát ở gầm và ở vai.
static func section(z: float, half: float, low: float, belt: float, top: float, shoulder := 0.1) -> Array:
	var points := [Vector2(half - 0.12, low), Vector2(half, low + 0.12), Vector2(half, belt), Vector2(half - shoulder, top)]
	var ring := []
	for point: Vector2 in points:
		ring.append(Vector3(point.x, point.y, z))
	points.reverse()
	for point: Vector2 in points:
		ring.append(Vector3(-point.x, point.y, z))
	return ring


## Vòng chữ nhật nằm ngang ở độ cao `y`, từ `back` tới `front` theo trục Z.
static func plan(y: float, half: float, from: float, to: float) -> Array:
	return [Vector3(-half, y, from), Vector3(half, y, from), Vector3(half, y, to), Vector3(-half, y, to)]


## Bánh xe trục X, `x` là mép ngoài. Lốp vát cạnh, mâm năm chấu và hốc bánh tối phía sau.
static func wheel(kit: Kit, x: float, z: float, radius: float, width := 0.24, arch := 0.09, rim := RIM) -> void:
	var side := signf(x)
	const SIDES := 14
	var middle := Vector3(x - side * width, radius, z)
	# Các vòng từ trong ra ngoài: [bán kính, lùi vào so với mép ngoài, màu của dải nối tới vòng sau].
	var rings := [[radius, width, TYRE], [radius, width * 0.2, TYRE.lightened(0.04)], [radius * 0.86, 0.0, TYRE], [radius * 0.6, -0.002, rim],
			[radius * 0.52, -0.015, rim.darkened(0.12)], [radius * 0.15, -0.03, rim.darkened(0.3)], [0.0, -0.04, rim]]
	var at := func(ring: Array, step: int) -> Vector3:
		var turn := step * TAU / SIDES
		return Vector3(x - side * ring[1], radius + cos(turn) * ring[0], z + sin(turn) * ring[0])
	for i in rings.size() - 1:
		for step in SIDES:
			kit.add_facet(at.call(rings[i], step), at.call(rings[i], step + 1), at.call(rings[i + 1], step + 1), middle, rings[i][2])
			kit.add_facet(at.call(rings[i], step), at.call(rings[i + 1], step + 1), at.call(rings[i + 1], step), middle, rings[i][2])
	for step in range(1, SIDES - 1):
		kit.add_facet(at.call(rings[0], 0), at.call(rings[0], step), at.call(rings[0], step + 1), Vector3(x, radius, z), TYRE)
	if arch > 0.0:
		# Hốc bánh: vành tối nhô nhẹ khỏi hông xe.
		var hollow := [[radius + arch, 0.11, BLACK], [radius + arch, 0.015, BLACK], [radius * 0.84, 0.015, BLACK]]
		for i in 2:
			for step in SIDES:
				kit.add_facet(at.call(hollow[i], step), at.call(hollow[i], step + 1), at.call(hollow[i + 1], step + 1), middle, BLACK)
				kit.add_facet(at.call(hollow[i], step), at.call(hollow[i + 1], step + 1), at.call(hollow[i + 1], step), middle, BLACK)
	var only_out: Array[Vector3] = [Vector3(-side, 0, 0), Vector3.UP, Vector3.DOWN, Vector3.FORWARD, Vector3.BACK]
	for i in 5:
		var turn := Vector2.UP.rotated(i * TAU / 5.0 + z)
		kit.add_box(Vector3(0.012, radius * 0.16, radius * 0.16), Vector3(x + side * 0.02, radius + turn.y * radius * 0.36, z + turn.x * radius * 0.36), BLACK, Basis.IDENTITY, only_out)


## Mảng gỉ hình đa giác méo ở hông xe.
static func rust(kit: Kit, x: float, y: float, z: float, size: float) -> void:
	var points := []
	for i in 7:
		var turn := Vector2.RIGHT.rotated(i * TAU / 7.0) * size * (0.6 + 0.4 * fposmod(sin(i * 12.9 + z * 7.0) * 43.7, 1.0))
		points.append(Vector3(x, y + turn.y * 0.6, z + turn.x))
	kit.add_sheet(points, RUST)


## Vết nứt hình sao trên kính; `across` và `up` là hai hướng nằm trên mặt kính.
static func crack(kit: Kit, at: Vector3, across: Vector3, up: Vector3, size: float) -> void:
	for i in 7:
		var turn := i * TAU / 7.0 + 0.3
		var tip := at + (across * cos(turn) + up * sin(turn)) * size * (0.55 + 0.45 * fposmod(i * 0.62, 1.0))
		var side := (across * -sin(turn) + up * cos(turn)) * 0.012
		kit.add_sheet([at - side, at + side, tip], Color(0.72, 0.76, 0.78))


## style: 0 sedan, 1 hatchback, 2 xe gia đình đuôi dài. Mũi xe hướng -Z.
static func car(kit: Kit, paint: Color, style: int) -> void:
	paint.a = 0.7
	kit.hull([section(-2.1, 0.7, 0.36, 0.6, 0.68), section(-1.98, 0.83, 0.26, 0.72, 0.84), section(-0.8, 0.875, 0.24, 0.78, 0.875),
			section(1.3, 0.875, 0.24, 0.8, 0.9), section(1.96, 0.84, 0.28, 0.8, 0.89), section(2.09, 0.72, 0.38, 0.68, 0.78)], paint)
	# Khoang kính thuôn lên mái.
	var back: float = [1.42, 1.86, 1.98][style]
	var roof_back: float = [0.86, 1.4, 1.78][style]
	var roof_front: float = [-0.12, -0.2, -0.28][style]
	var roof: float = [1.37, 1.4, 1.45][style]
	kit.hull([plan(0.87, 0.77, -0.86, back), plan(roof, 0.61, roof_front, roof_back)], GLASS)
	kit.hull([plan(roof - 0.02, 0.635, roof_front - 0.05, roof_back + 0.05), plan(roof + 0.03, 0.62, roof_front, roof_back), plan(roof + 0.06, 0.5, roof_front + 0.12, roof_back - 0.12)], paint.darkened(0.08))
	for side: float in [-1.0, 1.0]:
		var low := Vector3(side * 0.775, 0.88, 0)
		var high := Vector3(side * 0.62, roof, 0)
		kit.beam(low + Vector3(0, 0, -0.86), high + Vector3(0, 0, roof_front), 0.07, paint.darkened(0.08))
		kit.beam(low + Vector3(0, 0, back), high + Vector3(0, 0, roof_back), 0.09, paint.darkened(0.08))
		kit.beam(low + Vector3(0, 0, 0.32), high + Vector3(0, 0, 0.3), 0.07, BLACK)
		if style > 0:
			kit.beam(low + Vector3(0, 0, 1.2), high + Vector3(0, 0, 1.05), 0.08, paint.darkened(0.08))
		# Khe cửa, tay nắm, nẹp hông, gương.
		for z: float in [-0.72, 0.32, 1.16]:
			kit.box(Vector3(0.012, 0.5, 0.018), Vector3(side * 0.874, 0.55, z), BLACK, false)
		for z: float in [0.18, 1.02]:
			kit.box(Vector3(0.03, 0.03, 0.14), Vector3(side * 0.882, 0.71, z), CHROME, false)
		kit.box(Vector3(0.02, 0.05, 1.75), Vector3(side * 0.878, 0.47, 0.0), BLACK, false)
		kit.hull([plan(0.88, 0.02, -0.74, -0.66), plan(0.94, 0.05, -0.8, -0.66), plan(1.05, 0.045, -0.79, -0.68)].map(func(ring: Array) -> Array:
			return ring.map(func(point: Vector3) -> Vector3: return point + Vector3(side * 0.88, 0, 0))), paint.darkened(0.15))
		wheel(kit, side * 0.9, -1.3, 0.32)
		wheel(kit, side * 0.9, 1.3, 0.32)
		# Đèn trước, xi nhan, đèn hậu.
		kit.hull([section(-2.075, 0.17, 0.58, 0.68, 0.73, 0.04), section(-2.0, 0.19, 0.55, 0.69, 0.78, 0.04)].map(_moved.bind(Vector3(side * 0.56, 0, -0.045))), LAMP)
		kit.box(Vector3(0.05, 0.1, 0.12), Vector3(side * 0.8, 0.65, -2.02), AMBER, false)
		kit.box(Vector3(0.24, 0.14, 0.05), Vector3(side * 0.56, 0.66, 2.085), RED, false)
		kit.box(Vector3(0.08, 0.14, 0.055), Vector3(side * 0.4, 0.66, 2.082), AMBER, false)
	for i in 4:
		kit.box(Vector3(0.62, 0.02, 0.03), Vector3(0, 0.54 + i * 0.045, -2.1), CHROME if i % 3 == 0 else BLACK, false)
	# Cản trước sau và biển số.
	kit.hull([section(-2.17, 0.72, 0.3, 0.42, 0.47, 0.03), section(-2.0, 0.87, 0.28, 0.42, 0.48, 0.03)], BLACK)
	kit.hull([section(2.0, 0.87, 0.3, 0.44, 0.5, 0.03), section(2.16, 0.74, 0.32, 0.44, 0.49, 0.03)], BLACK)
	for z: float in [-2.18, 2.17]:
		kit.box(Vector3(0.4, 0.1, 0.02), Vector3(0, 0.4, z), Color(0.8, 0.8, 0.75), false)
	for x: float in [-0.3, 0.25]:
		kit.beam(Vector3(x - 0.2, 0.92, -0.86), Vector3(x + 0.25, 1.03, -0.68), 0.018, BLACK)
	crack(kit, Vector3(0.26, 1.12, lerpf(-0.86, roof_front, 0.25 / (roof - 0.87)) - 0.012), Vector3.RIGHT, Vector3(0, roof - 0.87, roof_front + 0.86).normalized(), 0.26)
	rust(kit, 0.8765, 0.42, 0.75, 0.2)
	rust(kit, -0.8765, 0.4, -0.25, 0.26)
	rust(kit, -0.8765, 0.66, 1.62, 0.13)


static func _moved(ring: Array, by: Vector3) -> Array:
	return ring.map(func(point: Vector3) -> Vector3: return point + by)


## Xe buýt, đầu xe hướng +Z.
static func bus(kit: Kit, paint: Color) -> void:
	paint.a = 0.75
	kit.hull([section(-4.5, 1.12, 0.5, 1.38, 1.45, 0.04), section(-4.36, 1.25, 0.4, 1.42, 1.48, 0.03), section(4.3, 1.25, 0.4, 1.42, 1.48, 0.03), section(4.5, 1.1, 0.48, 1.36, 1.45, 0.04)], paint)
	kit.hull([plan(1.45, 1.2, -4.4, 4.42), plan(2.5, 1.17, -4.36, 4.26)], GLASS)
	kit.hull([section(-4.42, 1.05, 2.36, 2.56, 2.68, 0.25), section(-4.25, 1.25, 2.3, 2.52, 2.76, 0.32), section(4.2, 1.25, 2.3, 2.52, 2.76, 0.32), section(4.44, 1.08, 2.36, 2.56, 2.68, 0.25)], paint.lightened(0.12))
	for side: float in [-1.0, 1.0]:
		for i in 7:
			kit.box(Vector3(0.08, 0.98, 0.13), Vector3(side * 1.195, 1.94, -4.28 + i * 1.42), paint.darkened(0.12), false)
		kit.box(Vector3(0.02, 0.12, 8.5), Vector3(side * 1.255, 1.12, 0), Color(0.75, 0.72, 0.62), false)
		kit.box(Vector3(0.02, 0.05, 8.5), Vector3(side * 1.255, 0.95, 0), Color(0.35, 0.12, 0.1), false)
		wheel(kit, side * 1.27, -2.9, 0.48, 0.32, 0.12)
		wheel(kit, side * 1.27, 2.9, 0.48, 0.32, 0.12)
		kit.frustum(0.15, 0.12, 0.05, Vector3(side * 0.85, 0.86, 4.47), LAMP, false, 10, Vector3(90, 0, 0))
		kit.box(Vector3(0.16, 0.09, 0.05), Vector3(side * 0.85, 1.12, 4.49), AMBER, false)
		kit.box(Vector3(0.2, 0.3, 0.05), Vector3(side * 0.92, 1.05, -4.5), RED, false)
		kit.beam(Vector3(side * 1.18, 2.35, 4.35), Vector3(side * 1.4, 2.2, 4.62), 0.04, BLACK)
		kit.box(Vector3(0.05, 0.4, 0.22), Vector3(side * 1.42, 1.98, 4.62), BLACK, false)
		kit.beam(Vector3(side * 0.7, 1.5, 4.46), Vector3(side * 0.2, 2.1, 4.35), 0.03, BLACK)
		rust(kit, side * 1.2515, 0.68, side * 1.2, 0.4)
	kit.box(Vector3(0.09, 1.0, 0.08), Vector3(0, 1.96, 4.37), paint.darkened(0.12), false)
	for z: float in [-4.5, 4.5]:
		kit.hull([section(z - 0.08, 1.18, 0.38, 0.56, 0.62, 0.04), section(z + 0.08, 1.18, 0.38, 0.56, 0.62, 0.04)], BLACK)
	kit.box(Vector3(1.6, 0.28, 0.06), Vector3(0, 2.52, 4.42), Color(0.12, 0.12, 0.12), false)
	kit.box(Vector3(1.3, 0.14, 0.07), Vector3(0, 2.52, 4.425), Color(0.85, 0.6, 0.2), false)
	for i in 6:
		kit.box(Vector3(1.3, 0.03, 0.04), Vector3(0, 0.75 + i * 0.09, -4.51), BLACK, false)
	for z: float in [-2.0, 1.6]:
		kit.hull([plan(2.76, 0.5, z - 0.6, z + 0.6), plan(2.92, 0.42, z - 0.5, z + 0.5)], Color(0.6, 0.58, 0.52))
	crack(kit, Vector3(-0.55, 2.0, 4.36), Vector3.RIGHT, Vector3.UP, 0.4)


## Xe tải quân sự phủ bạt, đầu xe hướng +Z.
static func truck(kit: Kit, paint: Color) -> void:
	paint.a = 0.8
	var canvas := Color(0.42, 0.4, 0.28)
	kit.hull([plan(0.8, 1.1, 1.45, 3.35), plan(1.72, 1.1, 1.45, 3.35)], paint)
	kit.hull([plan(1.72, 1.07, 1.5, 3.3), plan(2.34, 0.98, 1.52, 2.98)], GLASS)
	kit.hull([plan(2.32, 1.04, 1.45, 3.08), plan(2.4, 1.03, 1.46, 3.04), plan(2.48, 0.85, 1.6, 2.85)], paint.darkened(0.06))
	kit.hull([section(3.3, 0.86, 0.72, 1.42, 1.6, 0.2), section(4.0, 0.76, 0.76, 1.34, 1.48, 0.2), section(4.1, 0.68, 0.82, 1.28, 1.4, 0.16)], paint.lightened(0.03))
	for i in 8:
		kit.box(Vector3(0.045, 0.42, 0.03), Vector3(-0.35 + i * 0.1, 1.08, 4.11), BLACK, false)
	kit.box(Vector3(0.6, 1.0, 4.6), Vector3(0, 0.72, -0.9), BLACK, false)
	kit.box(Vector3(2.3, 0.14, 4.6), Vector3(0, 1.05, -0.9), paint.darkened(0.25), false)
	for side: float in [-1.0, 1.0]:
		kit.beam(Vector3(side * 1.07, 1.72, 3.3), Vector3(side * 0.98, 2.34, 2.98), 0.08, paint)
		kit.beam(Vector3(side * 1.07, 1.72, 1.5), Vector3(side * 0.98, 2.34, 1.52), 0.1, paint)
		kit.box(Vector3(0.012, 1.2, 0.02), Vector3(side * 1.105, 1.35, 1.62), BLACK, false)
		kit.box(Vector3(0.04, 0.04, 0.18), Vector3(side * 1.115, 1.5, 1.8), BLACK, false)
		# Chắn bùn hình thang, đèn, gương, bậc lên.
		kit.hull([plan(0.72, 0.17, 2.3, 2.42), plan(1.06, 0.17, 2.5, 2.62), plan(1.12, 0.17, 3.2, 3.3), plan(1.02, 0.17, 3.5, 3.6)].map(_moved.bind(Vector3(side * 1.0, 0, 0))), paint.darkened(0.1))
		kit.frustum(0.12, 0.1, 0.07, Vector3(side * 0.86, 1.12, 3.98), LAMP, false, 9, Vector3(90, 0, 0))
		kit.box(Vector3(0.28, 0.05, 0.4), Vector3(side * 0.95, 0.62, 1.95), BLACK, false)
		kit.beam(Vector3(side * 1.06, 1.9, 3.15), Vector3(side * 1.3, 2.0, 3.25), 0.03, BLACK)
		kit.box(Vector3(0.04, 0.36, 0.2), Vector3(side * 1.31, 1.95, 3.25), BLACK, false)
		for z: float in [-2.4, -1.2, 2.9]:
			wheel(kit, side * 1.18, z, 0.5, 0.34, 0.0, paint.darkened(0.3))
		kit.box(Vector3(0.05, 0.42, 4.5), Vector3(side * 1.16, 1.32, -0.9), paint.darkened(0.08), false)
		for i in 5:
			kit.box(Vector3(0.07, 0.46, 0.07), Vector3(side * 1.165, 1.32, -3.0 + i * 1.05), paint.darkened(0.25), false)
		kit.box(Vector3(0.16, 0.12, 0.04), Vector3(side * 0.95, 0.92, -3.2), RED, false)
	# Mui bạt võng giữa các khung.
	var rings := []
	for i in 9:
		var sag := 0.0 if i % 2 == 0 else 0.07
		var z := -3.1 + i * 0.55
		var ring := []
		for point: Vector2 in [Vector2(-1.13, 1.45), Vector2(-1.13 + sag, 2.45), Vector2(-0.82, 2.84 - sag), Vector2(-0.3, 2.98 - sag),
				Vector2(0.3, 2.98 - sag), Vector2(0.82, 2.84 - sag), Vector2(1.13 - sag, 2.45), Vector2(1.13, 1.45)]:
			ring.append(Vector3(point.x, point.y, z))
		rings.append(ring)
	kit.hull(rings, canvas)
	kit.box(Vector3(2.1, 0.18, 0.12), Vector3(0, 0.72, 4.16), BLACK, false)
	kit.box(Vector3(0.012, 0.4, 0.4), Vector3(1.112, 1.3, 2.3), Color(0.8, 0.79, 0.72), false, Vector3(45, 0, 0))
	rust(kit, -1.107, 1.0, 2.2, 0.22)


## Xe tăng cháy, nòng hướng -Z.
static func tank(kit: Kit, paint: Color) -> void:
	var hull_ring := func(z: float, low: float, top: float) -> Array: return section(z, 1.16, low, (low + top) / 2.0, top, 0.05)
	kit.hull([hull_ring.call(-3.35, 0.72, 0.98), hull_ring.call(-2.5, 0.42, 1.34), hull_ring.call(2.7, 0.42, 1.36), hull_ring.call(3.15, 0.62, 1.2)], paint)
	for side: float in [-1.0, 1.0]:
		var rings := []
		for x: float in [1.16, 1.74]:
			var ring := []
			for point: Vector2 in [Vector2(-2.7, 0.0), Vector2(2.6, 0.0), Vector2(3.15, 0.4), Vector2(3.2, 0.75), Vector2(2.9, 0.98), Vector2(-2.95, 0.98), Vector2(-3.25, 0.78), Vector2(-3.2, 0.45)]:
				ring.append(Vector3(side * x, point.y, point.x))
			rings.append(ring)
		kit.hull(rings, BLACK)
		for i in 26:
			for y: float in [0.0, 0.98]:
				kit.box(Vector3(0.6, 0.035, 0.09), Vector3(side * 1.45, y + 0.012, -2.65 + i * 0.21), Color(0.2, 0.19, 0.18), false)
		for i in 6:
			wheel(kit, side * 1.78, -2.3 + i * 0.92, 0.34, 0.12, 0.0, paint.darkened(0.3))
		for z: float in [-2.92, 2.88]:
			kit.frustum(0.26, 0.22, 0.08, Vector3(side * 1.72, 0.62, z), paint.darkened(0.35), false, 9, Vector3(0, 0, -90 * side))
		kit.hull([plan(1.02, 0.36, -3.3, 3.2), plan(1.1, 0.35, -3.1, 3.05)].map(_moved.bind(Vector3(side * 1.45, 0, 0))), paint.darkened(0.12))
		for i in 3:
			kit.box(Vector3(0.5, 0.26, 0.8), Vector3(side * 1.45, 1.23, 0.2 + i * 1.0), paint.darkened(0.05 + 0.05 * i), false)
	# Tháp pháo sáu cạnh vát, xoay lệch 14 độ.
	var turn := Basis(Vector3.UP, deg_to_rad(14.0))
	var turret := []
	for level: Array in [[1.34, 1.0, 1.25], [1.68, 1.12, 1.42], [2.08, 0.82, 1.02], [2.12, 0.74, 0.94]]:
		var ring := []
		for point: Vector2 in [Vector2(-0.45, -1.0), Vector2(0.45, -1.0), Vector2(1.0, -0.35), Vector2(0.95, 0.75), Vector2(0.55, 1.0), Vector2(-0.55, 1.0), Vector2(-0.95, 0.75), Vector2(-1.0, -0.35)]:
			ring.append(Vector3(0.05, level[0], 0.4) + turn * Vector3(point.x * level[1], 0, point.y * level[2]))
		turret.append(ring)
	kit.hull(turret, paint.lightened(0.05))
	var aim := Vector3(-94, 14, 0)
	var root := Vector3(0.05, 1.72, 0.4) + turn * Vector3(0, 0, -1.2)
	var ahead := Basis.from_euler(aim * PI / 180.0) * Vector3.UP
	kit.frustum(0.26, 0.17, 0.6, root, paint.darkened(0.15), false, 9, aim)
	kit.frustum(0.11, 0.085, 3.9, root + ahead * 0.4, paint.darkened(0.12), false, 10, aim)
	kit.frustum(0.15, 0.15, 0.55, root + ahead * 2.1, paint.darkened(0.2), false, 10, aim)
	kit.frustum(0.12, 0.13, 0.4, root + ahead * 4.0, BLACK, false, 10, aim)
	kit.frustum(0.46, 0.42, 0.1, Vector3(0.45, 2.09, 0.8), paint.darkened(0.3), false, 12)
	kit.beam(Vector3(-0.6, 2.1, 1.2), Vector3(-0.75, 3.3, 1.45), 0.025, BLACK)
	for i in 6:
		kit.box(Vector3(1.7, 0.04, 0.08), Vector3(0, 1.38, 1.95 + i * 0.13), BLACK, false)
	for side: float in [-1.0, 1.0]:
		kit.frustum(0.1, 0.09, 0.08, Vector3(side * 0.85, 1.12, -3.0), LAMP, false, 8, Vector3(-90, 0, 0))
		kit.frustum(0.17, 0.17, 1.1, Vector3(side * 0.85 + 0.55, 1.18, 3.2), paint.darkened(0.2), false, 9, Vector3(0, 0, 90))
	for spot: Vector3 in [Vector3(0.2, 1.345, -1.9), Vector3(-0.5, 1.365, 1.6)]:
		kit.frustum(0.5, 0.42, 0.015, spot, Color(0.09, 0.08, 0.075), false, 9)


## Máy kéo, mũi hướng +Z.
static func tractor(kit: Kit, paint: Color) -> void:
	paint.a = 0.75
	kit.hull([section(0.2, 0.45, 0.72, 1.28, 1.45, 0.05), section(1.75, 0.42, 0.74, 1.26, 1.45, 0.06), section(1.98, 0.36, 0.8, 1.2, 1.36, 0.08)], paint)
	for i in 6:
		kit.box(Vector3(0.5, 0.03, 0.03), Vector3(0, 0.88 + i * 0.075, 1.985), BLACK, false)
	kit.box(Vector3(0.7, 0.4, 1.9), Vector3(0, 0.8, -0.5), BLACK, false)
	kit.hull([plan(0.98, 0.55, -1.35, 0.2), plan(1.12, 0.5, -1.3, 0.15)], paint.darkened(0.2))
	kit.hull([plan(1.22, 0.24, -0.95, -0.45), plan(1.34, 0.28, -1.0, -0.42)], BLACK)
	kit.box(Vector3(0.54, 0.5, 0.1), Vector3(0, 1.58, -1.02), BLACK, false, Vector3(-10, 0, 0))
	kit.beam(Vector3(0, 1.2, 0.15), Vector3(0, 1.62, -0.12), 0.05, BLACK)
	kit.frustum(0.2, 0.2, 0.035, Vector3(0, 1.62, -0.13), BLACK, false, 12, Vector3(-32, 0, 0))
	for side: float in [-1.0, 1.0]:
		for z: float in [-1.35, 0.1]:
			kit.beam(Vector3(side * 0.62, 1.1, z), Vector3(side * 0.6, 2.5, z * 0.94), 0.06, BLACK)
		wheel(kit, side * 1.13, -0.8, 0.8, 0.4, 0.0, Color(0.72, 0.56, 0.16))
		wheel(kit, side * 0.88, 1.55, 0.45, 0.26, 0.0, Color(0.72, 0.56, 0.16))
		# Gai lốp chữ V của bánh lớn.
		for i in 18:
			var turn := i * TAU / 18.0
			kit.box(Vector3(0.36, 0.06, 0.08), Vector3(side * 0.93, 0.8 + cos(turn) * 0.8, -0.8 + sin(turn) * 0.8), TYRE.lightened(0.05), false, Vector3(rad_to_deg(turn), 0, 0))
		var fender := []
		for i in 5:
			var turn := deg_to_rad(-55.0 + i * 32.0)
			var out := Vector3(0, cos(turn), sin(turn))
			fender.append([Vector3(side * 0.72, 0.8, -0.8) + out * 0.9, Vector3(side * 1.14, 0.8, -0.8) + out * 0.9, Vector3(side * 1.14, 0.8, -0.8) + out * 0.95, Vector3(side * 0.72, 0.8, -0.8) + out * 0.95])
		kit.hull(fender, paint.darkened(0.06))
		kit.frustum(0.09, 0.08, 0.07, Vector3(side * 0.28, 1.18, 1.96), LAMP, false, 8, Vector3(90, 0, 0))
	kit.hull([plan(2.48, 0.78, -1.5, 0.22), plan(2.56, 0.74, -1.44, 0.16)], paint.darkened(0.1))
	kit.box(Vector3(1.6, 0.1, 0.14), Vector3(0, 0.45, 1.55), BLACK, false)
	kit.frustum(0.055, 0.055, 0.8, Vector3(0.3, 1.4, 1.3), BLACK, false, 8)
	kit.frustum(0.08, 0.08, 0.35, Vector3(0.3, 1.7, 1.3), RUST, false, 8)


## Thùng hàng: thêm sóng tôn, đà góc và khóa vào hộp sẵn có. Cửa ở +Z.
static func cargo(kit: Kit, paint: Color) -> void:
	for side: float in [-1.0, 1.0]:
		for i in 20:
			var z := -2.75 + i * 0.29
			kit.add_hull([[Vector3(side * 1.2, 0.2, z - 0.1), Vector3(side * 1.25, 0.2, z - 0.05), Vector3(side * 1.25, 0.2, z + 0.05), Vector3(side * 1.2, 0.2, z + 0.1)],
					[Vector3(side * 1.2, 2.36, z - 0.1), Vector3(side * 1.25, 2.36, z - 0.05), Vector3(side * 1.25, 2.36, z + 0.05), Vector3(side * 1.2, 2.36, z + 0.1)]], paint.darkened(0.06))
		for y: float in [0.09, 2.47]:
			kit.box(Vector3(0.14, 0.18, 6.1), Vector3(side * 1.2, y, 0), paint.darkened(0.25), false)
		for z: float in [-3.0, 3.0]:
			kit.box(Vector3(0.16, 2.56, 0.16), Vector3(side * 1.19, 1.28, z), paint.darkened(0.25), false)
			for y: float in [0.08, 2.5]:
				kit.box(Vector3(0.24, 0.18, 0.24), Vector3(side * 1.17, y, z), Color(0.3, 0.3, 0.31, 0.5), false)
		rust(kit, side * 1.2515, 0.7, side * 1.3, 0.5)
	for i in 8:
		kit.box(Vector3(0.12, 2.2, 0.05), Vector3(-0.98 + i * 0.28, 1.28, -3.01), paint.darkened(0.08), false)


## Xe jeep lái được, mũi hướng -Z. Bánh là mesh riêng vì phải quay.
static func jeep(kit: Kit) -> void:
	var paint := Color(0.29, 0.34, 0.21, 0.8)
	var dark := Color(0.2, 0.24, 0.15)
	# Nắp máy khum và thuôn về mũi.
	kit.hull([section(-2.08, 0.56, 0.62, 0.9, 0.98, 0.12), section(-1.98, 0.6, 0.6, 0.94, 1.02, 0.12), section(-0.62, 0.68, 0.6, 0.98, 1.05, 0.12)], paint)
	kit.hull([section(-2.12, 0.66, 0.62, 1.0, 1.04, 0.05), section(-2.06, 0.66, 0.62, 1.0, 1.04, 0.05)], paint.darkened(0.08))
	for i in 7:
		kit.box(Vector3(0.05, 0.26, 0.02), Vector3(-0.24 + i * 0.08, 0.84, -2.125), BLACK, false)
	kit.hull([section(-0.68, 0.8, 0.5, 1.02, 1.1, 0.08), section(-0.56, 0.82, 0.5, 1.02, 1.1, 0.08)], paint)
	kit.box(Vector3(1.6, 0.08, 2.65), Vector3(0, 0.5, 0.75), paint.darkened(0.15), false)
	for side: float in [-1.0, 1.0]:
		# Hông xe khoét cửa: thành thấp ở giữa, cao dần về sau.
		var edge := func(x: float) -> Array:
			return [Vector3(x, 0.46, -0.6), Vector3(x, 1.02, -0.6), Vector3(x, 0.98, -0.42), Vector3(x, 0.72, -0.2), Vector3(x, 0.7, 0.75),
					Vector3(x, 1.06, 1.0), Vector3(x, 1.1, 2.08), Vector3(x, 0.52, 2.08)]
		_slab(kit, edge.call(side * 0.79), edge.call(side * 0.86), paint)
		# Chắn bùn gập ba khúc.
		for path: Array in [[Vector2(0.62, -2.06), Vector2(0.96, -1.86), Vector2(0.98, -0.98), Vector2(0.56, -0.66)], [Vector2(0.72, 0.82), Vector2(0.97, 0.98), Vector2(0.97, 1.74), Vector2(0.72, 1.92)]]:
			for i in 3:
				var from := Vector3(side * 0.82, path[i].x, path[i].y)
				var to := Vector3(side * 0.82, path[i + 1].x, path[i + 1].y)
				var half := Vector3(0.19, 0, 0)
				var thick := Vector3(0, 0.05, 0)
				kit.hull([[from - half, from + half, from + half + thick, from - half + thick], [to - half, to + half, to + half + thick, to - half + thick]], paint.darkened(0.06))
		# Đèn, móc kéo, gương, khung kính chắn gió.
		kit.frustum(0.12, 0.13, 0.05, Vector3(side * 0.44, 0.88, -2.1), dark, false, 12, Vector3(-90, 0, 0))
		kit.frustum(0.1, 0.085, 0.02, Vector3(side * 0.44, 0.88, -2.148), Color(1.0, 0.92, 0.7, 0.0), false, 12, Vector3(-90, 0, 0))
		kit.box(Vector3(0.08, 0.06, 0.04), Vector3(side * 0.72, 1.02, -1.8), AMBER, false)
		kit.box(Vector3(0.1, 0.1, 0.03), Vector3(side * 0.74, 0.7, 2.1), Color(0.72, 0.12, 0.1, 0.6), false)
		kit.beam(Vector3(side * 0.76, 1.06, -0.62), Vector3(side * 0.74, 1.58, -0.52), 0.05, dark)
		kit.beam(Vector3(side * 0.84, 1.04, -0.56), Vector3(side * 1.0, 1.2, -0.6), 0.02, BLACK)
		kit.box(Vector3(0.14, 0.18, 0.03), Vector3(side * 1.03, 1.25, -0.6), BLACK, false)
		# Ghế có tựa vát, khung chống lật phía sau.
		kit.hull([plan(0.55, 0.23, 0.12, 0.6), plan(0.7, 0.25, 0.1, 0.6), plan(0.75, 0.21, 0.14, 0.56)].map(_moved.bind(Vector3(side * 0.42, 0, 0))), Color(0.3, 0.27, 0.19))
		kit.hull([plan(0.72, 0.24, 0.54, 0.66), plan(1.12, 0.23, 0.62, 0.72), plan(1.24, 0.17, 0.66, 0.72)].map(_moved.bind(Vector3(side * 0.42, 0, 0))), Color(0.3, 0.27, 0.19))
		kit.beam(Vector3(side * 0.74, 0.55, 0.98), Vector3(side * 0.7, 1.58, 0.98), 0.055, BLACK)
		kit.beam(Vector3(side * 0.7, 1.55, 0.98), Vector3(side * 0.74, 1.05, 1.75), 0.045, BLACK)
	kit.beam(Vector3(-0.72, 1.57, 0.98), Vector3(0.72, 1.57, 0.98), 0.055, BLACK)
	kit.beam(Vector3(-0.76, 1.58, -0.52), Vector3(0.76, 1.58, -0.52), 0.05, dark)
	kit.beam(Vector3(-0.76, 1.09, -0.62), Vector3(0.76, 1.09, -0.62), 0.05, dark)
	kit.box(Vector3(1.66, 0.56, 0.06), Vector3(0, 0.8, 2.06), paint, false)
	kit.box(Vector3(1.3, 0.16, 0.42), Vector3(0, 0.66, 1.5), Color(0.3, 0.27, 0.19), false)
	# Cản, tời, bậc bước.
	kit.hull([section(-2.26, 0.78, 0.46, 0.56, 0.6, 0.03), section(-2.14, 0.9, 0.44, 0.57, 0.62, 0.03)], BLACK)
	kit.box(Vector3(1.8, 0.14, 0.1), Vector3(0, 0.52, 2.14), BLACK, false)
	kit.frustum(0.07, 0.07, 0.36, Vector3(0.18, 0.67, -2.19), CHROME, false, 8, Vector3(0, 0, 90))
	# Vô lăng tám cạnh, cần số, đồng hồ.
	var hub := Vector3(-0.42, 1.05, -0.3)
	var over := Vector3(0, 0.88, -0.47)
	for i in 8:
		var a := i * TAU / 8.0
		var b := (i + 1) * TAU / 8.0
		kit.beam(hub + (Vector3.RIGHT * cos(a) + over * sin(a)) * 0.17, hub + (Vector3.RIGHT * cos(b) + over * sin(b)) * 0.17, 0.025, BLACK)
		if i % 3 == 0:
			kit.beam(hub, hub + (Vector3.RIGHT * cos(a) + over * sin(a)) * 0.17, 0.018, BLACK)
	kit.beam(hub, hub + Vector3(0, -0.14, -0.26), 0.035, BLACK)
	kit.beam(Vector3(0, 0.54, 0.05), Vector3(0.02, 0.86, 0.12), 0.022, BLACK)
	kit.box(Vector3(0.05, 0.05, 0.05), Vector3(0.02, 0.88, 0.12), BLACK, false)
	for x: float in [-0.5, -0.36]:
		kit.frustum(0.05, 0.045, 0.02, Vector3(x, 0.96, -0.555), Color(0.8, 0.8, 0.74), false, 8, Vector3(90, 0, 0))
	# Bánh dự phòng, can xăng, ăng-ten, sao trắng.
	kit.frustum(0.36, 0.36, 0.14, Vector3(0.24, 0.98, 2.1), TYRE, false, 14, Vector3(90, 0, 0))
	kit.frustum(0.36, 0.3, 0.05, Vector3(0.24, 0.98, 2.24), TYRE, false, 14, Vector3(90, 0, 0))
	kit.frustum(0.2, 0.17, 0.02, Vector3(0.24, 0.98, 2.29), dark, false, 10, Vector3(90, 0, 0))
	kit.hull([plan(0.7, 0.16, 2.1, 2.26), plan(1.06, 0.16, 2.1, 2.26), plan(1.12, 0.1, 2.12, 2.24)].map(_moved.bind(Vector3(-0.5, 0, 0))), dark)
	kit.beam(Vector3(-0.8, 1.05, 1.95), Vector3(-0.8, 2.3, 2.02), 0.012, BLACK)
	var star := Color(0.86, 0.86, 0.8)
	for i in 5:
		var tip := Vector2.UP.rotated(i * TAU / 5.0) * 0.19
		var left := Vector2.UP.rotated((i - 0.5) * TAU / 5.0) * 0.075
		var right := Vector2.UP.rotated((i + 0.5) * TAU / 5.0) * 0.075
		var spots := [Vector2.ZERO, left, tip, right].map(func(at: Vector2) -> Vector3: return Vector3(at.x, 1.046 - (at.y - 0.05) * -0.022, -1.3 + at.y))
		kit.add_sheet(spots, star)


## Bánh xe jeep, tâm ở gốc, hai mặt giống nhau vì dùng chung cho cả hai bên.
static func jeep_wheel(kit: Kit) -> void:
	for side: float in [-1.0, 1.0]:
		var out := Vector3(0, 0, -90.0 * side)
		kit.frustum(0.4, 0.4, 0.09, Vector3.ZERO, TYRE, false, 16, out)
		kit.frustum(0.4, 0.33, 0.045, Vector3(side * 0.09, 0, 0), TYRE, false, 16, out)
		kit.frustum(0.23, 0.2, 0.015, Vector3(side * 0.13, 0, 0), Color(0.2, 0.24, 0.15, 0.8), false, 12, out)
		kit.frustum(0.08, 0.06, 0.03, Vector3(side * 0.14, 0, 0), CHROME, false, 6, out)
		for i in 5:
			var turn := Vector2.UP.rotated(i * TAU / 5.0)
			kit.box(Vector3(0.012, 0.035, 0.035), Vector3(side * 0.147, turn.y * 0.14, turn.x * 0.14), CHROME, false)
		# Gai lốp so le hai bên.
		for i in 14:
			var angle := (i + 0.25 * side) * TAU / 14.0
			kit.box(Vector3(0.11, 0.045, 0.07), Vector3(side * 0.065, cos(angle) * 0.4, sin(angle) * 0.4), TYRE.darkened(0.2), false, Vector3(rad_to_deg(angle), 0, 0))


## Tấm dày nối hai đa giác cùng số đỉnh (đa giác có thể lõm).
static func _slab(kit: Kit, inner: Array, outer: Array, color: Color) -> void:
	var flat := PackedVector2Array(inner.map(func(point: Vector3) -> Vector2: return Vector2(point.z, point.y)))
	var order := Geometry2D.triangulate_polygon(flat)
	for ring: Array in [inner, outer]:
		for i in range(0, order.size(), 3):
			kit.add_sheet([ring[order[i]], ring[order[i + 1]], ring[order[i + 2]]], color)
	for i in inner.size():
		var next := (i + 1) % inner.size()
		kit.add_sheet([inner[i], inner[next], outer[next], outer[i]], color)
