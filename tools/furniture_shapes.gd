extends RefCounted
## Hình đồ đạc trong nhà, dựng bằng Kit. Mặt trước hướng +Z, gốc ở giữa đáy, cỡ khớp với khối va chạm cũ.
## Món mở được có hai hình: `kit` lúc đóng và `kit.frame` lúc mở; phần chung vẽ vào cả hai.

const Kit := preload("res://tools/kit.gd")
const WOOD := Color(0.45, 0.31, 0.2, Kit.LOOK_GRAIN)
const DARK := Color(0.16, 0.16, 0.18)
const STEEL := Color(0.5, 0.52, 0.54, Kit.LOOK_METAL)
const BRASS := Color(0.62, 0.5, 0.26, Kit.LOOK_METAL)
const PAPER := Color(0.86, 0.84, 0.76)
const LEAF := Color(0.26, 0.42, 0.2)


# --- Chi tiết dùng chung ---

## Bốn chân thuôn dưới mặt bàn; `top` là độ cao mặt dưới của bàn.
static func legs(kit: Kit, size: Vector2, top: float, thick: float, color: Color) -> void:
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var at := Vector3(x * (size.x / 2.0 - thick), 0, z * (size.y / 2.0 - thick))
			var half := thick / 2.0
			var ring := func(y: float, r: float) -> Array:
				return [at + Vector3(-r, y, -r), at + Vector3(r, y, -r), at + Vector3(r, y, r), at + Vector3(-r, y, r)]
			kit.hull([ring.call(0.0, half * 0.65), ring.call(top - 0.12, half), ring.call(top, half)], color)


## Tấm cửa có ô lõm: khung nổi quanh mép và ván giữa vát cạnh.
static func panel_door(kit: Kit, size: Vector3, at: Vector3, color: Color, panels := 1) -> void:
	kit.add_box(size, at, color)
	var rail := minf(size.x * 0.14, 0.07)
	var face := at + Vector3(0, 0, size.z / 2.0 + 0.004)
	var back: Array[Vector3] = [Vector3.FORWARD]
	for x: float in [-1.0, 1.0]:
		kit.add_box(Vector3(rail, size.y, 0.012), face + Vector3(x * (size.x - rail) / 2.0, 0, 0), color.lightened(0.06), Basis.IDENTITY, back)
	var step := (size.y - rail) / panels
	for i in panels + 1:
		kit.add_box(Vector3(size.x - rail * 2.0, rail, 0.012), face + Vector3(0, -size.y / 2.0 + rail / 2.0 + i * step, 0), color.lightened(0.06), Basis.IDENTITY, back)
	for i in panels:
		var middle := -size.y / 2.0 + rail / 2.0 + (i + 0.5) * step
		kit.bevel(Vector3(size.x - rail * 2.0 - 0.05, step - rail - 0.05, 0.016), face + Vector3(0, middle, -0.002), color.darkened(0.06), 0.012)


static func knob(kit: Kit, at: Vector3, color := BRASS) -> void:
	kit.frustum(0.009, 0.009, 0.02, at, color, false, 6, Vector3(90, 0, 0))
	kit.frustum(0.014, 0.02, 0.012, at + Vector3(0, 0, 0.018), color, false, 8, Vector3(90, 0, 0))


## Tay nắm thanh, hai chốt. `along` là nửa chiều dài.
static func handle(kit: Kit, at: Vector3, along: Vector3, color := STEEL) -> void:
	var out := Vector3(0, 0, 0.035)
	kit.beam(at - along + out, at + along + out, 0.016, color)
	for side: float in [-0.8, 0.8]:
		kit.beam(at + along * side, at + along * side + out, 0.012, color)


static func can(kit: Kit, at: Vector3, radius: float, height: float, color: Color, has_lid := true) -> void:
	kit.frustum(radius, radius, height, at, color, false, 8 if has_lid else 6)
	if has_lid:
		kit.frustum(radius * 0.88, radius * 0.88, 0.006, at + Vector3(0, height, 0), STEEL, false, 8)


static func bottle(kit: Kit, at: Vector3, radius: float, height: float, color: Color) -> void:
	kit.frustum(radius, radius, height * 0.62, at, color, false, 6)
	kit.frustum(radius, radius * 0.38, height * 0.2, at + Vector3(0, height * 0.62, 0), color, false, 6)
	kit.frustum(radius * 0.42, radius * 0.42, height * 0.18, at + Vector3(0, height * 0.82, 0), color.darkened(0.45), false, 5)


static func book(kit: Kit, size: Vector3, at: Vector3, color: Color, turn := 0.0) -> void:
	kit.box(size, at, color, false, Vector3(0, turn, 0))
	kit.box(size * Vector3(0.96, 0.7, 1.0), at + Basis(Vector3.UP, deg_to_rad(turn)) * Vector3(size.x * 0.03, 0, 0.004), PAPER, false, Vector3(0, turn, 0))


## Lá cong: hai khúc, gập xuống ở ngọn, thấy được từ hai mặt.
static func frond(kit: Kit, root: Vector3, turn: float, reach: float, rise: float, width: float, color: Color) -> void:
	var out := Vector3(cos(turn), 0, sin(turn))
	var side := Vector3(-out.z, 0, out.x) * width / 2.0
	var bend := root + out * reach * 0.45 + Vector3(0, rise, 0)
	var tip := root + out * reach + Vector3(0, rise * 0.72, 0)
	kit.add_sheet([root - side * 0.3, root + side * 0.3, bend + side, bend - side], color)
	kit.add_sheet([bend - side, bend + side, tip], color.lightened(0.1))


static func _both(kit: Kit) -> Array:
	return [kit, kit.frame]


# --- Đồ lục được ---

static func wardrobe(kit: Kit) -> void:
	kit.hollow(Vector3(0.95, 1.9, 0.5), WOOD, 2)
	kit.add_box(Vector3(0.93, 1.8, 0.48), Vector3(0, 0.95, 0), WOOD)
	for target in _both(kit):
		target.bevel(Vector3(1.03, 0.09, 0.57), Vector3(0, 1.93, 0.01), WOOD.darkened(0.12), 0.03)
		target.bevel(Vector3(0.99, 0.1, 0.54), Vector3(0, 0.05, 0.01), WOOD.darkened(0.2), 0.02)
	# Áo treo và chồng chăn thấy lúc mở.
	kit.frame.beam(Vector3(-0.42, 1.76, 0), Vector3(0.42, 1.76, 0), 0.025, STEEL)
	for i in 4:
		var cloth: Color = [Color(0.3, 0.36, 0.46), Color(0.5, 0.26, 0.22), Color(0.42, 0.42, 0.34), Color(0.62, 0.58, 0.5)][i]
		cloth.a = Kit.LOOK_FABRIC
		var x := -0.3 + i * 0.13
		kit.frame.hull([_rect(Vector3(x, 1.36, 0), 0.05, 0.19), _rect(Vector3(x, 1.64, 0), 0.045, 0.19), _rect(Vector3(x, 1.72, 0), 0.02, 0.05)], cloth)
	for x: float in [-0.23, 0.23]:
		kit.flap(func(part: Kit) -> void:
			panel_door(part, Vector3(0.445, 1.76, 0.025), Vector3(x, 0.98, 0.255), WOOD.lightened(0.1), 2)
			knob(part, Vector3(signf(x) * 0.045, 0.98, 0.272)),
			Vector3(signf(x) * 0.445, 0, 0.26), Vector3(0, 105 * signf(x), 0))


## Vòng chữ nhật nằm ngang tâm `at`.
static func _rect(at: Vector3, x: float, z: float) -> Array:
	return [at + Vector3(-x, 0, -z), at + Vector3(x, 0, -z), at + Vector3(x, 0, z), at + Vector3(-x, 0, z)]


static func counter(kit: Kit) -> void:
	var paint := Color(0.6, 0.62, 0.53)
	kit.hollow(Vector3(1.6, 0.86, 0.58), paint, 1)
	kit.add_box(Vector3(1.6, 0.76, 0.58), Vector3(0, 0.48, 0), paint)
	for target in _both(kit):
		target.box(Vector3(1.54, 0.1, 0.5), Vector3(0, 0.05, 0), DARK, false)
		target.bevel(Vector3(1.68, 0.05, 0.68), Vector3(0, 0.885, 0.01), Color(0.3, 0.3, 0.31), 0.012)
		# Bồn rửa lõm giả bằng mặt tối, có viền thép và vòi cong.
		target.bevel(Vector3(0.52, 0.016, 0.42), Vector3(0.42, 0.915, 0.02), STEEL, 0.006)
		target.box(Vector3(0.44, 0.004, 0.34), Vector3(0.42, 0.925, 0.03), STEEL.darkened(0.65), false)
		target.frustum(0.025, 0.02, 0.05, Vector3(0.42, 0.92, -0.2), STEEL, false, 8)
		for piece: Array in [[Vector3(0.42, 0.96, -0.2), Vector3(0.42, 1.14, -0.2)], [Vector3(0.42, 1.14, -0.2), Vector3(0.42, 1.18, -0.12)], [Vector3(0.42, 1.18, -0.12), Vector3(0.42, 1.12, -0.02)]]:
			target.beam(piece[0], piece[1], 0.024, STEEL)
		target.bevel(Vector3(0.34, 0.025, 0.22), Vector3(-0.42, 0.925, 0.08), WOOD.lightened(0.2), 0.008, Vector3(0, 8, 0))
		target.hull([[Vector3(-0.5, 0.94, 0.1), Vector3(-0.32, 0.94, 0.06), Vector3(-0.32, 0.944, 0.06), Vector3(-0.5, 0.944, 0.1)], [Vector3(-0.49, 0.94, 0.13), Vector3(-0.35, 0.94, 0.1), Vector3(-0.35, 0.944, 0.1), Vector3(-0.49, 0.944, 0.13)]], STEEL.lightened(0.2))
		can(target, Vector3(-0.7, 0.91, -0.12), 0.055, 0.16, Color(0.62, 0.24, 0.18))
	for x: float in [-0.52, 0.0, 0.52]:
		var side := -1.0 if x < 0.1 else 1.0
		kit.flap(func(part: Kit) -> void:
			panel_door(part, Vector3(0.49, 0.72, 0.025), Vector3(x, 0.48, 0.302), paint.lightened(0.08))
			handle(part, Vector3(x - side * 0.2, 0.66, 0.318), Vector3(0, 0.07, 0)),
			Vector3(x + side * 0.235, 0, 0.31), Vector3(0, 100 * side, 0))


static func fridge(kit: Kit) -> void:
	var enamel := Color(0.8, 0.82, 0.8, Kit.LOOK_METAL)
	kit.hollow(Vector3(0.7, 1.75, 0.6), Color(0.9, 0.93, 0.95), 4)
	kit.bevel(Vector3(0.7, 1.7, 0.57), Vector3(0, 0.9, -0.03), enamel, 0.025)
	for target in _both(kit):
		target.box(Vector3(0.64, 0.08, 0.5), Vector3(0, 0.04, -0.02), DARK, false)
		for i in 5:
			target.box(Vector3(0.5, 0.008, 0.01), Vector3(0, 0.02 + i * 0.013, 0.235), STEEL.darkened(0.3), false)
	for i in 9:
		var at := Vector3(-0.22 + (i % 3) * 0.2, [0.1, 0.48, 0.86][i / 3], 0.05)
		if i % 2 == 0:
			bottle(kit.frame, at, 0.035, 0.24, [Color(0.25, 0.45, 0.3), Color(0.55, 0.3, 0.2), Color(0.75, 0.72, 0.6)][i / 3])
		else:
			can(kit.frame, at, 0.04, 0.12, Color(0.62, 0.3, 0.24))
	for door: Array in [[0.63, 1.1, 0.95], [1.475, 0.54, 1.33]]:
		kit.flap(func(part: Kit) -> void:
			part.bevel(Vector3(0.7, door[1], 0.065), Vector3(0, door[0], 0.297), enamel.lightened(0.04), 0.022)
			part.box(Vector3(0.62, door[1] - 0.08, 0.02), Vector3(0, door[0], 0.257), Color(0.86, 0.88, 0.88), false)
			for y: float in [-0.25, 0.15]:
				part.box(Vector3(0.56, 0.07, 0.06), Vector3(0, door[0] + y * door[1], 0.225), Color(0.7, 0.76, 0.8), false)
			handle(part, Vector3(-0.28, door[2], 0.328), Vector3(0, 0.16 if door[1] > 1.0 else 0.09, 0))
			# Giấy nhớ và nam châm.
			if door[1] < 1.0:
				part.box(Vector3(0.14, 0.18, 0.004), Vector3(0.1, 1.5, 0.332), PAPER, false, Vector3(0, 0, 5))
				part.box(Vector3(0.09, 0.09, 0.004), Vector3(0.23, 1.41, 0.332), Color(0.85, 0.75, 0.3), false, Vector3(0, 0, -7))
				part.box(Vector3(0.025, 0.025, 0.01), Vector3(0.1, 1.58, 0.336), Color(0.7, 0.2, 0.15), false)
			else:
				part.box(Vector3(0.12, 0.025, 0.004), Vector3(0.2, 1.1, 0.331), STEEL, false),
			Vector3(0.35, 0, 0.297), Vector3(0, 110 if door[1] > 1.0 else 65, 0))


static func shelf(kit: Kit) -> void:
	kit.frame = Kit.new()
	var pulled := []
	for y: float in [0.12, 0.62, 1.12]:
		for i in 7:
			var side := 0.18 if i % 2 == 0 else -0.18
			var entry := [Vector3(-0.78 + i * 0.26, y + 0.03, side), Color.from_hsv(fmod(i * 0.17 + y, 1.0), 0.5, 0.58), i + roundi(y * 2.0)]
			if i == 2 or (i == 4 and y > 0.5):
				pulled.append(entry)
				continue
			for target in _both(kit):
				_goods(target, entry[0], entry[1], entry[2])
	for target in _both(kit):
		target.box(Vector3(1.86, 1.62, 0.03), Vector3(0, 0.87, 0), STEEL.darkened(0.12), false)
		target.bevel(Vector3(1.92, 0.06, 0.12), Vector3(0, 1.69, 0), STEEL.darkened(0.3), 0.015)
		target.box(Vector3(1.86, 0.1, 0.6), Vector3(0, 0.05, 0), DARK, false)
		for x: float in [-0.94, 0.94]:
			target.box(Vector3(0.04, 1.68, 0.09), Vector3(x, 0.84, 0), STEEL.darkened(0.3), false)
		for y: float in [0.12, 0.62, 1.12]:
			target.box(Vector3(1.88, 0.03, 0.7), Vector3(0, y + 0.01, 0), STEEL, false)
			for side: float in [-1.0, 1.0]:
				# Nẹp giá, tay đỡ dưới kệ.
				target.box(Vector3(1.88, 0.05, 0.012), Vector3(0, y, side * 0.352), Color(0.62, 0.2, 0.15), false)
				for i in 4:
					target.box(Vector3(0.09, 0.034, 0.004), Vector3(-0.68 + i * 0.45, y, side * 0.36), PAPER, false)
				if y > 0.2 and side > 0.0:
					for x: float in [-0.92, 0.92]:
						target.add_sheet([Vector3(x, y, 0), Vector3(x, y, side * 0.32), Vector3(x, y - 0.12, 0)], STEEL.darkened(0.3))
	for entry: Array in pulled:
		kit.flap(func(part: Kit) -> void: _goods(part, entry[0], entry[1], entry[2]), entry[0], Vector3(0, 38, 0), Vector3(0.05, 0, 0.1))


## Hàng trên kệ: hộp giấy có nhãn, lon chồng, chai.
static func _goods(kit: Kit, at: Vector3, color: Color, kind: int) -> void:
	match kind % 3:
		0:
			var size := Vector3(0.17, 0.24 + 0.02 * (kind % 4), 0.09)
			kit.box(size, at + Vector3(0, size.y / 2.0, 0), color, false)
			for side: float in [-1.0, 1.0]:
				kit.box(Vector3(0.12, 0.09, 0.004), at + Vector3(0, size.y * 0.55, side * 0.046), PAPER, false)
		1:
			for x: float in [-0.045, 0.045]:
				can(kit, at + Vector3(x, 0, 0), 0.042, 0.11, color, false)
			can(kit, at + Vector3(0, 0.116, 0), 0.042, 0.11, color.lightened(0.12), false)
		2:
			for x: float in [-0.045, 0.05]:
				bottle(kit, at + Vector3(x, 0, 0.01), 0.038, 0.27, color)


static func locker(kit: Kit) -> void:
	var paint := Color(0.3, 0.38, 0.45, Kit.LOOK_METAL)
	kit.hollow(Vector3(1.2, 1.85, 0.5), paint, 1)
	kit.add_box(Vector3(1.2, 1.77, 0.48), Vector3(0, 0.965, 0), paint)
	for target in _both(kit):
		target.bevel(Vector3(1.24, 0.05, 0.54), Vector3(0, 1.87, 0), paint.darkened(0.2), 0.02)
		for x: float in [-0.55, 0.55]:
			for z: float in [-0.2, 0.2]:
				target.box(Vector3(0.06, 0.08, 0.06), Vector3(x, 0.04, z), DARK, false)
	for x: float in [-0.2, 0.2]:
		kit.frame.box(Vector3(0.03, 1.8, 0.46), Vector3(x, 0.93, 0), paint.darkened(0.2), false)
	for x: float in [-0.4, 0.0, 0.4]:
		kit.flap(func(part: Kit) -> void:
			part.bevel(Vector3(0.385, 1.74, 0.026), Vector3(x, 0.965, 0.255), paint.lightened(0.08), 0.008)
			for base: float in [1.55, 0.3]:
				for i in 5:
					part.box(Vector3(0.2, 0.011, 0.014), Vector3(x, base + i * 0.035, 0.267), DARK, false, Vector3(28, 0, 0))
			part.box(Vector3(0.1, 0.05, 0.004), Vector3(x, 1.46, 0.27), PAPER, false)
			part.bevel(Vector3(0.05, 0.14, 0.018), Vector3(x + 0.13, 0.98, 0.272), DARK, 0.006)
			part.box(Vector3(0.016, 0.08, 0.02), Vector3(x + 0.13, 0.98, 0.288), STEEL.lightened(0.15), false)
			for y: float in [0.35, 0.98, 1.6]:
				part.box(Vector3(0.014, 0.09, 0.016), Vector3(x - 0.19, y, 0.268), STEEL, false),
			Vector3(x - 0.18, 0, 0.255), Vector3(0, -100.0 + x * 60.0, 0))


static func medical_cabinet(kit: Kit) -> void:
	var white := Color(0.84, 0.86, 0.85, Kit.LOOK_METAL)
	var red := Color(0.75, 0.15, 0.15)
	kit.hollow(Vector3(0.9, 1.64, 0.4), white, 3)
	kit.add_box(Vector3(0.9, 1.6, 0.38), Vector3(0, 0.86, 0), white)
	for target in _both(kit):
		target.bevel(Vector3(0.94, 0.05, 0.44), Vector3(0, 1.68, 0), white.darkened(0.12), 0.018)
		target.box(Vector3(0.84, 0.06, 0.34), Vector3(0, 0.03, 0), DARK, false)
	for i in 9:
		var at := Vector3(-0.28 + (i % 3) * 0.27, [0.05, 0.44, 0.86][i / 3], 0.04)
		var color: Color = [Color(0.72, 0.36, 0.14), Color(0.9, 0.88, 0.8), Color(0.3, 0.5, 0.65)][(i + i / 3) % 3]
		if i % 2:
			bottle(kit.frame, at, 0.042, 0.2, color)
		else:
			kit.frame.box(Vector3(0.15, 0.1, 0.1), at + Vector3(0, 0.05, 0), color, false)
			kit.frame.box(Vector3(0.05, 0.015, 0.004), at + Vector3(0, 0.05, 0.052), red, false)
			kit.frame.box(Vector3(0.015, 0.05, 0.004), at + Vector3(0, 0.05, 0.052), red, false)
	kit.flap(func(part: Kit) -> void:
		part.bevel(Vector3(0.86, 1.56, 0.028), Vector3(0, 0.86, 0.206), white.lightened(0.04), 0.01)
		part.bevel(Vector3(0.7, 0.62, 0.014), Vector3(0, 0.42, 0.22), white.darkened(0.05), 0.006)
		part.frustum(0.2, 0.2, 0.008, Vector3(0, 1.22, 0.219), Color(0.95, 0.95, 0.93), false, 16, Vector3(90, 0, 0))
		part.box(Vector3(0.28, 0.09, 0.012), Vector3(0, 1.22, 0.23), red, false)
		part.box(Vector3(0.09, 0.28, 0.012), Vector3(0, 1.22, 0.23), red, false)
		handle(part, Vector3(0.36, 0.88, 0.22), Vector3(0, 0.09, 0))
		for y: float in [0.3, 1.4]:
			part.frustum(0.012, 0.012, 0.1, Vector3(-0.43, y, 0.215), STEEL, false, 6),
		Vector3(-0.42, 0, 0.21), Vector3(0, -112, 0))


static func workbench(kit: Kit, drawer: Callable) -> void:
	var red := Color(0.55, 0.2, 0.15, Kit.LOOK_METAL)
	# Mặt bàn ghép ba tấm gỗ dày.
	for i in 3:
		kit.bevel(Vector3(1.8, 0.08, 0.23), Vector3(0, 0.88, -0.235 + i * 0.235), WOOD.darkened(0.06 * (i % 2)), 0.012)
	for x: float in [-0.82, 0.82]:
		for z: float in [-0.27, 0.27]:
			kit.box(Vector3(0.09, 0.84, 0.09), Vector3(x, 0.42, z), WOOD.darkened(0.15), false)
	kit.box(Vector3(1.56, 0.32, 0.56), Vector3(0, 0.68, 0), red, false)
	kit.box(Vector3(1.6, 0.04, 0.54), Vector3(0, 0.2, 0), WOOD.darkened(0.1), false)
	# Thùng sơn, hộp đồ nghề ở tầng dưới.
	can(kit, Vector3(-0.55, 0.22, 0.05), 0.11, 0.24, Color(0.35, 0.42, 0.5))
	can(kit, Vector3(-0.28, 0.22, -0.05), 0.09, 0.2, Color(0.62, 0.55, 0.3))
	kit.bevel(Vector3(0.44, 0.18, 0.24), Vector3(0.4, 0.31, 0.05), red.darkened(0.1), 0.02)
	kit.beam(Vector3(0.28, 0.43, 0.05), Vector3(0.52, 0.43, 0.05), 0.02, DARK)
	# Ê tô.
	kit.bevel(Vector3(0.16, 0.05, 0.2), Vector3(-0.6, 0.945, 0.16), STEEL.darkened(0.3), 0.015)
	kit.bevel(Vector3(0.2, 0.12, 0.07), Vector3(-0.6, 1.02, 0.12), STEEL.darkened(0.2), 0.02)
	kit.bevel(Vector3(0.2, 0.12, 0.05), Vector3(-0.6, 1.02, 0.24), STEEL.darkened(0.2), 0.02)
	kit.frustum(0.018, 0.018, 0.2, Vector3(-0.6, 0.99, 0.22), STEEL, false, 7, Vector3(90, 0, 0))
	kit.beam(Vector3(-0.68, 0.99, 0.41), Vector3(-0.52, 0.99, 0.41), 0.014, STEEL)
	# Búa, cờ lê, đinh.
	kit.beam(Vector3(0.1, 0.935, 0.1), Vector3(0.36, 0.935, 0.2), 0.028, WOOD.lightened(0.2))
	kit.bevel(Vector3(0.05, 0.045, 0.14), Vector3(0.38, 0.945, 0.208), STEEL.darkened(0.15), 0.012, Vector3(0, -21, 0))
	kit.beam(Vector3(0.48, 0.928, -0.12), Vector3(0.68, 0.928, 0.02), 0.02, STEEL)
	kit.frustum(0.032, 0.032, 0.014, Vector3(0.7, 0.92, 0.035), STEEL, false, 6)
	kit.frustum(0.05, 0.055, 0.08, Vector3(0.15, 0.92, -0.2), Color(0.35, 0.42, 0.3), false, 9)
	for x: float in [-0.4, 0.4]:
		drawer.call(kit, Vector3(0.74, 0.22, 0.4), Vector3(x, 0.68, 0.285), red.lightened(0.08), 0.26 if x < 0.0 else 0.0)


static func crate(kit: Kit) -> void:
	var plank := WOOD.lightened(0.1)
	kit.hollow(Vector3(0.96, 0.72, 0.96), plank, 0, true)
	kit.add_box(Vector3(0.94, 0.7, 0.94), Vector3(0, 0.37, 0), plank.darkened(0.45))
	for target in _both(kit):
		for turn in 4:
			var basis := Basis(Vector3.UP, turn * PI / 2.0)
			var back: Array[Vector3] = [Vector3.FORWARD]
			for i in 4:
				target.add_box(Vector3(0.96, 0.165, 0.03), basis * Vector3(0, 0.1 + i * 0.178, 0.48), plank.darkened(0.07 * ((i + turn) % 3)), basis, back)
			for x: float in [-0.44, 0.44]:
				target.add_box(Vector3(0.1, 0.72, 0.03), basis * Vector3(x, 0.37, 0.508), WOOD, basis, back)
				for y: float in [0.1, 0.63]:
					target.add_box(Vector3(0.018, 0.018, 0.008), basis * Vector3(x, y, 0.525), DARK, basis, back)
			target.add_box(Vector3(0.96, 0.075, 0.024), basis * Vector3(0, 0.37, 0.506), WOOD.darkened(0.1), basis * Basis(Vector3.BACK, 0.62), back)
	# Rơm lót bên trong.
	for i in 14:
		var at := Vector3(-0.36 + fposmod(i * 0.37, 0.72), 0.2, -0.36 + fposmod(i * 0.23, 0.72))
		kit.frame.add_blade(at, Vector3(0.03, 0, 0.02), at + Vector3(0.12 * sin(i * 2.0), 0.14, 0.12 * cos(i * 3.0)), Color(0.66, 0.56, 0.3))
	kit.flap(func(part: Kit) -> void:
		for i in 5:
			part.add_box(Vector3(0.198, 0.035, 1.04), Vector3(-0.416 + i * 0.208, 0.755, 0), plank.darkened(0.06 * (i % 3)))
		for z: float in [-0.36, 0.36]:
			part.add_box(Vector3(1.0, 0.03, 0.1), Vector3(0, 0.788, z), WOOD),
		Vector3(0, 0.74, -0.52), Vector3(-72, 0, 0))


static func desk(kit: Kit, drawer: Callable) -> void:
	kit.bevel(Vector3(1.44, 0.05, 0.74), Vector3(0, 0.745, 0), WOOD.lightened(0.12), 0.014)
	for x: float in [-0.5, 0.5]:
		kit.box(Vector3(0.36, 0.66, 0.6), Vector3(x, 0.39, 0), WOOD, false)
		kit.box(Vector3(0.32, 0.06, 0.54), Vector3(x, 0.03, 0), DARK, false)
	kit.box(Vector3(0.66, 0.34, 0.025), Vector3(0, 0.54, -0.24), WOOD.darkened(0.12), false)
	# Đèn bàn, sách, giấy, cốc bút.
	kit.frustum(0.08, 0.07, 0.02, Vector3(-0.55, 0.77, -0.2), DARK, false, 10)
	kit.beam(Vector3(-0.55, 0.78, -0.2), Vector3(-0.6, 1.02, -0.24), 0.016, STEEL)
	kit.beam(Vector3(-0.6, 1.02, -0.24), Vector3(-0.44, 1.16, -0.12), 0.016, STEEL)
	kit.frustum(0.085, 0.035, 0.1, Vector3(-0.42, 1.08, -0.09), Color(0.2, 0.36, 0.28, Kit.LOOK_METAL), false, 10, Vector3(-18, 0, -14))
	book(kit, Vector3(0.18, 0.035, 0.24), Vector3(0.5, 0.79, -0.12), Color(0.5, 0.2, 0.18), 12)
	book(kit, Vector3(0.17, 0.03, 0.22), Vector3(0.49, 0.822, -0.12), Color(0.22, 0.34, 0.46), -6)
	for i in 3:
		kit.box(Vector3(0.2, 0.003, 0.28), Vector3(0.02 + i * 0.03, 0.773 + i * 0.003, 0.06), PAPER.darkened(0.04 * i), false, Vector3(0, i * 14 - 8, 0))
	kit.frustum(0.035, 0.038, 0.09, Vector3(-0.25, 0.77, -0.24), Color(0.3, 0.34, 0.42), false, 8)
	for i in 3:
		kit.beam(Vector3(-0.25, 0.8, -0.24), Vector3(-0.27 + i * 0.03, 0.93, -0.25 + 0.015 * i), 0.008, [Color(0.75, 0.6, 0.2), DARK, Color(0.6, 0.2, 0.18)][i])
	for x: float in [-0.5, 0.5]:
		for y: float in [0.24, 0.54]:
			drawer.call(kit, Vector3(0.32, 0.27, 0.4), Vector3(x, y, 0.3), WOOD.lightened(0.08), 0.28 if x > 0.0 and y > 0.5 else (0.16 if x < 0.0 and y < 0.5 else 0.0))


static func military_crate(kit: Kit) -> void:
	var olive := Color(0.25, 0.3, 0.18, Kit.LOOK_GRAIN)
	kit.hollow(Vector3(1.08, 0.45, 0.58), olive, 0, true)
	kit.bevel(Vector3(1.08, 0.44, 0.58), Vector3(0, 0.225, 0), olive, 0.012)
	for target in _both(kit):
		for x: float in [-0.44, 0.44]:
			for z: float in [-0.3, 0.3]:
				target.box(Vector3(0.09, 0.44, 0.025), Vector3(x, 0.225, z), olive.darkened(0.25), false)
			# Quai dây thừng hai đầu.
			var end := signf(x) * 0.545
			target.box(Vector3(0.03, 0.07, 0.4), Vector3(end, 0.3, 0), olive.darkened(0.25), false)
			var rope := [Vector3(end, 0.29, -0.13), Vector3(end + signf(x) * 0.05, 0.2, -0.08), Vector3(end + signf(x) * 0.05, 0.2, 0.08), Vector3(end, 0.29, 0.13)]
			for i in 3:
				target.beam(rope[i], rope[i + 1], 0.024, Color(0.6, 0.52, 0.36))
		target.box(Vector3(0.44, 0.13, 0.006), Vector3(0, 0.24, 0.291), Color(0.72, 0.68, 0.46), false)
		for i in 3:
			target.box(Vector3([0.36, 0.28, 0.2][i], 0.014, 0.004), Vector3(-0.02, 0.275 - i * 0.034, 0.296), DARK, false)
	kit.flap(func(part: Kit) -> void:
		part.bevel(Vector3(1.14, 0.075, 0.64), Vector3(0, 0.475, 0), olive.darkened(0.2), 0.02)
		for x: float in [-0.35, 0.35]:
			part.box(Vector3(0.08, 0.1, 0.014), Vector3(x, 0.44, 0.325), STEEL, false)
			part.box(Vector3(0.05, 0.035, 0.02), Vector3(x, 0.41, 0.335), STEEL.darkened(0.3), false),
		Vector3(0, 0.45, -0.32), Vector3(-75, 0, 0))


static func wood_pile(kit: Kit) -> void:
	kit.frame = Kit.new()
	for row in 3:
		for i in 4 - row:
			var at := Vector3(0.03 * row, 0.12 + row * 0.2, -0.36 + row * 0.12 + i * 0.24)
			var bark := WOOD.darkened(0.12 * (i % 3))
			if row == 2 and i == 1:
				kit.flap(func(part: Kit) -> void: _log(part, at, bark, i + row), at, Vector3(100, 6, 0), Vector3(0.05, -0.42, 0.5))
				continue
			for target in _both(kit):
				_log(target, at, bark, i + row)
	for target in _both(kit):
		for x: float in [-0.7, 0.7]:
			for z: float in [-0.52, 0.52]:
				target.beam(Vector3(x, 0, z), Vector3(x, 0.62, z * 1.02), 0.06, WOOD.darkened(0.3))


## Khúc gỗ tám cạnh, hai đầu cưa sáng màu có vòng lõi.
static func _log(kit: Kit, at: Vector3, bark: Color, seed_id: int) -> void:
	var radius := 0.115 + 0.008 * (seed_id % 2)
	kit.frustum(radius, radius * 0.93, 2.0, at - Vector3(1.0, 0, 0), bark, false, 8, Vector3(0, seed_id * 0.0, -90))
	for side: float in [-1.0, 1.0]:
		kit.frustum(radius * 0.84, radius * 0.84, 0.008, at + Vector3(side, 0, 0), Color(0.72, 0.56, 0.36), false, 8, Vector3(0, 0, -90 * side))
		kit.frustum(radius * 0.34, radius * 0.34, 0.012, at + Vector3(side, 0, 0), Color(0.55, 0.39, 0.23), false, 6, Vector3(0, 0, -90 * side))


static func safe(kit: Kit) -> void:
	var steel := Color(0.33, 0.36, 0.39, Kit.LOOK_METAL)
	kit.hollow(Vector3(1.0, 1.44, 0.75), steel, 2)
	kit.bevel(Vector3(1.0, 1.44, 0.75), Vector3(0, 0.78, 0), steel, 0.03)
	for target in _both(kit):
		for x: float in [-0.4, 0.4]:
			for z: float in [-0.28, 0.28]:
				target.frustum(0.06, 0.05, 0.07, Vector3(x, 0, z), DARK, false, 8)
	for i in 8:
		kit.frame.bevel(Vector3(0.2, 0.06, 0.09), Vector3(-0.28 + (i % 3) * 0.24, [0.53, 0.59, 0.65][i / 3], 0.1), BRASS.lightened(0.15), 0.014)
	for i in 4:
		kit.frame.box(Vector3(0.16, 0.05, 0.08), Vector3(-0.2 + i * 0.13, 1.02, 0.08), Color(0.42, 0.56, 0.38), false, Vector3(0, i * 17, 0))
	kit.flap(func(part: Kit) -> void:
		part.bevel(Vector3(0.88, 1.32, 0.07), Vector3(0, 0.78, 0.4), steel.lightened(0.1), 0.02)
		part.bevel(Vector3(0.72, 1.14, 0.03), Vector3(0, 0.78, 0.44), steel.lightened(0.04), 0.012)
		# Vô lăng năm chấu và đĩa số.
		var hub := Vector3(0.1, 0.72, 0.45)
		part.frustum(0.05, 0.04, 0.06, hub, BRASS, false, 10, Vector3(90, 0, 0))
		for i in 5:
			var arm := Vector3(cos(i * TAU / 5.0), sin(i * TAU / 5.0), 0) * 0.17
			part.beam(hub + Vector3(0, 0, 0.045), hub + arm + Vector3(0, 0, 0.045), 0.022, BRASS)
			part.bevel(Vector3(0.045, 0.045, 0.045), hub + arm + Vector3(0, 0, 0.045), BRASS.lightened(0.15), 0.012)
		part.frustum(0.09, 0.08, 0.02, Vector3(0.1, 1.08, 0.45), STEEL.lightened(0.2), false, 14, Vector3(90, 0, 0))
		part.frustum(0.045, 0.04, 0.035, Vector3(0.1, 1.08, 0.465), DARK, false, 10, Vector3(90, 0, 0))
		for i in 8:
			var mark := Vector3(sin(i * TAU / 8.0), cos(i * TAU / 8.0), 0) * 0.07
			part.box(Vector3(0.006, 0.006, 0.004), Vector3(0.1, 1.08, 0.472) + mark, DARK, false)
		for y: float in [0.35, 1.2]:
			part.frustum(0.028, 0.028, 0.16, Vector3(-0.44, y, 0.42), steel.darkened(0.3), false, 8),
		Vector3(-0.43, 0, 0.39), Vector3(0, -115, 0))


static func gun_rack(kit: Kit, drawer: Callable) -> void:
	kit.box(Vector3(1.76, 0.72, 0.46), Vector3(0, 0.42, -0.01), WOOD.darkened(0.2), false)
	kit.box(Vector3(1.7, 0.07, 0.42), Vector3(0, 0.035, 0), DARK, false)
	kit.bevel(Vector3(1.84, 0.045, 0.52), Vector3(0, 0.8, 0), WOOD.darkened(0.1), 0.014)
	for i in 6:
		kit.box(Vector3(1.76, 0.19, 0.03), Vector3(0, 0.92 + i * 0.196, -0.22), WOOD.darkened(0.05 * (i % 2)), false)
	for x: float in [-0.88, 0.88]:
		kit.box(Vector3(0.05, 1.2, 0.09), Vector3(x, 1.4, -0.2), WOOD.darkened(0.2), false)
	kit.bevel(Vector3(1.86, 0.05, 0.14), Vector3(0, 2.02, -0.18), WOOD.darkened(0.2), 0.015)
	for i in 3:
		_rifle(kit, Vector3(0, 1.1 + i * 0.32, -0.12), i)
	for x: float in [-0.44, 0.44]:
		drawer.call(kit, Vector3(0.82, 0.56, 0.36), Vector3(x, 0.45, 0.22), WOOD, 0.26 if x > 0.0 else 0.0)


## Súng treo tường: nòng, thân, báng, ốp tay; nòng quay về -X.
static func _rifle(kit: Kit, at: Vector3, kind: int) -> void:
	var steel := Color(0.13, 0.13, 0.15, Kit.LOOK_METAL)
	var stock := WOOD.darkened(0.25) if kind != 1 else DARK
	kit.frustum(0.013, 0.011, 0.62, at + Vector3(-0.12, 0.012, 0), steel, false, 7, Vector3(0, 0, 90))
	kit.bevel(Vector3(0.34, 0.065, 0.035), at + Vector3(0.03, 0, 0), steel, 0.012)
	kit.bevel(Vector3(0.3, 0.042, 0.042), at + Vector3(-0.28, -0.008, 0), stock, 0.012)
	var ring := func(x: float, low: float, high: float, half: float) -> Array:
		return [at + Vector3(x, low, -half), at + Vector3(x, high, -half), at + Vector3(x, high, half), at + Vector3(x, low, half)]
	kit.hull([ring.call(0.19, -0.03, 0.02, 0.014), ring.call(0.34, -0.075, -0.005, 0.02), ring.call(0.56, -0.13, -0.005, 0.022)], stock)
	kit.beam(at + Vector3(0.14, -0.03, 0), at + Vector3(0.19, -0.12, 0), 0.03, stock)
	if kind == 1:
		kit.beam(at + Vector3(0.0, -0.03, 0), at + Vector3(-0.03, -0.17, 0), 0.034, steel)
	else:
		kit.frustum(0.02, 0.02, 0.2, at + Vector3(0.14, 0.058, 0), steel, false, 8, Vector3(0, 0, 90))
	# Móc đỡ.
	for x: float in [-0.35, 0.42]:
		kit.beam(at + Vector3(x, -0.05, -0.09), at + Vector3(x, -0.05, 0.03), 0.018, BRASS)
		kit.beam(at + Vector3(x, -0.05, 0.03), at + Vector3(x, -0.01, 0.035), 0.014, BRASS)


# --- Đồ đạc dời được ---

static func home_table(kit: Kit, height: float) -> void:
	kit.bevel(Vector3(2.0, 0.05, 0.7), Vector3(0, height - 0.025, 0), WOOD.lightened(0.05), 0.014)
	for z: float in [-0.27, 0.27]:
		kit.box(Vector3(1.8, 0.1, 0.025), Vector3(0, height - 0.1, z), WOOD.darkened(0.1), false)
	for x: float in [-0.9, 0.9]:
		kit.box(Vector3(0.025, 0.1, 0.54), Vector3(x, height - 0.1, 0), WOOD.darkened(0.1), false)
	legs(kit, Vector2(1.94, 0.66), height - 0.05, 0.085, WOOD.darkened(0.1))


static func dining_table(kit: Kit) -> void:
	var cream := Color(0.88, 0.85, 0.78)
	kit.bevel(Vector3(1.6, 0.045, 0.9), Vector3(0, 0.728, 0), WOOD.lightened(0.12), 0.014)
	for z: float in [-0.37, 0.37]:
		kit.box(Vector3(1.4, 0.09, 0.025), Vector3(0, 0.66, z), WOOD, false)
	legs(kit, Vector2(1.54, 0.84), 0.705, 0.09, WOOD)
	# Khăn chạy giữa bàn, rủ hai đầu.
	var cloth := Color(0.56, 0.24, 0.2, Kit.LOOK_FABRIC)
	kit.box(Vector3(1.62, 0.005, 0.32), Vector3(0, 0.753, 0), cloth, false)
	for x: float in [-0.807, 0.807]:
		kit.box(Vector3(0.006, 0.16, 0.32), Vector3(x, 0.675, 0), cloth, false)
	for x: float in [-0.4, 0.4]:
		kit.frustum(0.07, 0.125, 0.016, Vector3(x, 0.755, 0), cream, false, 14)
		kit.frustum(0.085, 0.08, 0.004, Vector3(x, 0.77, 0), cream.darkened(0.15), false, 12)
		kit.frustum(0.028, 0.038, 0.09, Vector3(x + 0.2, 0.752, -0.2), Color(0.35, 0.5, 0.6), false, 9)
		kit.beam(Vector3(x - 0.17, 0.757, -0.08), Vector3(x - 0.17, 0.757, 0.1), 0.01, STEEL)
	kit.frustum(0.045, 0.075, 0.09, Vector3(0, 0.755, 0.1), Color(0.7, 0.42, 0.3), false, 10)
	kit.frustum(0.075, 0.04, 0.08, Vector3(0, 0.845, 0.1), Color(0.7, 0.42, 0.3), false, 10)
	for i in 9:
		frond(kit, Vector3(0, 0.91, 0.1), i * 2.4, 0.12 + 0.05 * (i % 3), 0.2 - 0.04 * (i % 3), 0.05, LEAF.lightened(0.05 * (i % 3)))
	for i in 3:
		kit.add_blob(Basis.from_scale(Vector3.ONE * 0.03), Vector3(0.05 * cos(i * 2.1), 1.12 + i * 0.02, 0.1 + 0.05 * sin(i * 2.1)), Color(0.82, 0.62, 0.2), 0)


static func sofa(kit: Kit) -> void:
	var cloth := Color(0.5, 0.36, 0.34, Kit.LOOK_FABRIC)
	for x: float in [-0.36, 0.36]:
		for z: float in [-1.0, 1.0]:
			kit.frustum(0.02, 0.03, 0.09, Vector3(x, 0, z), WOOD, false, 7)
	kit.bevel(Vector3(0.86, 0.2, 2.16), Vector3(0, 0.18, 0), cloth.darkened(0.15), 0.03)
	kit.bevel(Vector3(0.24, 0.68, 2.14), Vector3(-0.35, 0.56, 0), cloth.darkened(0.08), 0.07)
	for z: float in [-1.0, 1.0]:
		kit.bevel(Vector3(0.88, 0.4, 0.2), Vector3(0, 0.43, z), cloth.darkened(0.05), 0.06)
	for i in 3:
		var z := -0.6 + i * 0.6
		kit.bevel(Vector3(0.64, 0.17, 0.59), Vector3(0.1, 0.36, z), cloth.lightened(0.04), 0.045)
		kit.bevel(Vector3(0.18, 0.42, 0.57), Vector3(-0.18, 0.62, z), cloth.lightened(0.02), 0.06, Vector3(0, 0, 10))
	for z: float in [-0.74, 0.7]:
		kit.bevel(Vector3(0.13, 0.34, 0.36), Vector3(0.0, 0.62, z), Color(0.78, 0.62, 0.36, Kit.LOOK_FABRIC), 0.05, Vector3(0, 0, 18))
	# Tấm chăn vắt trên tay ghế.
	kit.bevel(Vector3(0.44, 0.03, 0.26), Vector3(0.1, 0.64, 1.0), Color(0.34, 0.44, 0.46, Kit.LOOK_FABRIC), 0.01)
	kit.bevel(Vector3(0.44, 0.34, 0.025), Vector3(0.1, 0.48, 1.115), Color(0.34, 0.44, 0.46, Kit.LOOK_FABRIC), 0.008)


static func potted_plant(kit: Kit) -> void:
	var clay := Color(0.62, 0.36, 0.24)
	kit.frustum(0.12, 0.17, 0.3, Vector3.ZERO, clay, false, 12)
	kit.frustum(0.19, 0.19, 0.06, Vector3(0, 0.29, 0), clay.lightened(0.08), false, 12)
	kit.frustum(0.16, 0.16, 0.01, Vector3(0, 0.345, 0), Color(0.2, 0.14, 0.1), false, 10)
	for i in 14:
		frond(kit, Vector3(0, 0.34, 0), i * 2.4, 0.22 + 0.055 * (i % 4), 0.72 - 0.1 * (i % 5), 0.1, LEAF.lightened(0.04 * (i % 4)))


static func old_bed(kit: Kit, cover: Color) -> void:
	cover.a = Kit.LOOK_FABRIC
	var sheet := Color(0.8, 0.78, 0.72, Kit.LOOK_FABRIC)
	for z: float in [-0.97, 0.97]:
		var tall := 1.0 if z > 0.0 else 0.56
		for x: float in [-0.67, 0.67]:
			kit.box(Vector3(0.07, tall, 0.07), Vector3(x, tall / 2.0, z), WOOD.darkened(0.12), false)
			kit.bevel(Vector3(0.09, 0.04, 0.09), Vector3(x, tall + 0.015, z), WOOD, 0.014)
		kit.box(Vector3(1.28, tall - 0.34, 0.03), Vector3(0, (tall + 0.24) / 2.0, z), WOOD, false)
		kit.bevel(Vector3(1.3, 0.06, 0.05), Vector3(0, tall - 0.06, z), WOOD.darkened(0.12), 0.015)
	for x: float in [-0.67, 0.67]:
		kit.box(Vector3(0.04, 0.14, 1.88), Vector3(x, 0.24, 0), WOOD.darkened(0.05), false)
	kit.bevel(Vector3(1.28, 0.2, 1.86), Vector3(0, 0.36, 0), sheet, 0.045)
	# Chăn phủ hai phần ba giường, gấp mép ở phía gối.
	kit.bevel(Vector3(1.38, 0.2, 1.2), Vector3(0, 0.385, -0.31), cover, 0.05)
	kit.bevel(Vector3(1.39, 0.05, 0.2), Vector3(0, 0.485, 0.26), sheet.lightened(0.1), 0.018)
	for i in 3:
		kit.bevel(Vector3(0.05, 0.02, 0.9), Vector3(-0.4 + i * 0.36, 0.486, -0.35), cover.lightened(0.07), 0.008, Vector3(0, i * 9 - 8, 0))
	for x: float in [-0.32, 0.32]:
		kit.bevel(Vector3(0.54, 0.13, 0.36), Vector3(x, 0.52, 0.68), sheet.lightened(0.2), 0.05, Vector3(-8, x * 14, 0))


static func lobby_desk(kit: Kit) -> void:
	kit.box(Vector3(2.3, 0.94, 0.5), Vector3(0, 0.51, 0), WOOD, false)
	kit.box(Vector3(2.24, 0.08, 0.46), Vector3(0, 0.04, 0), DARK, false)
	for side: float in [-1.0, 1.0]:
		for i in 4:
			var part := Kit.new()
			panel_door(part, Vector3(0.54, 0.82, 0.02), Vector3(-0.84 + i * 0.56, 0.52, 0.255), WOOD.lightened(0.05))
			kit.put(part, Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), Vector3.ZERO))
	kit.bevel(Vector3(2.44, 0.06, 0.66), Vector3(0, 1.02, 0), WOOD.darkened(0.2), 0.018)
	# Chuông gọi, sổ khách.
	kit.frustum(0.05, 0.05, 0.012, Vector3(0.3, 1.05, 0.1), DARK, false, 10)
	kit.frustum(0.045, 0.015, 0.03, Vector3(0.3, 1.062, 0.1), BRASS, false, 10)
	book(kit, Vector3(0.36, 0.02, 0.26), Vector3(-0.3, 1.06, 0.04), Color(0.3, 0.18, 0.14), 8)


# --- Đồ gắn liền với nhà ---

## Giường đơn khung sắt, đầu giường ở -Z. Dài `size.z`, rộng `size.x`.
static func cot(kit: Kit, size: Vector3, cover: Color) -> void:
	cover.a = Kit.LOOK_FABRIC
	var sheet := Color(0.78, 0.78, 0.74, Kit.LOOK_FABRIC)
	var x := size.x / 2.0 - 0.03
	var z := size.z / 2.0 - 0.03
	for end: float in [-1.0, 1.0]:
		var tall := size.y + (0.42 if end < 0.0 else 0.18)
		for side: float in [-1.0, 1.0]:
			kit.beam(Vector3(side * x, 0, end * z), Vector3(side * x, tall, end * z), 0.04, STEEL)
			kit.beam(Vector3(side * x * 0.35, size.y - 0.15, end * z), Vector3(side * x * 0.35, tall, end * z), 0.022, STEEL)
		kit.beam(Vector3(-x, tall, end * z), Vector3(x, tall, end * z), 0.04, STEEL)
	for side: float in [-1.0, 1.0]:
		kit.beam(Vector3(side * x, size.y - 0.19, -z), Vector3(side * x, size.y - 0.19, z), 0.04, STEEL)
	kit.bevel(Vector3(size.x - 0.06, 0.15, size.z - 0.1), Vector3(0, size.y - 0.09, 0), sheet, 0.035)
	kit.bevel(Vector3(size.x + 0.01, 0.13, size.z * 0.58), Vector3(0, size.y - 0.07, size.z * 0.17), cover, 0.035)
	kit.bevel(Vector3(size.x * 0.68, 0.11, 0.32), Vector3(0, size.y + 0.03, -size.z / 2.0 + 0.27), sheet.lightened(0.2), 0.04, Vector3(6, 4, 0))


## Quầy dài có ô ván trước sau và mặt quầy dày.
static func long_counter(kit: Kit, size: Vector3, color: Color, top: Color) -> void:
	kit.box(Vector3(size.x - 0.08, size.y - 0.13, size.z - 0.12), Vector3(0, size.y / 2.0 + 0.01, 0), color, false)
	kit.box(Vector3(size.x - 0.14, 0.08, size.z - 0.18), Vector3(0, 0.04, 0), DARK, false)
	var count := maxi(roundi(size.x / 0.8), 2)
	var width := (size.x - 0.1) / count
	for side in 2:
		var part := Kit.new()
		for i in count:
			panel_door(part, Vector3(width - 0.03, size.y - 0.2, 0.02), Vector3(-size.x / 2.0 + 0.05 + (i + 0.5) * width, size.y / 2.0 + 0.015, size.z / 2.0 - 0.055), color.lightened(0.05))
		kit.put(part, Transform3D(Basis(Vector3.UP, side * PI), Vector3.ZERO))
	kit.bevel(Vector3(size.x + 0.04, 0.06, size.z + 0.04), Vector3(0, size.y - 0.03, 0), top, 0.018)


## Bàn gỗ trơn bốn chân.
static func plain_table(kit: Kit, size: Vector3, color: Color) -> void:
	color.a = Kit.LOOK_GRAIN
	kit.bevel(Vector3(size.x, 0.05, size.z), Vector3(0, size.y - 0.025, 0), color, 0.014)
	kit.box(Vector3(size.x - 0.16, 0.08, size.z - 0.12), Vector3(0, size.y - 0.09, 0), color.darkened(0.12), false)
	legs(kit, Vector2(size.x - 0.06, size.z - 0.06), size.y - 0.05, 0.075, color.darkened(0.1))


## Bàn học sinh: mặt gỗ, chân ống thép, hộc đựng sách.
static func school_desk(kit: Kit, color: Color, is_messy: bool) -> void:
	color.a = Kit.LOOK_GRAIN
	kit.bevel(Vector3(0.9, 0.035, 0.5), Vector3(0, 0.685, 0), color, 0.01)
	kit.box(Vector3(0.78, 0.1, 0.4), Vector3(0, 0.615, 0.02), STEEL.darkened(0.3), false)
	for x: float in [-0.4, 0.4]:
		for z: float in [-0.2, 0.2]:
			kit.beam(Vector3(x, 0.02, z), Vector3(x * 0.95, 0.66, z * 0.9), 0.028, STEEL)
		kit.beam(Vector3(x, 0.02, -0.23), Vector3(x, 0.02, 0.23), 0.032, DARK)
	if is_messy:
		book(kit, Vector3(0.17, 0.03, 0.23), Vector3(-0.2, 0.72, 0), Color(0.24, 0.4, 0.5), 18)
		kit.box(Vector3(0.2, 0.003, 0.28), Vector3(0.16, 0.706, 0.02), PAPER, false, Vector3(0, -12, 0))


## Ghế băng dài có tựa, ngồi quay mặt về +Z.
static func bench(kit: Kit, size: Vector3, back: float, color: Color) -> void:
	color.a = Kit.LOOK_GRAIN
	kit.bevel(Vector3(size.x, 0.05, size.z), Vector3(0, size.y - 0.025, 0), color, 0.014)
	for side: float in [-1.0, 1.0]:
		var x := side * (size.x / 2.0 - 0.04)
		var low := size.z / 2.0
		var ring := func(offset: float) -> Array:
			return [Vector3(x + offset, 0, -low), Vector3(x + offset, 0, low), Vector3(x + offset, size.y + 0.02, low), Vector3(x + offset, size.y + 0.2, 0.0), Vector3(x + offset, back, -low + 0.04), Vector3(x + offset, back, -low - 0.05)]
		kit.hull([ring.call(-0.035), ring.call(0.035)], color.darkened(0.15))
	for y: float in [size.y + 0.14, back - 0.1]:
		kit.bevel(Vector3(size.x - 0.06, 0.15, 0.035), Vector3(0, y, -size.z / 2.0 + 0.005), color.darkened(0.06), 0.012)
	kit.box(Vector3(size.x - 0.1, 0.1, 0.03), Vector3(0, size.y * 0.45, 0), color.darkened(0.2), false)


## Dãy ghế chờ bọc nệm trên khung thép, quay mặt về +Z.
static func seat_row(kit: Kit, width: float, color: Color) -> void:
	color.a = Kit.LOOK_FABRIC
	var count := maxi(roundi(width / 0.7), 1)
	var step := width / count
	kit.box(Vector3(width - 0.1, 0.06, 0.08), Vector3(0, 0.28, 0), STEEL, false)
	for x: float in [-width / 2.0 + 0.3, width / 2.0 - 0.3]:
		kit.box(Vector3(0.06, 0.26, 0.06), Vector3(x, 0.14, 0), STEEL, false)
		kit.bevel(Vector3(0.08, 0.04, 0.56), Vector3(x, 0.02, 0), STEEL.darkened(0.2), 0.012)
	for i in count:
		var x := -width / 2.0 + (i + 0.5) * step
		kit.bevel(Vector3(step - 0.08, 0.1, 0.52), Vector3(x, 0.37, 0.02), color, 0.03)
		kit.bevel(Vector3(step - 0.08, 0.5, 0.08), Vector3(x, 0.67, -0.28), color.lightened(0.05), 0.03, Vector3(-9, 0, 0))
	for i in count + 1:
		var x := -width / 2.0 + i * step
		kit.box(Vector3(0.045, 0.035, 0.42), Vector3(x, 0.56, 0), DARK, false)
		kit.box(Vector3(0.04, 0.26, 0.04), Vector3(x, 0.42, -0.1), STEEL, false)


## Rèm vải gấp nếp, treo từ `top` xuống `low`; `width` là bề ngang lúc vén.
static func curtain(kit: Kit, x: float, low: float, top: float, z: float, width: float, color: Color) -> void:
	color.a = Kit.LOOK_FABRIC
	const FOLDS := 8
	var points := []
	for i in FOLDS + 1:
		points.append(Vector2(x - width / 2.0 + i * width / FOLDS, z + (0.03 if i % 2 else -0.03)))
	for i in FOLDS:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		kit.add_sheet([Vector3(a.x, low, a.y), Vector3(b.x, low, b.y), Vector3(b.x, top, b.y), Vector3(a.x, top, a.y)], color.lightened(0.07 * (i % 2)))


## Đèn treo: dây, chao hình nón, bóng.
static func pendant(kit: Kit, at: Vector3, color: Color) -> void:
	kit.beam(at + Vector3(0, 0.16, 0), at + Vector3(0, 0.5, 0), 0.015, DARK)
	kit.frustum(0.035, 0.03, 0.06, at + Vector3(0, 0.13, 0), BRASS, false, 8)
	kit.frustum(0.26, 0.09, 0.2, at + Vector3(0, -0.06, 0), color, false, 14)
	# Mặt dưới chao đèn, nhìn từ dưới lên.
	kit.frustum(0.25, 0.25, 0.004, at + Vector3(0, -0.056, 0), Color(1.0, 0.93, 0.74), false, 14, Vector3(180, 0, 0))
	kit.add_blob(Basis.from_scale(Vector3.ONE * 0.06), at + Vector3(0, -0.07, 0), Color(1.0, 0.95, 0.75), 1)
