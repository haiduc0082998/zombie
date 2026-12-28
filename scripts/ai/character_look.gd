class_name CharacterLook
extends RefCounted
## Gộp các phần rời của một nhân vật (đầu, mũ, áo, balo...) thành một mesh cho thân và một mesh cho mỗi tay chân,
## kèm chi tiết thêm như tóc, bàn tay, giày. Nhân vật cùng kiểu dùng chung mesh.

const SHOE := Color(0.12, 0.1, 0.09)
const BELT := Color(0.16, 0.12, 0.09)
const BLOOD := Color(0.32, 0.05, 0.04)
const HAIR: Array[Color] = [Color(0.12, 0.09, 0.07), Color(0.3, 0.2, 0.12), Color(0.42, 0.38, 0.32), Color(0.2, 0.2, 0.21)]

static var _cache: Dictionary[Array, Dictionary] = {}


## `model` có các nhánh ArmLeft, ArmRight, LegLeft, LegRight, mỗi nhánh một node Mesh. `key` phân biệt kiểu nhân vật.
static func apply(model: Node3D, key: Array, skin: Color, shirt: Color, pants: Color, is_undead := false) -> void:
	var parts: Array[MeshInstance3D] = []
	for child in model.get_children():
		if child is MeshInstance3D:
			parts.append(child)
	var variant := randi() % HAIR.size()
	var full_key := key + [skin, shirt, pants, variant]
	if not _cache.has(full_key):
		_cache[full_key] = _build(model, parts, skin, shirt, pants, variant, is_undead)
	var meshes := _cache[full_key]
	for part in parts:
		model.remove_child(part)
		part.free()
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = meshes["Body"]
	model.add_child(body)
	for limb: String in ["ArmLeft", "ArmRight", "LegLeft", "LegRight"]:
		var node: MeshInstance3D = model.get_node(limb + "/Mesh")
		node.mesh = meshes[limb]
		node.material_override = null


static func _build(model: Node3D, parts: Array[MeshInstance3D], skin: Color, shirt: Color, pants: Color,
		variant: int, is_undead: bool) -> Dictionary[String, ArrayMesh]:
	var body := MeshMerger.new()
	for part in parts:
		if part.name in ["Head", "Eyes", "Torso"]:
			continue
		var color := MeshMerger.color_of(part.material_override if part.material_override else part.mesh.surface_get_material(0))
		if part.name == "Mask":
			# Khăn ôm sát hàm dưới, chóp khăn rủ xuống ngực.
			body.loft([[1.47, 0.06, 0.07, -0.05], [1.5, 0.082, 0.096, -0.044], [1.555, 0.101, 0.121, -0.032], [1.6, 0.109, 0.131, -0.024]], color, 12)
			body.loft([[1.4, 0.012, 0.01, -0.118], [1.5, 0.06, 0.03, -0.108]], color.darkened(0.12), 6)
		elif part.name == "Hood":
			# Mũ len: vành gập dày, chỏm tròn.
			body.loft([[1.675, 0.112, 0.128, -0.014], [1.72, 0.113, 0.13, -0.014]], color.lightened(0.08), 12)
			body.loft([[1.715, 0.107, 0.124, -0.012], [1.765, 0.094, 0.11, -0.01], [1.805, 0.058, 0.07, -0.006], [1.82, 0.018, 0.022, -0.004]], color, 12)
		elif part.mesh is BoxMesh:
			body.rounded((part.mesh as BoxMesh).size, part.transform, color)
		else:
			body.add(part.mesh, part.transform, MeshMerger.KEEP, part.material_override)
	var is_covered := model.has_node("Helmet") or model.has_node("Hood") or model.has_node("Cap")
	_add_head(body, skin, HAIR[variant], variant, is_covered, is_undead)
	_add_torso(body, skin, shirt)
	if is_undead:
		body.box(Vector3(0.14, 0.2, 0.012), Vector3(-0.09 + variant * 0.06, 1.27 - variant * 0.05, -0.125), BLOOD)
	var result: Dictionary[String, ArrayMesh] = {"Body": body.commit()}
	for limb: String in ["ArmLeft", "ArmRight", "LegLeft", "LegRight"]:
		var merged := MeshMerger.new()
		if limb.begins_with("Arm"):
			_add_arm(merged, skin, shirt, BLOOD.lerp(skin, 0.4) if is_undead else skin.darkened(0.05), -1.0 if limb == "ArmLeft" else 1.0)
		else:
			_add_leg(merged, pants)
		result[limb] = merged.commit()
	return result


# Mặt hướng -Z. Các số là mét, tính từ bàn chân.
static func _add_head(body: MeshMerger, skin: Color, hair: Color, variant: int, is_covered: bool, is_undead: bool) -> void:
	body.loft([[1.43, 0.062, 0.062, 0.01], [1.53, 0.055, 0.058, 0.0]], skin.darkened(0.14), 8)
	body.loft([[1.478, 0.04, 0.045, -0.065], [1.505, 0.07, 0.08, -0.045], [1.555, 0.092, 0.108, -0.03], [1.625, 0.102, 0.12, -0.022],
			[1.69, 0.1, 0.12, -0.016], [1.74, 0.08, 0.1, -0.012], [1.768, 0.036, 0.05, -0.008]], skin, 12)
	# Mũi, tai, miệng.
	var tip := Vector3(0, 1.592, -0.172)
	var bridge := Vector3(0, 1.655, -0.138)
	for side: float in [-1.0, 1.0]:
		var wing := Vector3(side * 0.02, 1.588, -0.138)
		body.add_polygon([bridge, tip, wing], Vector3(side, 0.2, -0.6).normalized(), Transform3D.IDENTITY, skin.lightened(0.05 * side))
		body.add_polygon([tip, wing, Vector3(0, 1.582, -0.138)], Vector3(0, -1, -0.2).normalized(), Transform3D.IDENTITY, skin.darkened(0.25))
		body.rounded(Vector3(0.018, 0.055, 0.035), Transform3D(Basis.IDENTITY, Vector3(side * 0.104, 1.625, -0.012)), skin.darkened(0.06))
		var eye := Vector3(side * 0.04, 1.645, -0.134)
		body.box(Vector3(0.032, 0.015, 0.012), eye, Color(0.9, 0.78, 0.35, MeshMerger.GLOW) if is_undead else Color(0.86, 0.85, 0.82))
		body.box(Vector3(0.012, 0.015, 0.006), eye + Vector3(0, 0, -0.006), Color(0.1, 0.08, 0.07))
		body.box(Vector3(0.042, 0.009, 0.014), eye + Vector3(0, 0.021, -0.001), hair.darkened(0.2))
	body.box(Vector3(0.05, 0.009, 0.01), Vector3(0, 1.545, -0.134), skin.darkened(0.45).lerp(BLOOD, 0.35))
	if is_covered:
		return
	body.loft([[1.695, 0.106, 0.118, -0.004], [1.735, 0.1, 0.116, -0.008], [1.775, 0.074, 0.092, -0.01], [1.795, 0.03, 0.045, -0.01]], hair, 11)
	body.loft([[1.56 if variant % 2 else 1.61, 0.085, 0.045, 0.058], [1.65, 0.108, 0.062, 0.048], [1.72, 0.106, 0.075, 0.038]], hair.darkened(0.08), 9)
	if variant == 2:
		body.loft([[1.49, 0.045, 0.04, -0.082], [1.515, 0.072, 0.07, -0.062], [1.555, 0.09, 0.04, -0.07]], hair, 9)


static func _add_torso(body: MeshMerger, skin: Color, shirt: Color) -> void:
	body.loft([[0.8, 0.17, 0.115], [0.88, 0.178, 0.118], [1.0, 0.168, 0.108], [1.14, 0.19, 0.12, -0.004], [1.28, 0.218, 0.13, -0.006],
			[1.37, 0.236, 0.108, 0.002], [1.44, 0.13, 0.085, 0.008]], shirt, 12)
	# Bờ vai nối thân với tay áo, dựng dọc theo trục X.
	for side: float in [-1.0, 1.0]:
		var across := Transform3D(Basis(Vector3.BACK, -side * PI / 2.0), Vector3(0, 1.355, 0.002))
		body.loft([[0.1, 0.085, 0.092], [0.2, 0.082, 0.09], [0.28, 0.07, 0.078], [0.33, 0.036, 0.042]], shirt.darkened(0.03), 9, across)
	body.loft([[0.845, 0.183, 0.123], [0.89, 0.183, 0.123]], BELT, 12)
	body.box(Vector3(0.05, 0.04, 0.012), Vector3(0, 0.867, -0.122), Color(0.62, 0.58, 0.45, MeshMerger.METAL))
	body.loft([[1.425, 0.1, 0.09, 0.006], [1.465, 0.075, 0.075, 0.006]], shirt.lightened(0.1), 10)
	# Nẹp áo và túi ngực.
	body.box(Vector3(0.022, 0.42, 0.012), Vector3(0, 1.17, -0.126), shirt.darkened(0.22))
	body.box(Vector3(0.075, 0.07, 0.014), Vector3(0.095, 1.27, -0.124), shirt.darkened(0.14))


# Gốc ở giữa cánh tay, vai ở y = 0.3.
static func _add_arm(arm: MeshMerger, skin: Color, shirt: Color, hand: Color, side: float) -> void:
	arm.loft([[-0.27, 0.033, 0.036], [-0.12, 0.045, 0.048], [0.0, 0.042, 0.046], [0.1, 0.05, 0.055]], skin, 8)
	arm.loft([[0.02, 0.056, 0.061], [0.05, 0.053, 0.058], [0.18, 0.064, 0.07], [0.27, 0.066, 0.072], [0.325, 0.035, 0.045]], shirt.darkened(0.06), 9)
	arm.loft([[-0.4, 0.016, 0.034, -0.012], [-0.35, 0.022, 0.044, -0.006], [-0.29, 0.024, 0.04], [-0.26, 0.026, 0.032]], hand, 7)
	arm.loft([[-0.355, 0.009, 0.011], [-0.3, 0.013, 0.014]], hand.darkened(0.06), 5, Transform3D(Basis.IDENTITY, Vector3(-side * 0.012, 0.015, -0.044)))


# Gốc ở giữa chân, bàn chân ở y = -0.41.
static func _add_leg(leg: MeshMerger, pants: Color) -> void:
	leg.loft([[-0.33, 0.058, 0.064, 0.006], [-0.2, 0.062, 0.07, 0.01], [-0.02, 0.068, 0.074], [0.06, 0.07, 0.077], [0.25, 0.09, 0.098], [0.42, 0.092, 0.104]], pants, 9)
	leg.loft([[-0.41, 0.056, 0.135, -0.045], [-0.385, 0.06, 0.14, -0.045], [-0.35, 0.054, 0.115, -0.03], [-0.29, 0.05, 0.062, 0.008]], SHOE, 10)
	leg.loft([[-0.415, 0.06, 0.14, -0.045], [-0.395, 0.062, 0.143, -0.045]], SHOE.lightened(0.16), 10)
