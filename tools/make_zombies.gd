extends SceneTree
## Nướng các mô hình trong models/ thành thân zombie nhẹ: mỗi loại một lưới tam giác một bề mặt (một lượt vẽ),
## màu nằm trong đỉnh, có sẵn hai mức chi tiết thấp hơn cho lúc ở xa. Mọi loại chung một bộ xương và 25 động tác.
## Sửa LOOKS rồi chạy lại:
##   godot --headless --path . --script res://tools/make_zombies.gd
## Tọa độ: mét, chân ở y = 0, mặt hướng +Z (ZombieBody tự xoay lại cho khớp với game).

const OUT := "res://assets/characters/zombies/"
const MOVES := "res://models/Zombie_Gravewalker_Realistic_25_Animations.glb"
## Mỗi mô hình: file, rồi từng vật liệu (khớp theo đoạn đầu tên): [vùng màu, số tam giác giữ lại].
const BODIES := {
	"ragged": ["res://models/Zombie_Run_Climb.glb", {
		"01": ["skin", 2600], "02": ["skin", 1000], "03": ["skin", 1900], "25": ["wound", 300], "06": ["wound", 130],
		"05": ["dark", 420], "07": ["dark", 200], "08": ["teeth", 600], "09": ["eye", 260], "10": ["dark", 90],
		"11": ["hair", 500], "12": ["hair", 128], "13": ["shirt", 482], "14": ["patch", 76], "15": ["patch", 200],
		"16": ["pants", 900], "17": ["pants", 14], "18": ["pants", 250], "19": ["boots", 700], "20": ["boots", 300],
		"21": ["boots", 100], "22": ["belt", 300], "23": ["metal", 160], "24": ["nail", 240],
	}],
	"worn": ["res://models/Zombie_Gravewalker_Realistic_25_Animations.glb", {
		"Head": ["skin", 4200], "Neck": ["skin", 500], "Ear": ["skin", 300], "Skin | ash": ["skin", 2300], "Skin | weathered": ["skin", 200],
		"Skin | recessed": ["dark", 150], "Hands": ["nail", 220], "Hair": ["hair", 500], "Shirt": ["patch", 600],
		"Jacket | weathered": ["shirt", 1300], "Jacket | frayed": ["shirt", 700], "Trousers | worn": ["pants", 1500],
		"Trousers | seam": ["", 0], "Boots | worn": ["boots", 900], "Boots | rubber": ["boots", 1500], "Boots | dirty": ["boots", 200],
		"Belt": ["belt", 160], "Hardware": ["metal", 420], "Seam": ["", 0], "Bandage": ["bandage", 260],
	}],
}
## Mức chi tiết: phần tam giác giữ lại và sai số cho phép (mét), engine tự chọn theo cỡ trên màn hình.
const LODS: Array[Array] = [[0.35, 0.006], [0.1, 0.022]]
const TORSO: Array[String] = ["pelvis", "spine", "chest"]

const STEEL := Color(0.3, 0.31, 0.33, 0.55)
const BLOOD := Color(0.27, 0.03, 0.025)
const GLOW := 0.0

## Mỗi loại: thân, màu từng vùng (thiếu = màu gốc), độ máu me, và hàm thêm chi tiết.
const LOOKS := {
	"zombie": ["ragged", {"skin": Color(0.47, 0.55, 0.42), "shirt": Color(0.34, 0.3, 0.27), "pants": Color(0.22, 0.24, 0.29)}, 0.5, ""],
	"zombie_1": ["worn", {"skin": Color(0.53, 0.55, 0.44)}, 0.45, ""],
	"zombie_2": ["ragged", {"skin": Color(0.55, 0.53, 0.45), "shirt": Color(0.24, 0.31, 0.38), "pants": Color(0.3, 0.26, 0.2), "hair": Color(0.32, 0.22, 0.14)}, 0.6, ""],
	"zombie_3": ["worn", {"skin": Color(0.46, 0.53, 0.47), "shirt": Color(0.33, 0.17, 0.15), "pants": Color(0.21, 0.2, 0.2), "patch": Color(0.42, 0.42, 0.4)}, 0.6, ""],
	"runner": ["ragged", {"skin": Color(0.62, 0.5, 0.43), "shirt": Color(0.5, 0.15, 0.12), "pants": Color(0.14, 0.14, 0.17)}, 0.8, ""],
	"brute": ["worn", {"skin": Color(0.45, 0.46, 0.38), "shirt": Color(0.27, 0.28, 0.2)}, 0.7, "brute"],
	"screamer": ["ragged", {"skin": Color(0.74, 0.72, 0.67), "shirt": Color(0.62, 0.6, 0.54), "pants": Color(0.48, 0.46, 0.43), "hair": Color(0.7, 0.68, 0.62)}, 0.9, "screamer"],
	"crawler": ["ragged", {"skin": Color(0.5, 0.47, 0.36), "shirt": Color(0.28, 0.31, 0.37)}, 1.0, "crawler"],
	"soldier_zombie": ["worn", {"skin": Color(0.47, 0.52, 0.42), "shirt": Color(0.31, 0.34, 0.21), "pants": Color(0.26, 0.28, 0.18), "patch": Color(0.24, 0.26, 0.17)}, 0.5, "soldier"],
	"police_zombie": ["ragged", {"skin": Color(0.5, 0.55, 0.46), "shirt": Color(0.13, 0.18, 0.34), "patch": Color(0.1, 0.13, 0.25), "pants": Color(0.09, 0.1, 0.16)}, 0.4, "police"],
	"commando_zombie": ["worn", {"skin": Color(0.36, 0.43, 0.36), "shirt": Color(0.1, 0.11, 0.12), "pants": Color(0.09, 0.095, 0.1), "patch": Color(0.08, 0.085, 0.09)}, 0.25, "commando"],
	"bomber": ["ragged", {"skin": Color(0.62, 0.36, 0.27), "shirt": Color(0.36, 0.2, 0.15), "patch": Color(0.55, 0.28, 0.18)}, 0.5, "bomber"],
	"toxic": ["ragged", {"skin": Color(0.36, 0.56, 0.22), "shirt": Color(0.19, 0.26, 0.13), "pants": Color(0.17, 0.2, 0.13), "hair": Color(0.14, 0.2, 0.08)}, 0.0, "toxic"],
	"wrecker": ["worn", {"skin": Color(0.46, 0.4, 0.37), "shirt": Color(0.2, 0.17, 0.15), "pants": Color(0.24, 0.22, 0.2)}, 0.6, "wrecker"],
	"gunner": ["worn", {"skin": Color(0.5, 0.52, 0.42), "shirt": Color(0.24, 0.25, 0.17), "pants": Color(0.21, 0.2, 0.15), "patch": Color(0.15, 0.15, 0.13)}, 0.4, "gunner"],
	"leaper": ["ragged", {"skin": Color(0.55, 0.4, 0.43), "shirt": Color(0.27, 0.12, 0.17), "pants": Color(0.14, 0.12, 0.16), "hair": Color(0.1, 0.07, 0.09)}, 1.0, "leaper"],
	"stalker": ["worn", {"skin": Color(0.52, 0.58, 0.67), "shirt": Color(0.14, 0.16, 0.22), "pants": Color(0.11, 0.12, 0.17), "patch": Color(0.18, 0.2, 0.26)}, 0.3, "stalker"],
	"shaman": ["worn", {"skin": Color(0.6, 0.65, 0.54), "shirt": Color(0.19, 0.12, 0.25), "pants": Color(0.13, 0.1, 0.16), "patch": Color(0.27, 0.17, 0.33)}, 0.2, "shaman"],
}
## Màu mắt tự sáng; con trăng máu thì vật liệu đổi hết sang đỏ.
const EYES := {"": Color(0.95, 0.78, 0.3), "commando_zombie": Color(0.35, 1, 0.4), "bomber": Color(1, 0.6, 0.15), "toxic": Color(0.6, 1, 0.25),
	"stalker": Color(0.65, 0.85, 1), "shaman": Color(0.4, 1, 0.5), "leaper": Color(1, 0.45, 0.6), "screamer": Color(0.95, 0.95, 0.9)}
const WORN_EYES: Array[Vector3] = [Vector3(-0.0516, 1.649, 0.133), Vector3(0.0224, 1.649, 0.134)]

## Đầu tên vật liệu của đế giày trong mô hình gốc.
const SOLES: Array[String] = ["20", "Boots | rubber"]

var _skeleton: Skeleton3D
var _sources: Dictionary = {}
var _noise := FastNoiseLite.new()

# Lưới đang dựng.
var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _uvs := PackedVector2Array()
var _bones := PackedInt32Array()
var _weights := PackedFloat32Array()
var _groups: Array[PackedInt32Array] = []


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	_noise.frequency = 9.0
	_make_rig()
	for body: String in BODIES:
		_sources[body] = _reduce(BODIES[body][0], BODIES[body][1])
	for id: String in LOOKS:
		_make(id)
	quit()


# --- Bộ xương và động tác dùng chung ---

func _make_rig() -> void:
	var source: Node3D = (load(MOVES) as PackedScene).instantiate()
	var old: Skeleton3D = source.find_children("*", "Skeleton3D", true, false)[0]
	var rig := Node3D.new()
	rig.name = "Rig"
	var holder := Node3D.new()
	holder.name = "Zombie_Rig"
	rig.add_child(holder)
	holder.owner = rig
	_skeleton = Skeleton3D.new()
	_skeleton.name = "Skeleton3D"
	holder.add_child(_skeleton)
	_skeleton.owner = rig
	for i in old.get_bone_count():
		_skeleton.add_bone(old.get_bone_name(i))
	for i in old.get_bone_count():
		_skeleton.set_bone_parent(i, old.get_bone_parent(i))
		_skeleton.set_bone_rest(i, old.get_bone_rest(i))
	_skeleton.reset_bone_poses()
	var skin := Skin.new()
	for i in _skeleton.get_bone_count():
		skin.add_named_bind(_skeleton.get_bone_name(i), old.get_bone_global_rest(i).affine_inverse())
	var mesh := MeshInstance3D.new()
	mesh.name = "Mesh"
	mesh.skin = skin
	_skeleton.add_child(mesh)
	mesh.owner = rig
	# Mặc định của Godot là để trống: lưới không theo xương và đứng im một dáng.
	mesh.skeleton = NodePath("..")
	var library := AnimationLibrary.new()
	var old_player: AnimationPlayer = source.get_node("AnimationPlayer")
	for title in old_player.get_animation_list():
		library.add_animation(title, old_player.get_animation(title).duplicate(true))
	var player := AnimationPlayer.new()
	player.name = "AnimationPlayer"
	player.add_animation_library(&"", library)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	rig.add_child(player)
	player.owner = rig
	var scene := PackedScene.new()
	scene.pack(rig)
	print("rig: ", error_string(ResourceSaver.save(scene, OUT + "rig.scn", ResourceSaver.FLAG_COMPRESS)))
	source.free()


# --- Rút gọn mô hình gốc ---

## Trả về từng bề mặt đã rút gọn: vùng màu và các mảng đỉnh gọn lại, màu đã gồm cả ảnh vân.
func _reduce(path: String, plan: Dictionary) -> Array[Dictionary]:
	var source: Node3D = (load(path) as PackedScene).instantiate()
	var instance: MeshInstance3D = source.find_children("*", "MeshInstance3D", true, false)[0]
	var old: Skeleton3D = source.find_children("*", "Skeleton3D", true, false)[0]
	var bind_to_bone: PackedInt32Array = []
	for i in instance.skin.get_bind_count():
		var bone_name := instance.skin.get_bind_name(i)
		bind_to_bone.append(_skeleton.find_bone(bone_name if bone_name else old.get_bone_name(instance.skin.get_bind_bone(i))))
	var result: Array[Dictionary] = []
	for surface in instance.mesh.get_surface_count():
		var material := instance.mesh.surface_get_material(surface) as BaseMaterial3D
		var entry: Array = []
		for start: String in plan:
			if material.resource_name.begins_with(start):
				entry = plan[start]
		assert(not entry.is_empty(), material.resource_name)
		if entry[1] == 0:
			continue
		var arrays := _weld(instance.mesh.surface_get_arrays(surface))
		var image: Image = null
		if material.albedo_texture:
			image = material.albedo_texture.get_image()
			image.decompress()
			# Ảnh nhỏ thì mỗi điểm đã là màu trung bình của vùng quanh đỉnh.
			image.resize(128, 128, Image.INTERPOLATE_LANCZOS)
		var kept := _simplify(arrays, entry[1])
		var map: Dictionary[int, int] = {}
		var part := {"zone": entry[0], "points": PackedVector3Array(), "normals": PackedVector3Array(), "colors": PackedColorArray(),
				"bones": PackedInt32Array(), "weights": PackedFloat32Array(), "indices": PackedInt32Array()}
		for index in kept:
			if not map.has(index):
				map[index] = map.size()
				var at: Vector3 = arrays[Mesh.ARRAY_VERTEX][index]
				# Mặt trên của đế giày được kéo lên cho khít với mũi giày.
				if at.y > 0.03 and at.y < 0.09 and SOLES.any(material.resource_name.begins_with):
					at.y += 0.022
				part["points"].append(at)
				part["normals"].append(arrays[Mesh.ARRAY_NORMAL][index])
				var color := material.albedo_color
				if image:
					var uv: Vector2 = arrays[Mesh.ARRAY_TEX_UV][index]
					color *= image.get_pixel(int(fposmod(uv.x, 1.0) * 127.0), int(fposmod(uv.y, 1.0) * 127.0))
				part["colors"].append(color)
				for i in 4:
					part["bones"].append(bind_to_bone[arrays[Mesh.ARRAY_BONES][index * 4 + i]])
					part["weights"].append(arrays[Mesh.ARRAY_WEIGHTS][index * 4 + i])
			part["indices"].append(map[index])
		result.append(part)
	source.free()
	return result


## Nhập các đỉnh trùng chỗ làm một, không thì mỗi mặt là một mảnh rời và không rút gọn được.
static func _weld(arrays: Array) -> Array:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var first: Dictionary[Vector3i, int] = {}
	var same: PackedInt32Array = []
	for i in points.size():
		var key := Vector3i((points[i] * 20000.0).round())
		if first.has(key):
			normals[first[key]] += normals[i]
		else:
			first[key] = i
		same.append(first[key])
	for i: int in first.values():
		normals[i] = normals[i].normalized() if normals[i].length_squared() > 0.0001 else Vector3.UP
	var indices := PackedInt32Array()
	var source: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for t in range(0, source.size(), 3):
		var a := same[source[t]]
		var b := same[source[t + 1]]
		var c := same[source[t + 2]]
		if a != b and b != c and c != a:
			indices.append_array([a, b, c])
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays


static func _simplify(arrays: Array, triangles: int) -> PackedInt32Array:
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if indices.size() <= triangles * 3:
		return indices
	var tool := SurfaceTool.new()
	tool.create_from_arrays(arrays)
	var kept := tool.generate_lod(1.0, triangles * 3)
	return kept if kept.size() >= 3 else indices


# --- Dựng từng loại ---

func _make(id: String) -> void:
	var look: Array = LOOKS[id]
	_points.clear()
	_normals.clear()
	_colors.clear()
	_uvs.clear()
	_bones.clear()
	_weights.clear()
	_groups.clear()
	_noise.seed = hash(id)
	var eye: Color = EYES.get(id, EYES[""])
	var is_legless: bool = look[3] == "crawler"
	for part: Dictionary in _sources[look[0]]:
		_add_body_part(part, look[1], eye, look[2], is_legless)
	if look[0] == "worn":
		for at in WORN_EYES:
			_ball(at, Vector3(0.0115, 0.0065, 0.006), Color(eye, GLOW), "head", 6, 4, true)
	if look[3]:
		call("_dress_" + look[3])
	_save(id)


func _add_body_part(part: Dictionary, tints: Dictionary, eye: Color, gore: float, is_legless: bool) -> void:
	var zone: String = part["zone"]
	var colors: PackedColorArray = part["colors"]
	var mean := 0.0
	for color in colors:
		mean += color.get_luminance()
	mean = maxf(mean / colors.size(), 0.02)
	var first := _points.size()
	var points: PackedVector3Array = part["points"]
	for i in points.size():
		var at := points[i]
		var color := colors[i]
		if tints.has(zone):
			# Giữ sáng tối của vân gốc, chỉ đổi sắc.
			var tint: Color = tints[zone]
			var shade := clampf(color.get_luminance() / mean, 0.35, 1.35)
			color = Color(tint.r * shade, tint.g * shade, tint.b * shade)
		var uv := Vector2.ZERO
		if zone == "eye":
			color = Color(eye, GLOW)
			uv.x = 1.0
		else:
			color = _weather(color, at, zone, gore)
			color.a = 0.6 if zone == "metal" else 1.0
		_points.append(at)
		_normals.append(part["normals"][i])
		_colors.append(color)
		_uvs.append(uv)
	_bones.append_array(part["bones"])
	_weights.append_array(part["weights"])
	var indices := PackedInt32Array()
	var source: PackedInt32Array = part["indices"]
	for t in range(0, source.size(), 3):
		if is_legless and _is_shin(part, source[t]):
			continue
		for k in 3:
			indices.append(first + source[t + k])
	if not indices.is_empty():
		_groups.append(indices)


func _is_shin(part: Dictionary, vertex: int) -> bool:
	var amount := 0.0
	for k in 4:
		var bone := _skeleton.get_bone_name(part["bones"][vertex * 4 + k])
		if bone.begins_with("shin") or bone.begins_with("foot"):
			amount += part["weights"][vertex * 4 + k]
	return amount > 0.5


## Loang bẩn, chân lấm đất, máu ở miệng, ngực và tay.
func _weather(color: Color, at: Vector3, zone: String, gore: float) -> Color:
	var dirt := 1.0 + 0.22 * _noise.get_noise_3dv(at)
	dirt *= lerpf(0.72, 1.0, smoothstep(0.0, 0.5, at.y))
	color = Color(color.r * dirt, color.g * dirt, color.b * dirt)
	if gore <= 0.0 or zone in ["teeth", "hair", "metal"]:
		return color
	var wet := 0.0
	for spot: Array in [[Vector3(-0.01, 1.57, 0.17), 0.075], [Vector3(0.03, 1.27, 0.13), 0.2], [Vector3(-0.26, 1.18, 0.42), 0.14], [Vector3(0.34, 0.85, 0.13), 0.13], [Vector3(-0.1, 0.72, 0.08), 0.16]]:
		wet = maxf(wet, 1.0 - at.distance_to(spot[0]) / (spot[1] * (0.7 + gore * 0.6)))
	wet = smoothstep(0.1, 0.45, wet + 0.35 * _noise.get_noise_3dv(at * 1.7 + Vector3.ONE * 5.0)) * minf(gore * 1.3, 0.92)
	return color.lerp(BLOOD, wet if at.y > 0.4 else 0.0)


func _save(id: String) -> void:
	var full := PackedInt32Array()
	for group in _groups:
		full.append_array(group)
	var lods := {}
	var counts: Array[int] = [full.size() / 3]
	for level in LODS:
		var indices := PackedInt32Array()
		for group in _groups:
			if group.size() / 3 < 40:
				# Chi tiết nhỏ xíu thì ở xa bỏ hẳn; mắt sáng vẫn giữ.
				if level[0] > 0.2 or _uvs[group[0]].x > 0.5:
					indices.append_array(group)
				continue
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = _points
			arrays[Mesh.ARRAY_NORMAL] = _normals
			arrays[Mesh.ARRAY_INDEX] = group
			indices.append_array(_simplify(arrays, maxi(int(group.size() / 3.0 * level[0]), 12)))
		lods[level[1]] = indices
		counts.append(indices.size() / 3)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_BONES] = _bones
	arrays[Mesh.ARRAY_WEIGHTS] = _weights
	arrays[Mesh.ARRAY_INDEX] = full
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods)
	var error := ResourceSaver.save(mesh, OUT + id + ".res", ResourceSaver.FLAG_COMPRESS)
	print("%s: %s, %d đỉnh, tam giác %s" % [id, error_string(error), _points.size(), counts])


# --- Khối thêm vào, dính cứng vào một xương ---

func _solid(mesh: Mesh, at: Transform3D, color: Color, bone: String, is_eye := false) -> void:
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var source: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var index := _skeleton.find_bone(bone)
	assert(index >= 0, bone)
	var group := PackedInt32Array()
	for t in range(0, source.size(), 3):
		var a := at * points[source[t]]
		var b := at * points[source[t + 1]]
		var c := at * points[source[t + 2]]
		var normal := (c - a).cross(b - a)
		if normal.length_squared() < 1e-14:
			continue
		normal = normal.normalized()
		# Mỗi mặt một sắc hơi khác cho rõ từng mảnh tam giác.
		var shade := 1.0 + 0.1 * _noise.get_noise_3dv((a + b + c) * 3.0) + 0.06 * normal.y
		for corner: Vector3 in [a, b, c]:
			group.append(_points.size())
			_points.append(corner)
			_normals.append(normal)
			_colors.append(Color(color.r * shade, color.g * shade, color.b * shade, color.a))
			_uvs.append(Vector2(1.0 if is_eye else 0.0, 0.0))
			_bones.append_array([index, 0, 0, 0])
			_weights.append_array([1.0, 0.0, 0.0, 0.0])
	_groups.append(group)


func _ball(at: Vector3, radii: Vector3, color: Color, bone: String, sides := 9, rings := 5, is_eye := false, is_dome := false, angles := Vector3.ZERO) -> void:
	var shape := SphereMesh.new()
	shape.radius = 1.0
	shape.height = 1.0 if is_dome else 2.0
	shape.is_hemisphere = is_dome
	shape.radial_segments = sides
	shape.rings = rings
	_solid(shape, Transform3D(Basis.from_euler(angles * PI / 180.0) * Basis.from_scale(radii), at), color, bone, is_eye)


## Nón cụt từ `from` tới `to`; `top` = 0 thì nhọn.
func _spike(from: Vector3, to: Vector3, bottom: float, top: float, color: Color, bone: String, sides := 6) -> void:
	var shape := CylinderMesh.new()
	shape.bottom_radius = bottom
	shape.top_radius = top
	shape.height = from.distance_to(to)
	shape.radial_segments = sides
	shape.rings = 0
	var turn := Basis(Quaternion(Vector3.UP, (to - from).normalized()))
	_solid(shape, Transform3D(turn, (from + to) / 2.0), color, bone)


## Vòng ôm quanh người hoặc đầu, hình bầu dục.
func _shell(at: Vector3, bottom: Vector2, top: Vector2, height: float, color: Color, bone: String, sides := 10) -> void:
	var shape := CylinderMesh.new()
	shape.bottom_radius = 1.0
	shape.top_radius = top.x / bottom.x
	shape.height = height
	shape.radial_segments = sides
	shape.rings = 0
	_solid(shape, Transform3D(Basis.from_scale(Vector3(bottom.x, 1.0, bottom.y)), at), color, bone)


func _slab(size: Vector3, at: Vector3, color: Color, bone: String, angles := Vector3.ZERO) -> void:
	var shape := BoxMesh.new()
	shape.size = size
	_solid(shape, Transform3D(Basis.from_euler(angles * PI / 180.0), at), color, bone)


## Đẩy lớp da quanh `center` phồng ra; chỉ những đỉnh thuộc các xương này.
func _swell(center: Vector3, radii: Vector3, amount: float, bones: Array[String]) -> void:
	for i in _points.size():
		var share := 0.0
		for k in 4:
			if bones.has(_skeleton.get_bone_name(_bones[i * 4 + k])):
				share += _weights[i * 4 + k]
		var offset := (_points[i] - center) / radii
		var pull := (1.0 - smoothstep(0.0, 1.0, offset.length())) * share
		if pull > 0.0:
			_points[i] += (_points[i] - center).normalized() * amount * pull


## Áo giáp ôm thân: hai tấm cong trước sau và các túi.
func _vest(plate: Color, pouch: Color) -> void:
	_shell(Vector3(-0.015, 1.24, 0.005), Vector2(0.182, 0.142), Vector2(0.168, 0.13), 0.22, plate, "chest")
	_shell(Vector3(-0.012, 1.08, 0.005), Vector2(0.172, 0.138), Vector2(0.18, 0.14), 0.1, plate.darkened(0.15), "spine")
	for x: float in [-0.115, -0.015, 0.085]:
		_slab(Vector3(0.08, 0.1, 0.045), Vector3(x, 1.07, 0.15), pouch, "spine", Vector3(-6, 0, 0))
	for x: float in [-0.12, 0.09]:
		_spike(Vector3(x, 1.36, 0.1), Vector3(x, 1.39, -0.07), 0.026, 0.026, pouch, "chest", 5)


func _helmet(shell: Color, rim: Color) -> void:
	_ball(Vector3(-0.012, 1.69, 0.045), Vector3(0.118, 0.128, 0.142), shell, "head", 12, 5, false, true)
	_spike(Vector3(-0.012, 1.682, 0.045), Vector3(-0.012, 1.7, 0.045), 0.135, 0.122, rim, "head", 12)


# --- Từng loại ---

func _dress_brute() -> void:
	_swell(Vector3(-0.01, 1.22, 0.0), Vector3(0.38, 0.38, 0.34), 0.055, TORSO)
	_swell(Vector3(-0.27, 1.27, 0.07), Vector3(0.2, 0.25, 0.2), 0.03, ["upper_arm.L", "forearm.L"] as Array[String])
	_swell(Vector3(0.25, 1.23, 0.02), Vector3(0.2, 0.25, 0.2), 0.03, ["upper_arm.R", "forearm.R"] as Array[String])


func _dress_screamer() -> void:
	# Họng rách toác, phồng lên.
	_ball(Vector3(-0.012, 1.45, 0.075), Vector3(0.055, 0.06, 0.05), Color(0.5, 0.12, 0.11), "neck", 8, 5)
	for i in 7:
		var angle := lerpf(-1.4, 1.4, i / 6.0)
		_spike(Vector3(sin(angle) * 0.085, 1.72, -0.01 - cos(angle) * 0.05), Vector3(sin(angle) * 0.13, 1.42, -0.07 - cos(angle) * 0.06), 0.022, 0.004, Color(0.72, 0.7, 0.64), "head", 4)


func _dress_crawler() -> void:
	for side: String in ["L", "R"]:
		var knee := _skeleton.get_bone_global_rest(_skeleton.find_bone("shin." + side)).origin
		_ball(knee + Vector3(0, 0.02, 0), Vector3(0.07, 0.05, 0.07), BLOOD, "thigh." + side, 7, 4)
		_spike(knee, knee + Vector3(0.01, -0.09, 0), 0.02, 0.012, Color(0.75, 0.7, 0.58), "thigh." + side, 5)


func _dress_soldier() -> void:
	_helmet(Color(0.27, 0.31, 0.19), Color(0.17, 0.19, 0.12))
	_vest(Color(0.18, 0.2, 0.13), Color(0.27, 0.3, 0.19))
	_ball(Vector3(-0.015, 1.2, -0.17), Vector3(0.14, 0.18, 0.08), Color(0.24, 0.27, 0.17), "chest", 7, 4)


func _dress_police() -> void:
	var navy := Color(0.09, 0.12, 0.24)
	_spike(Vector3(-0.012, 1.73, 0.05), Vector3(-0.012, 1.785, 0.05), 0.105, 0.112, navy, "head", 10)
	_spike(Vector3(-0.012, 1.785, 0.05), Vector3(-0.012, 1.825, 0.045), 0.145, 0.11, navy.lightened(0.06), "head", 10)
	_ball(Vector3(-0.012, 1.735, 0.15), Vector3(0.085, 0.012, 0.06), Color(0.04, 0.04, 0.05, 0.6), "head", 8, 3)
	_ball(Vector3(-0.012, 1.77, 0.158), Vector3(0.02, 0.024, 0.01), Color(0.85, 0.68, 0.25, 0.5), "head", 6, 3)
	_ball(Vector3(0.08, 1.29, 0.135), Vector3(0.026, 0.032, 0.01), Color(0.85, 0.68, 0.25, 0.5), "chest", 6, 3)


func _dress_commando() -> void:
	_helmet(Color(0.08, 0.085, 0.09), Color(0.05, 0.05, 0.055))
	_vest(Color(0.08, 0.085, 0.09), Color(0.13, 0.145, 0.14))
	_slab(Vector3(0.16, 0.055, 0.05), Vector3(-0.012, 1.655, 0.14), Color(0.12, 0.13, 0.13), "head")
	for x: float in [-0.047, 0.023]:
		_spike(Vector3(x, 1.655, 0.15), Vector3(x, 1.655, 0.195), 0.026, 0.022, Color(0.1, 0.1, 0.11), "head", 8)
		_ball(Vector3(x, 1.655, 0.195), Vector3(0.019, 0.019, 0.007), Color(0.35, 1, 0.4, GLOW), "head", 8, 4, true)


func _dress_bomber() -> void:
	_swell(Vector3(-0.01, 1.08, 0.03), Vector3(0.36, 0.36, 0.36), 0.13, TORSO)
	var skin := Color(0.52, 0.22, 0.14)
	_ball(Vector3(-0.01, 1.05, 0.09), Vector3(0.2, 0.2, 0.17), skin, "spine", 11, 7)
	for boil: Array in [[Vector3(-0.1, 1.12, 0.23), 0.052], [Vector3(0.07, 1.0, 0.245), 0.06], [Vector3(0.1, 1.17, 0.19), 0.04], [Vector3(-0.13, 0.97, 0.18), 0.045], [Vector3(-0.02, 1.2, 0.2), 0.03]]:
		_ball(boil[0], Vector3.ONE * boil[1], Color(1.0, 0.48, 0.1, GLOW), "spine", 7, 4)
		_ball(boil[0] - Vector3(0, 0, 0.022), Vector3.ONE * boil[1] * 1.22, skin.darkened(0.35), "spine", 7, 4)
	for boil: Array in [[Vector3(0.09, 1.2, -0.19), 0.06], [Vector3(-0.11, 1.12, -0.2), 0.05]]:
		_ball(boil[0], Vector3.ONE * boil[1], Color(1.0, 0.45, 0.1, GLOW), "spine", 7, 4)
	_ball(Vector3(-0.25, 1.33, 0.05), Vector3.ONE * 0.045, Color(1.0, 0.48, 0.1, GLOW), "upper_arm.L", 6, 4)


func _dress_toxic() -> void:
	var slime := Color(0.5, 1.0, 0.18, GLOW)
	var sac := Color(0.3, 0.42, 0.14)
	for spot: Array in [[Vector3(-0.06, 1.33, -0.13), 0.085, "chest"], [Vector3(0.07, 1.22, -0.14), 0.095, "chest"], [Vector3(-0.05, 1.1, -0.12), 0.07, "spine"]]:
		_ball(spot[0], Vector3.ONE * spot[1], sac, spot[2], 8, 5)
		_ball(spot[0] + Vector3(0, 0.012, -spot[1] * 0.45), Vector3.ONE * spot[1] * 0.68, slime, spot[2], 7, 4)
	for spot: Array in [[Vector3(0.05, 1.27, 0.14), 0.03, "chest"], [Vector3(-0.08, 1.18, 0.14), 0.024, "chest"], [Vector3(0.24, 1.25, 0.06), 0.03, "upper_arm.R"], [Vector3(0.12, 0.72, 0.06), 0.03, "thigh.R"]]:
		_ball(spot[0], Vector3.ONE * spot[1], slime, spot[2], 6, 4)
	# Dãi độc chảy từ miệng.
	for x: float in [-0.03, -0.008, 0.016]:
		_spike(Vector3(x, 1.565, 0.165), Vector3(x * 1.2, 1.47 + absf(x) * 1.2, 0.172), 0.008, 0.002, slime, "head", 4)


func _dress_wrecker() -> void:
	_dress_brute()
	var stone := Color(0.36, 0.34, 0.32)
	var rust := Color(0.45, 0.23, 0.12, 0.7)
	for side: Array in [["L", -1.0], ["R", 1.0]]:
		var hand := _skeleton.get_bone_global_rest(_skeleton.find_bone("hand." + side[0])).origin
		var elbow := _skeleton.get_bone_global_rest(_skeleton.find_bone("forearm." + side[0])).origin
		var shoulder := _skeleton.get_bone_global_rest(_skeleton.find_bone("upper_arm." + side[0])).origin
		var along := (hand - elbow).normalized()
		# Nắm tay bọc bê tông còn cốt thép.
		_ball(hand + along * 0.06, Vector3(0.105, 0.115, 0.11), stone, "hand." + side[0], 7, 4)
		_ball(hand - along * 0.05, Vector3(0.08, 0.075, 0.08), stone.darkened(0.12), "forearm." + side[0], 6, 4)
		for i in 3:
			var out := Vector3(cos(i * 2.1), 0.3, sin(i * 2.1)).normalized()
			_spike(hand + along * 0.08, hand + along * 0.13 + out * 0.15, 0.009, 0.007, rust, "hand." + side[0], 5)
		_ball(shoulder + Vector3(side[1] * 0.03, 0.04, 0), Vector3(0.105, 0.075, 0.11), rust, "upper_arm." + side[0], 8, 4)
	# Tấm tôn uốn quanh ngực, đinh tán và thanh ray đeo lưng.
	_shell(Vector3(-0.015, 1.27, 0.005), Vector2(0.225, 0.185), Vector2(0.195, 0.16), 0.17, rust, "chest", 7)
	_shell(Vector3(-0.015, 1.12, 0.005), Vector2(0.2, 0.17), Vector2(0.215, 0.18), 0.12, rust.darkened(0.25), "spine", 7)
	for x: float in [-0.1, -0.015, 0.07]:
		_ball(Vector3(x, 1.27, 0.178), Vector3.ONE * 0.016, stone, "chest", 5, 3)
	_slab(Vector3(0.05, 0.5, 0.05), Vector3(-0.09, 1.28, -0.2), stone.darkened(0.2), "chest", Vector3(0, 0, 12))
	_slab(Vector3(0.05, 0.46, 0.05), Vector3(0.07, 1.3, -0.2), stone.darkened(0.3), "chest", Vector3(0, 0, -16))


func _dress_gunner() -> void:
	_vest(Color(0.14, 0.14, 0.12), Color(0.22, 0.21, 0.15))
	_shell(Vector3(-0.012, 1.722, 0.047), Vector2(0.092, 0.116), Vector2(0.086, 0.11), 0.036, Color(0.5, 0.07, 0.06), "head", 12)
	_spike(Vector3(-0.012, 1.72, -0.065), Vector3(0.03, 1.6, -0.12), 0.018, 0.006, Color(0.45, 0.06, 0.05), "head", 4)
	# Dây đạn chéo ngực.
	for i in 9:
		var t := i / 8.0
		var at := Vector3(lerpf(-0.14, 0.13, t), lerpf(1.36, 1.03, t), 0.165 + 0.02 * sin(t * PI))
		_spike(at + Vector3(-0.022, -0.02, 0), at + Vector3(0.022, 0.02, 0), 0.012, 0.007, Color(0.8, 0.6, 0.22, 0.5), "chest", 6)


func _dress_leaper() -> void:
	var bone := Color(0.8, 0.75, 0.62)
	for i in 6:
		var y := 1.42 - i * 0.085
		var size := 0.17 - absf(i - 2) * 0.022
		_spike(Vector3(-0.015, y, -0.085), Vector3(-0.015, y + 0.06, -0.085 - size), 0.026, 0.0, bone, "chest" if i < 3 else "spine", 5)
	for side: String in ["L", "R"]:
		var hand := _skeleton.get_bone_global_rest(_skeleton.find_bone("hand." + side)).origin
		var elbow := _skeleton.get_bone_global_rest(_skeleton.find_bone("forearm." + side)).origin
		var along := (hand - elbow).normalized()
		var across := along.cross(Vector3.UP if absf(along.y) < 0.8 else Vector3.BACK).normalized()
		for i in 4:
			var from := hand + along * 0.1 + across * (i - 1.5) * 0.026
			_spike(from, from + along * 0.15 + across * (i - 1.5) * 0.012, 0.011, 0.0, bone, "hand." + side, 5)
		_spike(elbow, elbow - along * 0.13, 0.024, 0.0, bone, "forearm." + side, 5)


func _dress_stalker() -> void:
	# Mũ trùm và khăn rách che nửa mặt.
	var cloth := Color(0.12, 0.13, 0.18)
	_ball(Vector3(-0.012, 1.665, 0.01), Vector3(0.118, 0.15, 0.13), cloth, "head", 10, 6)
	_ball(Vector3(-0.012, 1.745, 0.075), Vector3(0.1, 0.062, 0.11), cloth, "head", 9, 5)
	_ball(Vector3(-0.012, 1.572, 0.095), Vector3(0.084, 0.056, 0.095), cloth.lightened(0.08), "head", 9, 4)
	for i in 5:
		var x := (i - 2) * 0.075
		_spike(Vector3(x, 1.4, -0.09), Vector3(x * 1.35, 0.86 + 0.05 * (i % 2), -0.16), 0.05, 0.012, cloth, "chest", 4)


func _dress_shaman() -> void:
	var robe := Color(0.19, 0.12, 0.25)
	var glow := Color(0.35, 1.0, 0.45, GLOW)
	var bone := Color(0.78, 0.74, 0.62)
	# Áo choàng: các dải vải dài quanh hông, gắn vào hông để không vướng chân.
	for i in 9:
		var angle := i * TAU / 9.0
		var out := Vector3(sin(angle), 0, cos(angle))
		_spike(Vector3(-0.01, 0.98, 0) + out * 0.14, Vector3(-0.01, 0.42, 0) + out * 0.24, 0.062, 0.04, robe.darkened(0.12 * (i % 2)), "pelvis", 4)
	_spike(Vector3(-0.015, 1.3, 0), Vector3(-0.015, 1.43, 0.01), 0.24, 0.1, robe, "chest", 9)
	for i in 5:
		var angle := lerpf(-1.1, 1.1, i / 4.0)
		var root := Vector3(-0.012 + sin(angle) * 0.09, 1.75, 0.03)
		_spike(root, root + Vector3(sin(angle) * 0.12, 0.17 - absf(angle) * 0.05, -0.03), 0.018, 0.0, bone, "head", 5)
	_ball(Vector3(-0.015, 1.24, 0.16), Vector3(0.05, 0.05, 0.035), glow, "chest", 7, 4)
	for x: float in [-0.09, 0.06]:
		_ball(Vector3(x, 1.31, 0.13), Vector3.ONE * 0.02, bone, "chest", 6, 4)
