extends "res://tools/vehicle_shapes.gd"
## Hình xe chiến đấu của boss: T-90A, BTR, trực thăng. Mũi hướng -Z; thân, tháp pháo, nòng, cánh quạt là các mesh riêng
## có gốc ở trục quay của chúng, vị trí trục nằm trong ArmoredBoss và EnemyHelicopter.

const GREEN := Color(0.27, 0.32, 0.2, 0.85)
const DARK := Color(0.17, 0.2, 0.13, 0.85)
const BROWN := Color(0.3, 0.24, 0.16)
const STEEL := Color(0.24, 0.24, 0.26, 0.5)
const RUBBER := Color(0.1, 0.1, 0.1)
const BLOOD := Color(0.3, 0.03, 0.02)
const BONE := Color(0.82, 0.78, 0.68)
const EYE := Color(1.0, 0.12, 0.05, 0.0)
const HEADLIGHT := Color(1.0, 0.9, 0.6, 0.0)
const YELLOW := Color(0.8, 0.62, 0.1)


# --- Mảnh dùng chung ---

## Mảng sơn hoặc vết bẩn hình đa giác méo nằm trên một mặt phẳng.
static func _patch(kit: Kit, at: Vector3, across: Vector3, up: Vector3, size: float, color: Color, points := 8) -> void:
	var ring := []
	for i in points:
		var turn := i * TAU / points
		var reach := size * (0.55 + 0.45 * fposmod(sin(i * 12.9 + at.dot(Vector3(7.1, 3.3, 5.7))) * 43.7, 1.0))
		ring.append(at + (across * cos(turn) * 1.4 + up * sin(turn)) * reach)
	kit.add_sheet(ring, color)


## Vết máu bắn: một mảng chính, vài giọt và vệt chảy xuống.
static func _splatter(kit: Kit, at: Vector3, across: Vector3, up: Vector3, size: float) -> void:
	_patch(kit, at, across, up, size, BLOOD, 9)
	for i in 5:
		var turn := i * 1.9 + at.z
		_patch(kit, at + (across * cos(turn) + up * sin(turn)) * size * 1.5, across, up, size * 0.2, BLOOD, 5)
	for x: float in [-0.5, 0.1, 0.6]:
		var top := at + across * x * size
		kit.add_sheet([top - across * 0.02, top + across * 0.02, top - up * size * (1.6 + x)], BLOOD)


static func _drum(kit: Kit, radius: float, length: float, at: Vector3, color: Color, sides := 12) -> void:
	kit.frustum(radius, radius, length / 2.0, at, color, false, sides, Vector3(0, 0, 90))
	kit.frustum(radius, radius, length / 2.0, at, color, false, sides, Vector3(0, 0, -90))


## Khối tròn chĩa về -Z, hai đầu bán kính `from` và `to`.
static func _tube(kit: Kit, from: float, to: float, length: float, at: Vector3, color: Color, sides := 12) -> void:
	kit.frustum(from, to, length, at, color, false, sides, Vector3(-90, 0, 0))


static func _antenna(kit: Kit, at: Vector3, height: float) -> void:
	kit.frustum(0.05, 0.03, 0.14, at, BLACK, false, 6)
	kit.beam(at, at + Vector3(0.05, height, height * 0.16), 0.016, BLACK)


## Cụm ống phóng khói xòe ra trước.
static func _smoke_tubes(kit: Kit, at: Vector3, side: float, count: int) -> void:
	kit.box(Vector3(0.1, 0.12, count * 0.17), at, DARK, false)
	for i in count:
		var yaw := -side * (28.0 + i * 11.0)
		var root := at + Vector3(side * 0.05, 0.04, (i - count / 2.0 + 0.5) * 0.17)
		kit.frustum(0.055, 0.055, 0.26, root, DARK, false, 8, Vector3(-62, yaw, 0))
		kit.frustum(0.04, 0.0, 0.004, root + Basis.from_euler(Vector3(deg_to_rad(-62), deg_to_rad(yaw), 0)) * Vector3(0, 0.262, 0), BLACK, false, 8, Vector3(-62, yaw, 0))


## Nắp tròn có tay nắm; `is_open` thì dựng đứng về sau.
static func _hatch(kit: Kit, at: Vector3, radius: float, is_open := false) -> void:
	kit.frustum(radius + 0.06, radius + 0.03, 0.07, at, DARK, false, 14)
	if is_open:
		kit.frustum(radius - 0.02, radius - 0.02, 0.002, at + Vector3(0, 0.071, 0), BLACK, false, 14)
		kit.frustum(radius, radius - 0.05, 0.06, at + Vector3(0, radius + 0.05, radius + 0.1), GREEN, false, 14, Vector3(75, 0, 0))
		kit.frustum(radius - 0.03, radius - 0.06, 0.03, at + Vector3(0, radius + 0.05, radius + 0.1), DARK, false, 14, Vector3(-105, 0, 0))
	else:
		kit.frustum(radius, radius - 0.06, 0.05, at + Vector3(0, 0.07, 0), GREEN, false, 14)
		kit.box(Vector3(0.16, 0.03, 0.03), at + Vector3(0, 0.135, -radius * 0.4), BLACK, false)
	for i in 5:
		var turn := Vector3(sin(i * 0.6 - 1.2), 0, -cos(i * 0.6 - 1.2)) * (radius + 0.05)
		kit.box(Vector3(0.1, 0.08, 0.07), at + turn + Vector3(0, 0.05, 0), GLASS, false, Vector3(0, -rad_to_deg(i * 0.6 - 1.2), 0))


# --- T-90A ---

static func t90_hull(kit: Kit) -> void:
	kit.hull([section(-3.38, 1.1, 0.72, 0.9, 1.0, 0.04), section(-2.6, 1.14, 0.42, 0.9, 1.1, 0.04), section(2.85, 1.14, 0.42, 0.9, 1.1, 0.04), section(3.25, 1.1, 0.68, 0.9, 1.1, 0.04)], DARK)
	# Thân trên phủ ra ngoài xích, mũi vát dốc.
	kit.hull([section(-3.42, 1.58, 0.88, 1.0, 1.04, 0.04), section(-2.05, 1.7, 0.98, 1.32, 1.46, 0.12), section(2.75, 1.7, 0.98, 1.34, 1.5, 0.12), section(3.28, 1.62, 1.02, 1.3, 1.4, 0.1)], GREEN)
	var slope := rad_to_deg(atan2(0.42, 1.37))
	# Gạch giáp phản ứng nổ trên mũi, chừa chỗ lái xe ở giữa.
	for row in 4:
		for i in 6:
			var x := -1.2 + i * 0.48
			if row == 3 and absf(x) < 0.5:
				continue
			var z := -3.18 + row * 0.33
			kit.bevel(Vector3(0.44, 0.09, 0.29), Vector3(x, 1.04 + (z + 3.42) * 0.3066 + 0.05, z), GREEN.lightened(0.04 * ((i * 5 + row * 3) % 3)) if (i + row) % 5 else BROWN, 0.02, Vector3(slope, 0, 0))
	kit.frustum(0.3, 0.27, 0.07, Vector3(0, 1.43, -1.85), DARK, false, 12)
	for x: float in [-0.2, 0.0, 0.2]:
		kit.box(Vector3(0.15, 0.09, 0.07), Vector3(x, 1.5, -2.08), GLASS, false)
	for side: float in [-1.0, 1.0]:
		_t90_track(kit, side)
		# Váy chắn: tấm cao su dưới, gạch giáp trên.
		kit.hull([plan(0.78, 0.025, -2.9, 2.9), plan(1.3, 0.025, -3.1, 3.05)].map(_moved.bind(Vector3(side * 1.74, 0, 0))), RUBBER.lightened(0.05))
		for i in 8:
			kit.bevel(Vector3(0.09, 0.42, 0.62), Vector3(side * 1.79, 1.08, -2.68 + i * 0.66), GREEN.darkened(0.05 * (i % 3)), 0.02)
			for y: float in [-0.13, 0.13]:
				kit.box(Vector3(0.02, 0.04, 0.04), Vector3(side * 1.84, 1.08 + y, -2.68 + i * 0.66), STEEL, false)
		for i in 4:
			_patch(kit, Vector3(side * 1.838, 1.08, -2.2 + i * 1.32), Vector3.BACK, Vector3.UP, 0.17, BROWN if i % 2 else DARK)
		kit.hull([plan(0.98, 0.26, -3.5, -3.05), plan(1.03, 0.26, -3.52, -3.05)].map(_moved.bind(Vector3(side * 1.44, 0, 0))), RUBBER)
		# Đèn pha có khung che, móc kéo, dây cáp.
		_tube(kit, 0.12, 0.13, 0.12, Vector3(side * 1.36, 1.24, -2.86), DARK)
		_tube(kit, 0.105, 0.09, 0.02, Vector3(side * 1.36, 1.24, -2.98), HEADLIGHT)
		for x: float in [-0.17, 0.0, 0.17]:
			kit.beam(Vector3(side * 1.36 + x, 1.12, -3.0), Vector3(side * 1.36 + x, 1.42, -2.98), 0.022, DARK)
		kit.beam(Vector3(side * 1.36 - 0.18, 1.41, -2.98), Vector3(side * 1.36 + 0.18, 1.41, -2.98), 0.022, DARK)
		for z: float in [-3.42, 3.28]:
			kit.box(Vector3(0.09, 0.2, 0.16), Vector3(side * 0.75, 0.84, z), STEEL, false)
		var bend := [Vector3(1.0, 1.52, 2.6), Vector3(1.42, 1.5, 2.2), Vector3(1.5, 1.48, 1.0), Vector3(1.46, 1.48, -0.6), Vector3(1.4, 1.47, -1.4)]
		for i in bend.size() - 1:
			kit.beam(bend[i] * Vector3(side, 1, 1), bend[i + 1] * Vector3(side, 1, 1), 0.035, STEEL)
		# Thùng đồ trên chắn bùn.
		for i in 3:
			kit.bevel(Vector3(0.42, 0.2, 0.74), Vector3(side * 1.44, 1.58, 0.35 + i * 0.86), GREEN.darkened(0.06 * i), 0.025)
			kit.box(Vector3(0.03, 0.05, 0.08), Vector3(side * 1.66, 1.6, 0.35 + i * 0.86), STEEL, false)
		# Hai thùng dầu phụ sau đuôi.
		_drum(kit, 0.29, 1.15, Vector3(side * 0.68, 1.36, 3.5), GREEN.darkened(0.12))
		for x: float in [-0.32, 0.32]:
			_drum(kit, 0.305, 0.05, Vector3(side * 0.68 + x, 1.36, 3.5), STEEL)
		kit.box(Vector3(0.2, 0.1, 0.05), Vector3(side * 1.4, 1.2, 3.3), RED, false)
	# Khoang máy: lưới tản nhiệt, quạt, ống xả bên trái.
	kit.box(Vector3(2.1, 0.05, 1.3), Vector3(0, 1.51, 2.05), DARK, false)
	for i in 9:
		kit.box(Vector3(1.9, 0.05, 0.06), Vector3(0, 1.555, 1.5 + i * 0.135), BLACK, false, Vector3(35, 0, 0))
	kit.hull([plan(1.12, 0.05, 1.5, 2.15), plan(1.36, 0.07, 1.45, 2.2)].map(_moved.bind(Vector3(-1.88, 0, 0))), STEEL.darkened(0.3))
	kit.box(Vector3(0.02, 0.15, 0.55), Vector3(-1.952, 1.24, 1.82), BLACK, false)
	# Khúc gỗ chống lầy.
	_drum(kit, 0.13, 2.7, Vector3(0, 0.82, 3.42), Color(0.36, 0.26, 0.17), 8)
	_splatter(kit, Vector3(0.72, 0.8, -3.42), Vector3.RIGHT, Vector3.UP, 0.1)
	_splatter(kit, Vector3(1.842, 1.0, -1.7), Vector3.BACK, Vector3.UP, 0.2)
	_splatter(kit, Vector3(-1.842, 1.05, 0.9), Vector3.BACK, Vector3.UP, 0.17)
	for i in 5:
		_patch(kit, Vector3(-1.1 + i * 0.52, 0.985 + 0.045 * (i % 2), -3.44), Vector3.RIGHT, Vector3.UP, 0.035, RUST, 6)
	kit.box(Vector3(0.62, 0.02, 0.02), Vector3(0, 1.0, -3.44), STEEL, false)


## Một bên xích: mắt xích chạy hết vòng, bánh dẫn động có răng, bánh đỡ và bánh chịu lực.
static func _t90_track(kit: Kit, side: float) -> void:
	var path := [Vector2(-2.55, 0.04), Vector2(2.5, 0.04), Vector2(3.02, 0.36), Vector2(3.14, 0.66), Vector2(2.95, 0.93), Vector2(2.6, 1.0),
			Vector2(-2.75, 1.0), Vector2(-3.1, 0.88), Vector2(-3.24, 0.62), Vector2(-3.06, 0.34)]
	var carry := 0.0
	const STEP := 0.165
	for i in path.size():
		var from: Vector2 = path[i]
		var to: Vector2 = path[(i + 1) % path.size()]
		var length := from.distance_to(to)
		var along := (to - from) / length
		var basis := Basis(Vector3.RIGHT, Vector3(0, along.x, -along.y), Vector3(0, along.y, along.x))
		kit.add_box(Vector3(0.5, 0.045, length + 0.03), Vector3(side * 1.44, (from.y + to.y) / 2.0, (from.x + to.x) / 2.0), RUBBER, basis)
		# Vấu xích chỉ cần ở mặt ngoài.
		while carry < length:
			var at := from + along * carry
			var out := Vector2(along.y, -along.x) * 0.035
			kit.add_box(Vector3(0.54, 0.035, 0.085), Vector3(side * 1.44, at.y + out.y, at.x + out.x), STEEL.darkened(0.25), basis)
			carry += STEP
		carry -= length
	for i in 6:
		var z := -2.25 + i * 0.88
		var out := Vector3(0, 0, -90.0 * side)
		kit.frustum(0.38, 0.38, 0.3, Vector3(side * 1.36, 0.45, z), RUBBER, false, 14, out)
		kit.frustum(0.31, 0.24, 0.03, Vector3(side * 1.66, 0.45, z), GREEN.darkened(0.1), false, 14, out)
		kit.frustum(0.1, 0.07, 0.05, Vector3(side * 1.69, 0.45, z), DARK, false, 8, out)
		for step in 6:
			var turn := Vector2.UP.rotated(step * TAU / 6.0) * 0.18
			kit.box(Vector3(0.03, 0.07, 0.07), Vector3(side * 1.685, 0.45 + turn.y, z + turn.x), BLACK, false)
	for z: float in [-2.86, 2.76]:
		var out := Vector3(0, 0, -90.0 * side)
		kit.frustum(0.31, 0.29, 0.3, Vector3(side * 1.34, 0.65, z), STEEL.darkened(0.2), false, 12, out)
		kit.frustum(0.13, 0.09, 0.05, Vector3(side * 1.64, 0.65, z), DARK, false, 8, out)
		for step in 10:
			var turn := step * TAU / 10.0
			kit.box(Vector3(0.06, 0.08, 0.07), Vector3(side * 1.58, 0.65 + cos(turn) * 0.31, z + sin(turn) * 0.31), STEEL, false, Vector3(rad_to_deg(turn), 0, 0))


static func t90_turret(kit: Kit) -> void:
	var outline := [Vector2(-0.42, -1.42), Vector2(0.42, -1.42), Vector2(1.18, -0.75), Vector2(1.3, -0.05), Vector2(1.12, 0.8), Vector2(0.62, 1.2), Vector2(-0.62, 1.2), Vector2(-1.12, 0.8), Vector2(-1.3, -0.05), Vector2(-1.18, -0.75)]
	var rings := []
	for level: Array in [[-0.06, 0.9], [0.06, 1.0], [0.42, 1.0], [0.66, 0.84], [0.72, 0.74]]:
		rings.append(outline.map(func(point: Vector2) -> Vector3: return Vector3(point.x * level[1], level[0], point.y * level[1])))
	kit.hull(rings, GREEN)
	kit.frustum(1.12, 1.12, 0.08, Vector3(0, -0.09, 0), BLACK, false, 20)
	for side: float in [-1.0, 1.0]:
		# Giáp nêm chữ V hai bên má, ghép ba khúc.
		var from := Vector3(side * 0.36, 0, -1.72)
		var to := Vector3(side * 1.5, 0, -0.62)
		var out := Vector3(side * 0.68, 0, -0.73)
		for i in 3:
			var ends := []
			for t: float in [i / 3.0 + 0.012, (i + 1) / 3.0 - 0.012]:
				var at := from.lerp(to, t)
				ends.append([at - out * 0.32 + Vector3(0, 0.0, 0), at + out * 0.1 + Vector3(0, 0.26, 0), at + out * 0.1 + Vector3(0, 0.33, 0), at - out * 0.42 + Vector3(0, 0.66, 0)])
			kit.hull(ends, GREEN.darkened(0.05 * i) if i != 1 else BROWN)
		# Mắt đỏ Shtora.
		var face := Vector3(side * 0.62, 0.56, -1.36)
		kit.box(Vector3(0.34, 0.27, 0.24), face, DARK, false)
		_tube(kit, 0.115, 0.1, 0.03, face + Vector3(0, 0, -0.12), EYE, 12)
		kit.beam(face + Vector3(-0.16, 0.0, -0.16), face + Vector3(0.16, 0.0, -0.16), 0.02, BLACK)
		kit.beam(face + Vector3(0.0, -0.12, -0.16), face + Vector3(0.0, 0.12, -0.16), 0.02, BLACK)
		_smoke_tubes(kit, Vector3(side * 1.27, 0.42, 0.2), side, 5)
		for i in 3:
			kit.bevel(Vector3(0.36, 0.07, 0.34), Vector3(side * 0.62, 0.72, -0.72 + i * 0.38) if side < 0.0 or i < 1 else Vector3(0.12, 0.76, -0.72 + i * 0.38), GREEN.lightened(0.03 * i), 0.018)
		_patch(kit, Vector3(side * 0.88, 0.25, 1.02), Vector3(-side * 0.78, 0, 0.62), Vector3.UP, 0.16, BROWN)
	# Thùng đồ sau tháp, ống thở quấn ngoài.
	kit.bevel(Vector3(1.7, 0.42, 0.5), Vector3(0, 0.33, 1.42), GREEN.darkened(0.1), 0.05)
	for x: float in [-0.55, 0.0, 0.55]:
		kit.box(Vector3(0.05, 0.44, 0.52), Vector3(x, 0.33, 1.42), DARK, false)
	_drum(kit, 0.12, 1.8, Vector3(0, 0.3, 1.78), DARK, 10)
	_hatch(kit, Vector3(0.55, 0.7, 0.5), 0.34, true)
	_hatch(kit, Vector3(-0.5, 0.71, 0.42), 0.27)
	# Súng máy phòng không: giá, hộp đạn, tản nhiệt.
	kit.beam(Vector3(-0.5, 0.8, 0.12), Vector3(-0.5, 1.02, 0.0), 0.07, STEEL)
	kit.box(Vector3(0.12, 0.15, 0.62), Vector3(-0.5, 1.07, 0.05), STEEL, false)
	kit.box(Vector3(0.18, 0.2, 0.28), Vector3(-0.67, 1.04, 0.05), GREEN, false)
	_tube(kit, 0.035, 0.03, 0.95, Vector3(-0.5, 1.09, -0.25), STEEL, 8)
	_tube(kit, 0.05, 0.045, 0.14, Vector3(-0.5, 1.09, -1.18), BLACK, 8)
	# Kính ngắm và cảm biến gió.
	kit.bevel(Vector3(0.34, 0.26, 0.42), Vector3(-0.14, 0.84, -0.5), DARK, 0.03)
	kit.box(Vector3(0.24, 0.14, 0.02), Vector3(-0.14, 0.86, -0.715), GLASS, false)
	kit.beam(Vector3(0.0, 0.7, 1.0), Vector3(0.0, 1.35, 1.0), 0.03, STEEL)
	kit.box(Vector3(0.09, 0.07, 0.09), Vector3(0, 1.38, 1.0), BLACK, false)
	_antenna(kit, Vector3(-0.85, 0.62, 0.78), 1.8)
	_antenna(kit, Vector3(0.85, 0.55, 0.85), 1.5)
	# Sọ người buộc trên thùng đồ.
	for x: float in [-0.62, -0.3, 0.32]:
		kit.add_blob(Basis.from_scale(Vector3(0.09, 0.105, 0.11)), Vector3(x, 0.63, 1.58), BONE, 1)
		kit.box(Vector3(0.1, 0.06, 0.09), Vector3(x, 0.56, 1.63), BONE.darkened(0.15), false)
		for eye: float in [-0.035, 0.035]:
			kit.box(Vector3(0.035, 0.04, 0.02), Vector3(x + eye, 0.635, 1.685), BLACK, false)


static func t90_gun(kit: Kit) -> void:
	kit.hull([[Vector3(-0.34, -0.26, 0.2), Vector3(0.34, -0.26, 0.2), Vector3(0.34, 0.26, 0.2), Vector3(-0.34, 0.26, 0.2)],
			[Vector3(-0.3, -0.24, -0.18), Vector3(0.3, -0.24, -0.18), Vector3(0.3, 0.2, -0.18), Vector3(-0.3, 0.2, -0.18)],
			[Vector3(-0.2, -0.17, -0.36), Vector3(0.2, -0.17, -0.36), Vector3(0.2, 0.15, -0.36), Vector3(-0.2, 0.15, -0.36)]], DARK)
	_tube(kit, 0.17, 0.13, 0.3, Vector3(0, 0, -0.34), DARK)
	_tube(kit, 0.115, 0.095, 4.1, Vector3(0, 0, -0.5), GREEN)
	# Vỏ cách nhiệt ghép khúc và ống hút khói.
	for z: float in [-0.95, -1.5, -2.05, -3.2, -3.75]:
		_tube(kit, 0.125, 0.125, 0.06, Vector3(0, 0, z), DARK)
	_tube(kit, 0.11, 0.155, 0.08, Vector3(0, 0, -2.35), GREEN.darkened(0.1))
	_tube(kit, 0.155, 0.155, 0.55, Vector3(0, 0, -2.43), GREEN.darkened(0.1))
	_tube(kit, 0.155, 0.1, 0.08, Vector3(0, 0, -2.98), GREEN.darkened(0.1))
	_tube(kit, 0.115, 0.12, 0.2, Vector3(0, 0, -4.5), STEEL)
	_tube(kit, 0.075, 0.0, 0.002, Vector3(0, 0, -4.702), BLACK)
	_tube(kit, 0.03, 0.03, 0.35, Vector3(0.24, 0.03, -0.3), BLACK, 8)
	# Vạch đếm chiến công.
	for i in 6:
		kit.box(Vector3(0.012, 0.09, 0.03), Vector3(0.108 - i * 0.0004, 0.02, -1.62 - i * 0.065), BONE, false)


# --- BTR ---

## Mặt cắt tám cạnh của thân BTR: đáy hẹp chừa chỗ cho bánh, phình ở ngang hông rồi vát vào nóc.
static func _boat(z: float, low: float, bottom: float, belt: float, belt_half: float, top: float, top_half: float) -> Array:
	var ring := []
	var half := [Vector2(0.95 * belt_half / 1.42, low), Vector2(1.0 * belt_half / 1.42, bottom), Vector2(belt_half, belt), Vector2(top_half, top)]
	for point: Vector2 in half:
		ring.append(Vector3(point.x, point.y, z))
	half.reverse()
	for point: Vector2 in half:
		ring.append(Vector3(-point.x, point.y, z))
	return ring


static func btr_hull(kit: Kit) -> void:
	kit.hull([_boat(-3.72, 0.98, 1.08, 1.2, 1.12, 1.28, 1.05), _boat(-3.0, 0.62, 1.12, 1.34, 1.4, 1.66, 1.16), _boat(-2.1, 0.5, 1.14, 1.38, 1.42, 2.12, 1.02),
			_boat(2.4, 0.5, 1.14, 1.38, 1.42, 2.14, 1.02), _boat(3.55, 0.75, 1.14, 1.4, 1.36, 1.85, 1.05), _boat(3.72, 0.95, 1.14, 1.4, 1.24, 1.7, 1.0)], GREEN)
	for side: float in [-1.0, 1.0]:
		for i in 4:
			var z := -2.6 + i * 1.65
			wheel(kit, side * 1.46, z, 0.55, 0.36, 0.0, GREEN.darkened(0.15))
			# Gai lốp địa hình.
			for step in 16:
				var turn := step * TAU / 16.0
				kit.box(Vector3(0.34, 0.05, 0.08), Vector3(side * 1.28, 0.57 + cos(turn) * 0.545, z + sin(turn) * 0.545), TYRE.darkened(0.25), false, Vector3(rad_to_deg(turn), 0, 0))
			# Chắn bùn cong ba khúc.
			var arc := [Vector2(-0.72, 0.92), Vector2(-0.5, 1.2), Vector2(0.5, 1.2), Vector2(0.72, 0.92)]
			for k in 3:
				var from := Vector3(side * 1.3, arc[k].y, z + arc[k].x)
				var to := Vector3(side * 1.3, arc[k + 1].y, z + arc[k + 1].x)
				kit.hull([[from + Vector3(-0.2, 0, 0), from + Vector3(0.2, 0, 0), from + Vector3(0.2, 0.035, 0), from + Vector3(-0.2, 0.035, 0)],
						[to + Vector3(-0.2, 0, 0), to + Vector3(0.2, 0, 0), to + Vector3(0.2, 0.035, 0), to + Vector3(-0.2, 0.035, 0)]], DARK)
		# Tấm lưới thép hàn quanh hông: thanh ngang trên các cột chống.
		for i in 5:
			kit.box(Vector3(0.035, 0.05, 5.0), Vector3(side * 1.62, 1.34 + i * 0.15, 0.35), STEEL, false)
		for i in 6:
			var z := -2.1 + i * 0.98
			kit.box(Vector3(0.05, 0.74, 0.06), Vector3(side * 1.6, 1.64, z), DARK, false)
			kit.beam(Vector3(side * 1.6, 1.95, z), Vector3(side * 1.1, 1.95, z), 0.035, DARK)
			kit.beam(Vector3(side * 1.6, 1.36, z), Vector3(side * 1.38, 1.36, z), 0.035, DARK)
		# Cửa hông, lỗ bắn, vết sơn.
		var lean := Basis(Vector3.BACK, side * atan2(0.4, 0.75))
		for z: float in [-1.5, 1.1, 2.1]:
			var spot := Vector3(side * 1.225, 1.76, z)
			kit.add_box(Vector3(0.05, 0.2, 0.24), spot, DARK, lean)
			kit.add_box(Vector3(0.07, 0.08, 0.1), spot, BLACK, lean)
		kit.add_box(Vector3(0.05, 0.62, 0.72), Vector3(side * 1.235, 1.74, -0.2), GREEN.darkened(0.12), lean)
		kit.add_box(Vector3(0.09, 0.04, 0.2), Vector3(side * 1.25, 1.76, -0.02), STEEL, lean)
		var up := lean * Vector3.UP
		for i in 3:
			_patch(kit, Vector3(side * 1.232, 1.75, -2.0 + i * 2.2) + lean * Vector3(side * 0.012, 0, 0), Vector3.BACK, up, 0.24, BROWN if i % 2 else DARK)
		# Ống xả, đèn, gương, móc kéo.
		kit.frustum(0.13, 0.13, 1.15, Vector3(side * 1.2, 2.02, 3.1), STEEL.darkened(0.25), false, 10, Vector3(-90, 0, 0))
		kit.frustum(0.09, 0.0, 0.004, Vector3(side * 1.2, 2.02, 3.105), BLACK, false, 10, Vector3(90, 0, 0))
		for i in 4:
			kit.box(Vector3(0.3, 0.02, 0.06), Vector3(side * 1.2, 2.16, 2.15 + i * 0.24), BLACK, false)
		_tube(kit, 0.12, 0.13, 0.1, Vector3(side * 0.92, 1.46, -3.42), DARK)
		_tube(kit, 0.105, 0.09, 0.02, Vector3(side * 0.92, 1.46, -3.52), HEADLIGHT)
		for x: float in [-0.14, 0.14]:
			kit.beam(Vector3(side * 0.92 + x, 1.32, -3.55), Vector3(side * 0.92 + x, 1.6, -3.5), 0.02, STEEL)
		kit.box(Vector3(0.12, 0.16, 0.05), Vector3(side * 1.1, 1.25, 3.73), RED, false)
		# Cửa kính lái có nan thép che.
		var glass := Vector3(side * 0.5, 1.87, -2.61)
		var pitch := rad_to_deg(atan2(0.9, 0.46))
		kit.box(Vector3(0.66, 0.32, 0.05), glass + Vector3(0, 0.02, -0.03), DARK, false, Vector3(90.0 - pitch + 26.0, 0, 0))
		kit.box(Vector3(0.52, 0.2, 0.05), glass + Vector3(0, 0.035, -0.055), GLASS, false, Vector3(90.0 - pitch + 26.0, 0, 0))
		for i in 4:
			kit.beam(glass + Vector3(-0.21 + i * 0.14, -0.1, -0.16), glass + Vector3(-0.21 + i * 0.14, 0.17, 0.0), 0.025, STEEL)
	# Mũi húc: dầm thép có gai, buộc xích.
	kit.hull([plan(0.72, 1.3, -3.95, -3.7), plan(1.0, 1.36, -4.02, -3.7), plan(1.12, 1.3, -3.95, -3.7)], STEEL.darkened(0.15))
	for i in 7:
		var x := -1.08 + i * 0.36
		_tube(kit, 0.075, 0.005, 0.42 if i % 2 else 0.3, Vector3(x, 0.92, -3.99), STEEL, 6)
	for side: float in [-1.0, 1.0]:
		kit.beam(Vector3(side * 0.8, 0.95, -3.75), Vector3(side * 0.7, 0.8, -3.0), 0.12, DARK)
	for i in 12:
		kit.box(Vector3(0.09, 0.05, 0.03) if i % 2 else Vector3(0.09, 0.03, 0.05), Vector3(-0.55 + i * 0.1, 1.17 - sin(i * PI / 11.0) * 0.1, -3.99), STEEL.lightened(0.1), false)
	# Tấm chắn sóng gập trên mũi, đầu lâu sơn tay, mảng ngụy trang.
	var rise := Vector3(0, 0.467, 0.884)
	var nose := func(x: float, along: float, lift: float) -> Vector3: return Vector3(x, 1.28, -3.72) + rise * along + Vector3(0, 0.884, -0.467) * lift
	kit.box(Vector3(1.5, 0.05, 0.72), nose.call(0.0, 0.5, 0.03), GREEN.darkened(0.12), false, Vector3(-27.8, 0, 0))
	for x: float in [-0.6, 0.6]:
		kit.box(Vector3(0.12, 0.05, 0.1), nose.call(x, 0.9, 0.04), STEEL, false, Vector3(-27.8, 0, 0))
	var skull := []
	for point: Vector2 in [Vector2(-0.12, 0.36), Vector2(-0.24, 0.5), Vector2(-0.24, 0.66), Vector2(-0.12, 0.79), Vector2(0.12, 0.79), Vector2(0.24, 0.66), Vector2(0.24, 0.5), Vector2(0.12, 0.36)]:
		skull.append(nose.call(point.x, point.y, 0.062))
	kit.add_sheet(skull, BONE)
	kit.add_sheet([nose.call(-0.12, 0.2, 0.062), nose.call(0.12, 0.2, 0.062), nose.call(0.13, 0.37, 0.062), nose.call(-0.13, 0.37, 0.062)], BONE)
	for x: float in [-0.11, 0.11]:
		_patch(kit, nose.call(x, 0.54, 0.068), Vector3.RIGHT, rise, 0.07, BLACK, 6)
	kit.add_sheet([nose.call(-0.04, 0.38, 0.068), nose.call(0.04, 0.38, 0.068), nose.call(0.0, 0.46, 0.068)], BLACK)
	for x: float in [-0.07, 0.0, 0.07]:
		kit.add_sheet([nose.call(x - 0.008, 0.2, 0.068), nose.call(x + 0.008, 0.2, 0.068), nose.call(x + 0.008, 0.31, 0.068), nose.call(x - 0.008, 0.31, 0.068)], BLACK)
	for spot: Vector2 in [Vector2(0.98, 0.72), Vector2(-0.95, 0.85), Vector2(-0.05, 1.3)]:
		_patch(kit, nose.call(spot.x, spot.y, 0.012), Vector3.RIGHT, rise, 0.13, BROWN if spot.x > 0.0 else DARK)
	# Nóc: nắp khoang lính, khoang máy, bánh dự phòng, can xăng, ăng-ten.
	_hatch(kit, Vector3(0.5, 2.12, 1.05), 0.3)
	_hatch(kit, Vector3(-0.5, 2.12, 1.05), 0.3)
	kit.box(Vector3(1.6, 0.05, 0.95), Vector3(0, 2.0, 2.95), DARK, false, Vector3(14, 0, 0))
	for i in 6:
		kit.box(Vector3(1.4, 0.05, 0.05), Vector3(0, 2.13 - i * 0.036, 2.6 + i * 0.14), BLACK, false, Vector3(40, 0, 0))
	kit.frustum(0.5, 0.5, 0.2, Vector3(0, 2.14, 1.98), TYRE, false, 14)
	kit.frustum(0.5, 0.42, 0.06, Vector3(0, 2.34, 1.98), TYRE, false, 14)
	kit.frustum(0.28, 0.24, 0.02, Vector3(0, 2.4, 1.98), DARK, false, 12)
	for x: float in [-0.88, 0.88]:
		kit.bevel(Vector3(0.18, 0.4, 0.34), Vector3(x, 2.33, 0.4), GREEN.darkened(0.15), 0.03)
	_antenna(kit, Vector3(-0.85, 2.13, -1.6), 1.9)
	kit.box(Vector3(1.0, 0.5, 0.04), Vector3(0, 1.45, 3.74), DARK, false)
	kit.box(Vector3(0.25, 0.04, 0.06), Vector3(0.3, 1.45, 3.77), STEEL, false)
	_splatter(kit, Vector3(-0.3, 0.98, -4.025), Vector3.RIGHT, Vector3.UP, 0.12)
	_splatter(kit, Vector3(1.445, 1.3, -2.0), Vector3.BACK, Vector3.UP, 0.12)


static func btr_turret(kit: Kit) -> void:
	kit.frustum(0.86, 0.86, 0.08, Vector3(0, -0.07, 0), BLACK, false, 18)
	# Tháp hình nón cụt mười hai cạnh, trước có khối gắn súng.
	var rings := []
	for level: Array in [[0.0, 0.84, 0.0], [0.18, 0.86, 0.0], [0.46, 0.62, 0.05], [0.52, 0.52, 0.05]]:
		var ring := []
		for i in 12:
			var turn := i * TAU / 12.0 + TAU / 24.0
			ring.append(Vector3(sin(turn) * level[1], level[0], cos(turn) * level[1] + level[2]))
		rings.append(ring)
	kit.hull(rings, GREEN)
	kit.hull([[Vector3(-0.32, 0.04, -0.86), Vector3(0.32, 0.04, -0.86), Vector3(0.28, 0.46, -0.74), Vector3(-0.28, 0.46, -0.74)],
			[Vector3(-0.42, 0.02, -0.35), Vector3(0.42, 0.02, -0.35), Vector3(0.38, 0.56, -0.35), Vector3(-0.38, 0.56, -0.35)]], GREEN.darkened(0.08))
	for side: float in [-1.0, 1.0]:
		_smoke_tubes(kit, Vector3(side * 0.82, 0.26, 0.05), side, 3)
		# Ống tên lửa bên hông tháp.
		_tube(kit, 0.1, 0.1, 1.1, Vector3(side * 0.66, 0.6, 0.55), DARK, 10)
		_tube(kit, 0.075, 0.0, 0.002, Vector3(side * 0.66, 0.6, -0.552), BLACK, 10)
		kit.frustum(0.075, 0.0, 0.002, Vector3(side * 0.66, 0.6, 0.552), BLACK, false, 10, Vector3(90, 0, 0))
		kit.box(Vector3(0.1, 0.16, 0.3), Vector3(side * 0.63, 0.46, 0.1), DARK, false)
		_patch(kit, Vector3(side * 0.74, 0.33, 0.2), Vector3.BACK, Vector3(-side * 0.65, 0.76, 0), 0.1, BROWN)
	# Kính ngắm đỏ.
	kit.bevel(Vector3(0.26, 0.26, 0.32), Vector3(0.34, 0.68, -0.32), DARK, 0.03)
	_tube(kit, 0.085, 0.07, 0.02, Vector3(0.34, 0.7, -0.48), EYE, 10)
	# Vành nắp mở, lính zombie thò lên từ đây.
	kit.frustum(0.36, 0.33, 0.06, Vector3(0, 0.5, 0.35), DARK, false, 14)
	kit.frustum(0.29, 0.29, 0.002, Vector3(0, 0.561, 0.35), BLACK, false, 14)
	kit.frustum(0.3, 0.26, 0.05, Vector3(0, 0.82, 0.8), GREEN, false, 14, Vector3(75, 0, 0))


static func btr_gun(kit: Kit) -> void:
	kit.bevel(Vector3(0.36, 0.32, 0.5), Vector3(0, 0, -0.35), DARK, 0.04)
	_tube(kit, 0.09, 0.07, 0.35, Vector3(0, 0, -0.55), STEEL, 10)
	_tube(kit, 0.05, 0.042, 1.3, Vector3(0, 0, -0.85), STEEL, 10)
	for i in 5:
		_tube(kit, 0.058, 0.058, 0.03, Vector3(0, 0, -0.98 - i * 0.09), BLACK, 10)
	# Loa giảm giật xẻ rãnh.
	_tube(kit, 0.05, 0.085, 0.05, Vector3(0, 0, -2.0), STEEL, 10)
	_tube(kit, 0.085, 0.08, 0.22, Vector3(0, 0, -2.05), STEEL, 10)
	for z: float in [-2.11, -2.19]:
		kit.box(Vector3(0.18, 0.05, 0.03), Vector3(0, 0, z), BLACK, false)
	_tube(kit, 0.05, 0.0, 0.002, Vector3(0, 0, -2.272), BLACK, 10)
	_tube(kit, 0.028, 0.025, 0.7, Vector3(0.14, 0.04, -0.55), BLACK, 8)
	kit.box(Vector3(0.12, 0.2, 0.3), Vector3(-0.23, -0.02, -0.3), GREEN, false)


# --- Trực thăng ---

## Mặt cắt tám cạnh thuôn tròn của thân trực thăng.
static func _oval(z: float, half: float, low: float, top: float) -> Array:
	var middle := (low + top) / 2.0
	var tall := (top - low) / 2.0
	var ring := []
	for point: Vector2 in [Vector2(0.55, -1.0), Vector2(1.0, -0.5), Vector2(1.0, 0.45), Vector2(0.62, 1.0), Vector2(-0.62, 1.0), Vector2(-1.0, 0.45), Vector2(-1.0, -0.5), Vector2(-0.55, -1.0)]:
		ring.append(Vector3(point.x * half, middle + point.y * tall, z))
	return ring


static func heli_body(kit: Kit) -> void:
	var paint := Color(0.25, 0.3, 0.21, 0.85)
	var belly := Color(0.34, 0.37, 0.36, 0.85)
	# Mũi và bồn lái hở, rồi khoang chở quân, rồi đuôi thuôn dần.
	kit.hull([_oval(-3.85, 0.2, 0.62, 0.92), _oval(-3.55, 0.48, 0.46, 1.08), _oval(-2.95, 0.74, 0.38, 1.18), _oval(-1.0, 0.92, 0.32, 1.2)], paint)
	kit.hull([_oval(-1.05, 0.93, 0.32, 2.26), _oval(-0.4, 0.98, 0.3, 2.34), _oval(1.7, 0.98, 0.3, 2.34), _oval(2.6, 0.78, 0.62, 2.32), _oval(3.5, 0.46, 1.32, 2.28),
			_oval(5.2, 0.28, 1.72, 2.26), _oval(6.7, 0.17, 1.98, 2.3)], paint)
	kit.hull([_oval(-2.6, 0.6, 0.29, 0.5), _oval(-1.0, 0.76, 0.24, 0.5), _oval(1.7, 0.78, 0.24, 0.5), _oval(2.4, 0.55, 0.42, 0.6)], belly)
	# Khung kính buồng lái, vài mảnh kính vỡ còn dính.
	kit.box(Vector3(1.0, 0.07, 1.1), Vector3(0, 2.28, -1.45), paint.darkened(0.1), false)
	for side: float in [-1.0, 1.0]:
		var front := Vector3(side * 0.42, 1.14, -3.05)
		var brow := Vector3(side * 0.44, 2.28, -1.98)
		kit.beam(front, brow, 0.07, DARK)
		kit.beam(Vector3(side * 0.8, 1.12, -2.35), brow, 0.055, DARK)
		kit.beam(Vector3(side * 0.88, 1.12, -1.5), Vector3(side * 0.5, 2.28, -1.4), 0.055, DARK)
		kit.beam(front, Vector3(side * 0.88, 1.16, -1.0), 0.06, DARK)
		var pane := func(points: Array) -> void: kit.add_sheet(points, Color(0.32, 0.42, 0.46, 0.5))
		pane.call([Vector3(side * 0.86, 1.16, -1.42), Vector3(side * 0.9, 1.16, -1.06), Vector3(side * 0.6, 2.2, -1.06), Vector3(side * 0.53, 2.2, -1.36)])
		pane.call([front + Vector3(side * 0.03, 0, 0.05), Vector3(side * 0.76, 1.14, -2.4), Vector3(side * 0.62, 1.52, -2.3), front.lerp(brow, 0.24)])
		pane.call([brow + Vector3(0, -0.05, 0.06), brow + Vector3(side * 0.06, -0.3, 0.02), brow + Vector3(side * 0.05, -0.22, 0.35)])
	kit.beam(Vector3(-0.42, 1.14, -3.05), Vector3(0.42, 1.14, -3.05), 0.06, DARK)
	kit.beam(Vector3(-0.44, 2.27, -1.98), Vector3(0.44, 2.27, -1.98), 0.06, DARK)
	kit.beam(Vector3(0, 1.14, -3.07), Vector3(0, 2.27, -2.0), 0.04, DARK)
	kit.hull([[Vector3(-0.5, 1.12, -2.95), Vector3(0.5, 1.12, -2.95), Vector3(0.5, 1.12, -2.55), Vector3(-0.5, 1.12, -2.55)],
			[Vector3(-0.42, 1.3, -2.8), Vector3(0.42, 1.3, -2.8), Vector3(0.42, 1.36, -2.62), Vector3(-0.42, 1.36, -2.62)]], BLACK)
	for x: float in [-0.25, 0.0, 0.25]:
		kit.box(Vector3(0.1, 0.07, 0.01), Vector3(x, 1.24, -2.572), Color(0.3, 0.9, 0.5, 0.0), false, Vector3(-18, 0, 0))
	# Miệng cá mập ở mũi, nằm sát mặt phẳng hông giữa hai mặt cắt đầu.
	for side: float in [-1.0, 1.0]:
		var jaw := func(t: float, y: float, lift := 0.0) -> Vector3:
			return Vector3(side * (lerpf(0.508, 0.755, t) + lift), y, lerpf(-3.52, -2.95, t))
		kit.add_sheet([jaw.call(0.0, 0.7), jaw.call(0.3, 0.61), jaw.call(0.85, 0.6), jaw.call(1.0, 0.72), jaw.call(0.75, 0.82), jaw.call(0.3, 0.84), jaw.call(0.0, 0.78)], Color(0.5, 0.05, 0.04))
		for i in 6:
			var t := 0.05 + i * 0.145
			kit.add_sheet([jaw.call(t, 0.8, 0.008), jaw.call(t + 0.13, 0.8, 0.008), jaw.call(t + 0.065, 0.715, 0.008)], BONE)
			kit.add_sheet([jaw.call(t + 0.04, 0.64, 0.008), jaw.call(t + 0.16, 0.64, 0.008), jaw.call(t + 0.1, 0.705, 0.008)], BONE)
		kit.add_sheet([jaw.call(0.42, 0.88, 0.004), jaw.call(0.8, 0.87, 0.004), jaw.call(0.84, 0.93, 0.004), jaw.call(0.6, 0.945, 0.004)], BONE)
		kit.add_sheet([jaw.call(0.6, 0.88, 0.01), jaw.call(0.72, 0.88, 0.01), jaw.call(0.72, 0.935, 0.01), jaw.call(0.62, 0.935, 0.01)], BLACK)
	# Động cơ đôi trên nóc: cửa hút lưới tròn, ống xả chĩa ra hông.
	kit.hull([_oval(-0.55, 0.62, 2.2, 2.66), _oval(-0.25, 0.7, 2.2, 2.8), _oval(1.5, 0.66, 2.2, 2.84), _oval(2.7, 0.3, 2.2, 2.5)], paint.darkened(0.08))
	for side: float in [-1.0, 1.0]:
		_tube(kit, 0.25, 0.23, 0.35, Vector3(side * 0.36, 2.56, -0.45), DARK, 14)
		_tube(kit, 0.19, 0.08, 0.002, Vector3(side * 0.36, 2.56, -0.802), BLACK, 14)
		_tube(kit, 0.09, 0.02, 0.16, Vector3(side * 0.36, 2.56, -0.78), STEEL, 10)
		kit.frustum(0.2, 0.18, 0.4, Vector3(side * 0.55, 2.5, 1.35), STEEL.darkened(0.2), false, 12, Vector3(35, 0, -90.0 * side))
		var tip := Vector3(side * 0.55, 2.5, 1.35) + Basis.from_euler(Vector3(deg_to_rad(35), 0, deg_to_rad(-90.0 * side))) * Vector3(0, 0.402, 0)
		kit.frustum(0.14, 0.0, 0.002, tip, BLACK, false, 12, Vector3(35, 0, -90.0 * side))
		# Cửa khoang có ô kính tròn, khe cửa, tay nắm.
		for x: float in [-0.15, 0.85]:
			kit.box(Vector3(0.015, 1.05, 0.025), Vector3(side * 0.982, 1.28, x), BLACK, false)
		for z: float in [0.12, 0.6, 1.25]:
			kit.frustum(0.17, 0.15, 0.012, Vector3(side * 0.978, 1.52, z), DARK, false, 10, Vector3(0, 0, -90.0 * side))
			kit.frustum(0.12, 0.11, 0.012, Vector3(side * 0.986, 1.52, z), GLASS, false, 10, Vector3(0, 0, -90.0 * side))
		kit.box(Vector3(0.03, 0.03, 0.14), Vector3(side * 0.99, 1.2, 0.72), STEEL, false)
		_patch(kit, Vector3(side * 0.984, 1.0, 1.2), Vector3.BACK, Vector3.UP, 0.26, BROWN)
		_patch(kit, Vector3(side * 0.984, 1.25, -0.3), Vector3.BACK, Vector3.UP, 0.2, DARK)
		# Cánh cụt chúc xuống: thùng rốc két và tên lửa.
		var root := Vector3(side * 0.9, 1.55, 0.7)
		var end := Vector3(side * 2.35, 1.22, 0.8)
		kit.hull([[root + Vector3(0, -0.07, -0.55), root + Vector3(0, 0.05, -0.5), root + Vector3(0, 0.05, 0.4), root + Vector3(0, -0.03, 0.5)],
				[end + Vector3(0, -0.04, -0.3), end + Vector3(0, 0.02, -0.28), end + Vector3(0, 0.02, 0.28), end + Vector3(0, -0.02, 0.32)]], paint.darkened(0.05))
		for pod: Array in [[1.4, 1.4], [1.95, 1.27]]:
			kit.box(Vector3(0.08, 0.2, 0.5), Vector3(side * pod[0], pod[1] - 0.05, 0.72), DARK, false)
			var at := Vector3(side * pod[0], pod[1] - 0.33, 1.35)
			_tube(kit, 0.12, 0.2, 0.2, at, DARK, 12)
			_tube(kit, 0.2, 0.2, 1.1, at + Vector3(0, 0, -0.2), GREEN, 12)
			_tube(kit, 0.2, 0.17, 0.08, at + Vector3(0, 0, -1.3), DARK, 12)
			for i in 7:
				var turn := Vector2.ZERO if i == 6 else Vector2.UP.rotated(i * TAU / 6.0) * 0.105
				_tube(kit, 0.036, 0.0, 0.003, at + Vector3(turn.x, turn.y, -1.382), BLACK, 7)
		_tube(kit, 0.07, 0.07, 1.2, Vector3(side * 2.38, 1.1, 1.3), Color(0.75, 0.76, 0.74), 8)
		_tube(kit, 0.07, 0.01, 0.2, Vector3(side * 2.38, 1.1, 0.1), EYE.darkened(0.6), 8)
		for turn: float in [45.0, 135.0]:
			kit.box(Vector3(0.34, 0.012, 0.18), Vector3(side * 2.38, 1.1, 1.18), STEEL, false, Vector3(0, 0, turn))
		# Càng sau, cánh đuôi ngang.
		kit.beam(Vector3(side * 0.7, 0.62, 1.55), Vector3(side * 1.12, 0.3, 1.75), 0.09, DARK)
		wheel(kit, side * 1.26, 1.75, 0.3, 0.2, 0.0, DARK)
		kit.hull([[Vector3(side * 0.18, 2.0, 5.45), Vector3(side * 0.18, 2.06, 5.5), Vector3(side * 0.18, 2.04, 6.1)], [Vector3(side * 1.2, 2.02, 5.75), Vector3(side * 1.2, 2.05, 5.78), Vector3(side * 1.2, 2.04, 6.12)]], paint.darkened(0.08))
		_splatter(kit, Vector3(side * 0.984, 0.95, 0.35), Vector3.BACK, Vector3.UP, 0.15)
	# Càng trước.
	kit.beam(Vector3(0, 0.45, -2.45), Vector3(0, 0.25, -2.5), 0.09, DARK)
	for side: float in [-1.0, 1.0]:
		wheel(kit, side * 0.17, -2.5, 0.22, 0.13, 0.0, DARK)
	# Tháp súng bốn nòng dưới cằm và mắt ngắm.
	kit.add_blob(Basis.from_scale(Vector3(0.24, 0.2, 0.26)), Vector3(0, 0.44, -3.25), DARK, 1)
	for spot: Vector2 in [Vector2(-0.04, -0.04), Vector2(0.04, -0.04), Vector2(-0.04, 0.04), Vector2(0.04, 0.04)]:
		_tube(kit, 0.024, 0.022, 0.75, Vector3(spot.x, 0.42 + spot.y, -3.42), STEEL, 6)
	for z: float in [-3.75, -4.1]:
		_tube(kit, 0.08, 0.08, 0.03, Vector3(0, 0.42, z), BLACK, 10)
	kit.add_blob(Basis.from_scale(Vector3(0.12, 0.12, 0.12)), Vector3(0.36, 0.42, -3.05), BLACK, 1)
	_tube(kit, 0.06, 0.05, 0.02, Vector3(0.36, 0.42, -3.16), EYE, 8)
	# Đuôi đứng vát ra sau, đèn, ăng-ten, trục rô-to.
	kit.hull([[Vector3(-0.09, 2.1, 5.9), Vector3(0.09, 2.1, 5.9), Vector3(0.05, 2.1, 6.95), Vector3(-0.05, 2.1, 6.95)], [Vector3(-0.06, 3.35, 6.6), Vector3(0.06, 3.35, 6.6), Vector3(0.03, 3.35, 7.15), Vector3(-0.03, 3.35, 7.15)]], paint)
	kit.hull([[Vector3(-0.065, 3.02, 6.42), Vector3(0.065, 3.02, 6.42), Vector3(0.045, 3.02, 7.12), Vector3(-0.045, 3.02, 7.12)], [Vector3(-0.065, 3.22, 6.52), Vector3(0.065, 3.22, 6.52), Vector3(0.045, 3.22, 7.14), Vector3(-0.045, 3.22, 7.14)]], Color(0.55, 0.08, 0.06))
	kit.box(Vector3(0.05, 0.05, 0.05), Vector3(0, 3.38, 6.9), EYE, false)
	kit.box(Vector3(0.2, 0.09, 0.09), Vector3(0.1, 2.5, 6.6), DARK, false)
	kit.beam(Vector3(0, 2.3, 3.4), Vector3(0, 2.75, 4.2), 0.02, BLACK)
	kit.beam(Vector3(0, 2.75, 4.2), Vector3(0, 3.0, 6.5), 0.008, BLACK)
	kit.frustum(0.2, 0.1, 0.3, Vector3(0, 2.7, 0.2), STEEL, false, 10)
	kit.box(Vector3(0.03, 0.3, 0.14), Vector3(0, 0.18, 2.2), DARK, false, Vector3(25, 0, 0))


## Năm lá cánh vặn nhẹ, đầu sơn vàng, có khớp và tay điều khiển.
static func heli_rotor(kit: Kit) -> void:
	kit.frustum(0.22, 0.17, 0.12, Vector3(0, -0.05, 0), STEEL, false, 10)
	kit.frustum(0.12, 0.04, 0.12, Vector3(0, 0.07, 0), DARK, false, 10)
	for i in 5:
		var blade := Kit.new()
		blade.box(Vector3(0.12, 0.08, 0.55), Vector3(0, 0, -0.4), STEEL, false)
		blade.beam(Vector3(0.12, -0.16, -0.12), Vector3(0.12, 0.0, -0.55), 0.03, STEEL)
		var ring := func(z: float, chord: float, twist: float, drop: float) -> Array:
			return [Vector3(-chord * 0.35, twist, z), Vector3(-chord * 0.1, twist * 0.4 + 0.022, z), Vector3(chord * 0.65, -twist, z), Vector3(-chord * 0.1, twist * 0.4 - 0.016, z)].map(
					func(point: Vector3) -> Vector3: return point + Vector3(0, drop, 0))
		blade.hull([ring.call(-0.6, 0.24, 0.035, 0.0), ring.call(-1.1, 0.36, 0.035, 0.0), ring.call(-4.35, 0.34, 0.012, -0.1)], DARK)
		blade.hull([ring.call(-4.35, 0.34, 0.012, -0.1), ring.call(-4.8, 0.2, 0.01, -0.12)], YELLOW)
		kit.put(blade, Transform3D(Basis(Vector3.UP, i * TAU / 5.0), Vector3.ZERO))


## Quay quanh trục X.
static func heli_tail_rotor(kit: Kit) -> void:
	_drum(kit, 0.09, 0.14, Vector3.ZERO, STEEL, 8)
	for i in 4:
		var blade := Kit.new()
		blade.hull([[Vector3(0.02, 0.08, -0.05), Vector3(0.0, 0.08, 0.07), Vector3(-0.02, 0.08, 0.05)], [Vector3(0.02, 0.62, -0.08), Vector3(0.0, 0.62, 0.08), Vector3(-0.015, 0.62, 0.05)]], DARK)
		blade.hull([[Vector3(0.02, 0.62, -0.08), Vector3(0.0, 0.62, 0.08), Vector3(-0.015, 0.62, 0.05)], [Vector3(0.01, 0.76, -0.06), Vector3(0.0, 0.76, 0.07), Vector3(-0.01, 0.76, 0.04)]], YELLOW)
		kit.put(blade, Transform3D(Basis(Vector3.RIGHT, i * TAU / 4.0), Vector3.ZERO))
