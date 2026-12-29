class_name MayaLook
extends RefCounted
## Dựng hình Maya bằng MeshMerger: tóc dài buộc cao, mắt to, áo khoác xanh, quần jean, bốt. Mặt hướng -Z, đơn vị mét.
## Dùng chung khung tay chân của survivor.tscn.

const SKIN := Color(0.88, 0.69, 0.57)
const HAIR := Color(0.24, 0.12, 0.07)
const JACKET := Color(0.13, 0.36, 0.4)
const SHIRT := Color(0.88, 0.86, 0.82)
const JEANS := Color(0.17, 0.22, 0.34)
const BOOT := Color(0.27, 0.16, 0.1)
const LIPS := Color(0.72, 0.3, 0.3)
const IRIS := Color(0.2, 0.42, 0.34)
const DARK := Color(0.09, 0.05, 0.04)

static var _meshes: Dictionary[String, ArrayMesh] = {}


static func apply(model: Node3D) -> void:
	if _meshes.is_empty():
		_build()
	for child in model.get_children():
		if child is MeshInstance3D:
			model.remove_child(child)
			child.free()
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = _meshes["Body"]
	model.add_child(body)
	for limb: String in ["ArmLeft", "ArmRight", "LegLeft", "LegRight"]:
		var node: MeshInstance3D = model.get_node(limb + "/Mesh")
		node.mesh = _meshes[limb]
		node.material_override = null
		# Vai hẹp hơn dáng người chung.
		(node.get_parent() as Node3D).position.x *= 0.82


static func _build() -> void:
	var body := MeshMerger.new()
	_add_head(body)
	_add_hair(body)
	_add_torso(body)
	_meshes["Body"] = body.commit()
	for side: String in ["Left", "Right"]:
		var arm := MeshMerger.new()
		_add_arm(arm, -1.0 if side == "Left" else 1.0)
		_meshes["Arm" + side] = arm.commit()
		var leg := MeshMerger.new()
		_add_leg(leg)
		_meshes["Leg" + side] = leg.commit()


static func _add_head(body: MeshMerger) -> void:
	body.loft([[1.42, 0.05, 0.05, 0.008], [1.53, 0.042, 0.045, 0.0]], SKIN.darkened(0.12), 10)
	# Cằm thon, gò má cao.
	body.loft([[1.482, 0.022, 0.026, -0.078], [1.5, 0.045, 0.056, -0.056], [1.535, 0.07, 0.086, -0.038], [1.58, 0.087, 0.103, -0.028],
			[1.63, 0.094, 0.11, -0.022], [1.69, 0.093, 0.11, -0.016], [1.735, 0.076, 0.092, -0.012], [1.762, 0.034, 0.046, -0.008]], SKIN, 16)
	var tip := Vector3(0, 1.583, -0.147)
	var bridge := Vector3(0, 1.632, -0.13)
	for side: float in [-1.0, 1.0]:
		var wing := Vector3(side * 0.012, 1.58, -0.13)
		body.add_polygon([bridge, tip, wing], Vector3(side, 0.2, -0.6).normalized(), Transform3D.IDENTITY, SKIN.lightened(0.04))
		body.add_polygon([tip, wing, Vector3(0, 1.576, -0.128)], Vector3(0, -1, -0.2).normalized(), Transform3D.IDENTITY, SKIN.darkened(0.18))
		var eye := Transform3D(Basis(Vector3.BACK, side * 0.05) * Basis(Vector3.UP, -side * 0.3), Vector3(side * 0.038, 1.631, -0.121))
		_flat(body, eye, 0.0205, 0.0125, 0.0, Color(0.96, 0.95, 0.93))
		_flat(body, eye, 0.0108, 0.0118, 0.002, IRIS)
		_flat(body, eye, 0.0055, 0.006, 0.003, DARK)
		_flat(body, eye.translated_local(Vector3(0.0035, 0.004, 0)), 0.0026, 0.0026, 0.004, Color.WHITE)
		# Mi mắt và lông mày.
		# Cong hai đoạn cho mắt hiền, đuôi mi hất nhẹ.
		_dash(body, eye, side, Vector2(-0.021, 0.006), Vector2(-0.002, 0.0138), 0.0042, DARK)
		_dash(body, eye, side, Vector2(-0.003, 0.0138), Vector2(0.019, 0.0085), 0.005, DARK)
		_dash(body, eye, side, Vector2(0.017, 0.0085), Vector2(0.0255, 0.0115), 0.0035, DARK)
		_dash(body, eye, side, Vector2(-0.018, 0.0255), Vector2(0.004, 0.0305), 0.005, HAIR)
		_dash(body, eye, side, Vector2(0.003, 0.0305), Vector2(0.022, 0.024), 0.0038, HAIR)
		body.rounded(Vector3(0.012, 0.045, 0.026), Transform3D(Basis.IDENTITY, Vector3(side * 0.094, 1.62, -0.008)), SKIN.darkened(0.06))
	var mouth := Transform3D(Basis.IDENTITY, Vector3(0, 1.545, -0.1225))
	_flat(body, mouth, 0.02, 0.0045, 0.002, LIPS)
	_flat(body, mouth.translated_local(Vector3(0, -0.005, 0)), 0.0145, 0.0045, 0.003, LIPS.lightened(0.12))
	for side: float in [-1.0, 1.0]:
		# Khóe miệng hơi cười.
		_dash(body, mouth, side, Vector2(0.015, 0.0005), Vector2(0.0245, 0.0045), 0.0028, LIPS.darkened(0.15))


# Nét mảnh trên mặt, từ `from` tới `to`; x tính từ giữa ra phía ngoài.
static func _dash(body: MeshMerger, at: Transform3D, side: float, from: Vector2, to: Vector2, thick: float, color: Color) -> void:
	var middle := (from + to) / 2.0
	var turn := Basis(Vector3.BACK, side * (to - from).angle())
	body.rounded(Vector3(from.distance_to(to), thick, 0.006), at * Transform3D(turn, Vector3(side * middle.x, middle.y, -0.001)), color)


# Hình bầu dục phẳng quay về -Z, nhô ra `out`.
static func _flat(body: MeshMerger, at: Transform3D, width: float, height: float, out: float, color: Color) -> void:
	var points: Array[Vector3] = []
	for i in 12:
		var angle := i * TAU / 12.0
		points.append(Vector3(cos(angle) * width, sin(angle) * height, -out))
	body.add_polygon(points, Vector3.FORWARD, at, color)


static func _add_hair(body: MeshMerger) -> void:
	# Chỏm tóc ôm đầu, chừa mặt.
	body.loft([[1.692, 0.099, 0.108, -0.002], [1.735, 0.092, 0.106, -0.004], [1.772, 0.066, 0.08, -0.004], [1.79, 0.024, 0.034, -0.002]], HAIR, 16)
	body.loft([[1.53, 0.055, 0.03, 0.055], [1.6, 0.088, 0.05, 0.048], [1.66, 0.1, 0.066, 0.04], [1.72, 0.098, 0.08, 0.028]], HAIR.darkened(0.08), 14)
	for side: float in [-1.0, 1.0]:
		# Mái rẽ ngôi và lọn tóc trước tai.
		_strand(body, [Vector3(side * 0.004, 1.752, -0.088), Vector3(side * 0.04, 1.722, -0.112), Vector3(side * 0.078, 1.678, -0.098), Vector3(side * 0.1, 1.62, -0.066)], 0.021, HAIR.lightened(0.05))
		_strand(body, [Vector3(side * 0.006, 1.765, -0.07), Vector3(side * 0.054, 1.735, -0.092), Vector3(side * 0.09, 1.692, -0.07), Vector3(side * 0.102, 1.64, -0.04)], 0.024, HAIR)
		body.loft([[1.505, 0.006, 0.007], [1.56, 0.011, 0.014], [1.64, 0.013, 0.02], [1.7, 0.012, 0.022]], HAIR.lightened(0.03), 7,
				Transform3D(Basis.IDENTITY, Vector3(side * 0.093, 0, -0.058)))
	# Tóc đuôi ngựa buộc cao, rủ sau lưng.
	body.loft([[1.7, 0.026, 0.024, 0.112], [1.722, 0.03, 0.028, 0.116]], JACKET.lightened(0.25), 10)
	body.loft([[1.27, 0.006, 0.006, 0.136], [1.34, 0.026, 0.02, 0.148], [1.46, 0.04, 0.03, 0.158], [1.58, 0.044, 0.034, 0.16],
			[1.68, 0.036, 0.032, 0.146], [1.735, 0.024, 0.026, 0.116]], HAIR, 12)


# Lọn tóc thuôn dần, uốn theo các điểm.
static func _strand(body: MeshMerger, points: Array, thick: float, color: Color) -> void:
	for i in points.size() - 1:
		var from: Vector3 = points[i]
		var to: Vector3 = points[i + 1]
		var up := (to - from).normalized()
		var right := up.cross(Vector3.FORWARD).normalized()
		var length := from.distance_to(to)
		var start: float = thick * [0.55, 1.0, 0.85, 0.4][i]
		var end: float = thick * [1.0, 0.85, 0.4, 0.2][i]
		body.loft([[-0.003, start, start * 0.6], [length + 0.003, end, end * 0.6]], color, 8,
				Transform3D(Basis(right, up, right.cross(up)), from))


static func _add_torso(body: MeshMerger) -> void:
	body.loft([[0.8, 0.15, 0.108], [0.87, 0.158, 0.112], [0.95, 0.14, 0.098]], JEANS, 14)
	body.loft([[0.925, 0.144, 0.102], [0.955, 0.142, 0.1]], BOOT.darkened(0.2), 14)
	body.box(Vector3(0.036, 0.03, 0.01), Vector3(0, 0.94, -0.102), Color(0.7, 0.62, 0.4, MeshMerger.METAL))
	# Áo thun bên trong, áo khoác mở phía trước.
	body.loft([[0.95, 0.134, 0.094], [1.07, 0.122, 0.088], [1.2, 0.142, 0.106, -0.006], [1.29, 0.152, 0.108, -0.006], [1.38, 0.15, 0.086], [1.435, 0.075, 0.06, 0.004]], SHIRT, 14)
	for side: float in [-1.0, 1.0]:
		body.loft([[0.93, 0.082, 0.112], [1.07, 0.074, 0.102], [1.2, 0.086, 0.118, -0.004], [1.3, 0.092, 0.118, -0.004], [1.39, 0.082, 0.092], [1.425, 0.03, 0.05, 0.01]],
				JACKET, 10, Transform3D(Basis.IDENTITY, Vector3(side * 0.082, 0, 0.006)))
		var across := Transform3D(Basis(Vector3.BACK, -side * PI / 2.0), Vector3(0, 1.36, 0.004))
		body.loft([[0.07, 0.068, 0.074], [0.16, 0.066, 0.072], [0.225, 0.058, 0.064], [0.27, 0.028, 0.034]], JACKET.darkened(0.03), 10, across)
		body.rounded(Vector3(0.05, 0.1, 0.012), Transform3D(Basis(Vector3.BACK, side * 0.35), Vector3(side * 0.068, 1.36, -0.098)), JACKET.lightened(0.1))
		body.box(Vector3(0.05, 0.05, 0.008), Vector3(side * 0.095, 1.1, -0.1), JACKET.darkened(0.2))
	body.loft([[0.94, 0.05, 0.02, 0.1], [1.15, 0.13, 0.03, 0.09], [1.36, 0.12, 0.03, 0.078], [1.425, 0.072, 0.03, 0.05]], JACKET, 10)
	# Dây chuyền nhỏ.
	body.box(Vector3(0.012, 0.016, 0.006), Vector3(0, 1.355, -0.092), Color(0.85, 0.75, 0.45, MeshMerger.METAL))


static func _add_arm(arm: MeshMerger, side: float) -> void:
	arm.loft([[-0.27, 0.025, 0.028], [-0.2, 0.03, 0.032]], SKIN, 9)
	arm.loft([[-0.22, 0.036, 0.039], [-0.2, 0.038, 0.041], [-0.05, 0.043, 0.047], [0.1, 0.047, 0.051], [0.19, 0.053, 0.058], [0.245, 0.044, 0.049], [0.27, 0.02, 0.024]], JACKET.darkened(0.05), 11)
	arm.loft([[-0.228, 0.039, 0.042], [-0.2, 0.039, 0.042]], JACKET.lightened(0.12), 11)
	arm.loft([[-0.39, 0.011, 0.024, -0.012], [-0.345, 0.016, 0.033, -0.006], [-0.29, 0.018, 0.03], [-0.26, 0.02, 0.025]], SKIN, 8)
	arm.loft([[-0.345, 0.007, 0.008], [-0.3, 0.01, 0.011]], SKIN.darkened(0.05), 6, Transform3D(Basis.IDENTITY, Vector3(-side * 0.01, 0.015, -0.034)))


static func _add_leg(leg: MeshMerger) -> void:
	leg.loft([[-0.2, 0.05, 0.056, 0.008], [-0.03, 0.054, 0.06], [0.06, 0.057, 0.064], [0.25, 0.074, 0.084], [0.42, 0.08, 0.096]], JEANS, 11)
	leg.loft([[-0.41, 0.045, 0.118, -0.04], [-0.38, 0.049, 0.122, -0.04], [-0.345, 0.044, 0.1, -0.028], [-0.29, 0.046, 0.054, 0.006], [-0.17, 0.057, 0.063, 0.008], [-0.15, 0.056, 0.062, 0.008]], BOOT, 11)
	leg.loft([[-0.415, 0.05, 0.123, -0.04], [-0.395, 0.051, 0.125, -0.04]], BOOT.darkened(0.4), 11)
