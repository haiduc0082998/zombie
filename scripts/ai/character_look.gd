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
		var color := MeshMerger.KEEP
		if part.name == "Head":
			color = skin
		elif part.name == "Torso":
			color = shirt
		body.add(part.mesh, part.transform, color, part.material_override)
	if not model.has_node("Helmet") and not model.has_node("Hood") and not model.has_node("Cap"):
		body.box(Vector3(0.26, 0.07, 0.26), Vector3(0, 1.77, -0.025), HAIR[variant])
		body.box(Vector3(0.26, 0.17, 0.06), Vector3(0, 1.69, 0.085), HAIR[variant])
	body.box(Vector3(0.12, 0.08, 0.12), Vector3(0, 1.475, 0), skin.darkened(0.15))
	body.box(Vector3(0.45, 0.06, 0.25), Vector3(0, 0.855, 0), BELT)
	body.box(Vector3(0.16, 0.05, 0.03), Vector3(0, 1.45, -0.115), shirt.lightened(0.12))
	if is_undead:
		body.box(Vector3(0.11, 0.035, 0.012), Vector3(0, 1.56, -0.156), BLOOD.darkened(0.4))
		body.box(Vector3(0.14, 0.2, 0.012), Vector3(-0.09 + variant * 0.06, 1.27 - variant * 0.05, -0.122), BLOOD)
		body.box(Vector3(0.1, 0.13, 0.012), Vector3(0.12 - variant * 0.05, 1.0, 0.122), BLOOD)
	var result: Dictionary[String, ArrayMesh] = {"Body": body.commit()}
	for limb: String in ["ArmLeft", "ArmRight", "LegLeft", "LegRight"]:
		var is_arm := limb.begins_with("Arm")
		var merged := MeshMerger.new()
		merged.add((model.get_node(limb + "/Mesh") as MeshInstance3D).mesh, Transform3D.IDENTITY, skin if is_arm else pants)
		if is_arm:
			# Zombie rách một bên tay áo.
			var sleeve := 0.16 if is_undead and limb == "ArmLeft" else 0.3
			merged.box(Vector3(0.135, sleeve, 0.145), Vector3(0, 0.305 - sleeve / 2.0, 0), shirt.darkened(0.08))
			merged.box(Vector3(0.09, 0.09, 0.13), Vector3(0, -0.32, -0.01), BLOOD.lerp(skin, 0.4) if is_undead else skin.darkened(0.08))
		else:
			merged.box(Vector3(0.18, 0.1, 0.28), Vector3(0, -0.365, -0.04), SHOE)
		result[limb] = merged.commit()
	return result
