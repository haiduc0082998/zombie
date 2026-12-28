extends "res://tools/build_city.gd"
## Dựng lại hình của mọi nhà, xe hỏng và đồ đạc mà không đụng tới bản đồ: ô phố, cây cối, navmesh giữ nguyên.
##   godot --headless --path . --script res://tools/build_models.gd
## Chỉ ghi mesh, trừ nhà nhỏ có mái ngói (thêm va chạm của mái) thì ghi cả scene.
## Đổi vị trí tường, cửa hay va chạm khác thì phải chạy build_city.gd.

const War := preload("res://tools/war_shapes.gd")
const ROOFED: Array[String] = ["house_0", "house_1", "house_2"]
## Đánh dấu ô nhìn từ xa đã có mái, để chạy lại không chồng thêm.
const ROOF_MARK := &"has_roofs"


func _run() -> void:
	_material = load("res://assets/city/vertex_color.tres")
	_make_facade()
	_build_containers()
	_build_furniture()
	_build_wrecks()
	_build_buildings()
	load("res://tools/build_wild.gd").new(self).build_assets()
	load("res://tools/build_outskirts.gd").new(self).build_assets()
	_roof_far_houses()
	_build_jeep()
	_build_war_machines()
	_build_bed()
	quit()


func _build_jeep() -> void:
	var body := Kit.new()
	Shapes.jeep(body)
	var wheel := Kit.new()
	Shapes.jeep_wheel(wheel)
	_save_war_mesh(body, "jeep_body")
	_save_war_mesh(wheel, "jeep_wheel")


## Xe tăng, xe bọc thép và trực thăng địch.
func _build_war_machines() -> void:
	var shapes: Dictionary[String, Callable] = {
		"t90_hull": War.t90_hull, "t90_turret": War.t90_turret, "t90_gun": War.t90_gun,
		"btr_hull": War.btr_hull, "btr_turret": War.btr_turret, "btr_gun": War.btr_gun,
		"heli_body": War.heli_body, "heli_rotor": War.heli_rotor, "heli_tail_rotor": War.heli_tail_rotor,
	}
	for id in shapes:
		var kit := Kit.new()
		shapes[id].call(kit)
		_save_war_mesh(kit, id)


func _save_war_mesh(kit: Kit, id: String) -> void:
	var path := "res://assets/war/%s.tres" % id
	var error := ResourceSaver.save(kit.commit(load(MeshMerger.MATERIAL_PATH)), path)
	assert(error == OK, "Không ghi được " + path)


## Giường người chơi tự đóng: giường gỗ hẹp, đầu giường ở -Z.
func _build_bed() -> void:
	var drawn := Kit.new()
	Furniture.old_bed(drawn, Color(0.35, 0.42, 0.5))
	var kit := Kit.new()
	kit.put(drawn, Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(0.68, 1, 1)), Vector3.ZERO))
	var error := ResourceSaver.save(kit.commit(_facade), "res://assets/buildings/bed_mesh.tres")
	assert(error == OK, "Không ghi được giường")


func _save_scene(scene_root: Node, path: String) -> void:
	if path.get_file().get_basename() in ROOFED:
		super(scene_root, path)
	else:
		scene_root.free()


## Hình nhìn từ xa của nhà nhỏ có thêm mái dốc, không thì lại gần mái mới hiện ra.
func _roof_far_houses() -> void:
	var count := 0
	for file in DirAccess.get_files_at("res://scenes/city/chunks"):
		var path := "res://assets/city/%s.res" % file.get_basename().replace("chunk_", "far_")
		if not ResourceLoader.exists(path):
			continue
		var far: ArrayMesh = load(path)
		if far.has_meta(ROOF_MARK):
			continue
		var kit := Kit.new()
		var chunk := (load("res://scenes/city/chunks/" + file) as PackedScene).instantiate()
		for child in chunk.get_children():
			var id := child.scene_file_path.get_file().get_basename()
			if id in ROOFED:
				for part: Array in _far_parts[id]:
					# Tường và trần đã có sẵn; chỉ thêm hai tấm mái nghiêng.
					if (part[3] as Basis).is_equal_approx(Basis.IDENTITY):
						continue
					var at: Transform3D = (child as Node3D).transform
					kit.add_box(part[0], at * (part[1] as Vector3), part[2], at.basis * (part[3] as Basis))
		chunk.free()
		if kit.vertices.is_empty():
			continue
		# Chỉ lấy đỉnh, pháp tuyến và màu: các mảng còn lại sẽ lệch số đỉnh khi nối thêm mái.
		var old := far.surface_get_arrays(0)
		assert(old[Mesh.ARRAY_INDEX] == null, "Mesh nhìn từ xa phải không có chỉ số")
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = old[Mesh.ARRAY_VERTEX] + kit.vertices
		arrays[Mesh.ARRAY_NORMAL] = old[Mesh.ARRAY_NORMAL] + kit.normals
		arrays[Mesh.ARRAY_COLOR] = old[Mesh.ARRAY_COLOR] + kit.colors
		var roofed := BoxMesher.from_arrays(arrays, far.surface_get_material(0))
		roofed.set_meta(ROOF_MARK, true)
		_save_resource(roofed, path.get_file().get_basename())
		count += 1
	print("Thêm mái cho %d ô nhìn từ xa" % count)
