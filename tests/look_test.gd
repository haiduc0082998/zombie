extends "res://tests/test_case.gd"
## Hình dáng: thân zombie nướng sẵn có xương, động tác, cây cối nhiều mặt, nhà, xe và đồ đạc. Cách chạy: xem README.md.

const LeafRounder := preload("res://tools/leaf_rounder.gd")
const CITY := "res://assets/city/"
const VEHICLES: Array[String] = ["car_0", "car_1", "car_2", "bus", "truck", "tank", "tractor"]
const RAIDER := "res://scenes/raiders/raider.tscn"
const SURVIVOR := "res://scenes/npcs/survivor.tscn"


func _run() -> void:
	await _frames(5)
	await _test_bodies()
	await _test_moves()
	await _test_death()
	await _test_people()
	_test_leaves()
	_test_vehicles()
	_test_war_machines()
	_test_furniture()
	await _test_buildings()


func _test_bodies() -> void:
	var bad: Array[String] = []
	var count := 0
	for file in DirAccess.get_files_at("res://scenes/zombies"):
		# Boss dùng nguyên mô hình riêng.
		if not file.ends_with(".tscn") or file == "lab_mutant.tscn":
			continue
		count += 1
		var id := file.get_basename()
		var zombie := await _spawn(id)
		var body := zombie._body
		if body == null or not body.mesh.mesh.resource_path.get_file().begins_with(id):
			bad.append(id + ": sai lưới")
		elif body.mesh.get_node_or_null(body.mesh.skeleton) != body.skeleton:
			bad.append(id + ": lưới không theo xương")
		zombie.free()
	_check("%d loại zombie đều có thân nối với xương, lỗi: %s" % [count, bad], count >= 15 and bad.is_empty())
	bad.clear()
	for file in DirAccess.get_files_at(ZombieBody.FOLDER):
		if not file.ends_with(".res"):
			continue
		var mesh: ArrayMesh = load(ZombieBody.FOLDER + file)
		var levels: Array = RenderingServer.mesh_get_surface(mesh.get_rid(), 0).get("lods", [])
		if mesh.get_surface_count() != 1 or levels.size() < 2 or mesh.surface_get_array_index_len(0) / 3 > 20000:
			bad.append(file)
	_check("mỗi thân một lần vẽ, có hình thưa cho lúc ở xa, lỗi: %s" % [bad], bad.is_empty())


func _test_moves() -> void:
	var zombie := await _spawn("zombie")
	zombie.set_physics_process(false)
	zombie.velocity = Vector3(0, 0, -1.0)
	var feet: Array[float] = []
	for i in 30:
		zombie._animate(0.05)
		feet.append(_bone(zombie, "foot.L").z)
	_check("đi thì chân bước (%.2f m)" % (feet.max() - feet.min()), feet.max() - feet.min() > 0.15)
	zombie.free()
	var crawler := await _spawn("crawler")
	crawler.set_physics_process(false)
	for i in 10:
		crawler._animate(0.05)
	_check("con bò lết nằm sát đất (đầu cao %.2f m)" % _bone(crawler, "head").y, _bone(crawler, "head").y < 0.7)
	crawler.free()
	var gunner := await _spawn("gunner")
	gunner.set_physics_process(false)
	var low := _bone(gunner, "hand.R").y
	gunner._is_aiming = true
	for i in 10:
		gunner._animate(0.05)
	await _frames(3)
	_check("con cầm súng giơ tay lên khi ngắm (%.2f -> %.2f m)" % [low, gunner._grip.global_position.y], gunner._grip.global_position.y > low + 0.1)
	gunner.free()


func _test_death() -> void:
	var zombie := await _spawn("zombie")
	zombie.get_node("Damageable").apply_damage(9999.0, null)
	await _frames(150)
	_check("chết thì ngã nằm xuống", is_instance_valid(zombie) and _bone(zombie, "head").y < 0.7)
	if is_instance_valid(zombie):
		zombie.free()


func _test_people() -> void:
	var bad: Array[String] = []
	for path: String in [RAIDER, SURVIVOR]:
		var person: Node3D = load(path).instantiate()
		person.position = Vector3(8, 0, -8)
		_room.add_child(person)
		await _frames(2)
		for part: String in ["Body", "ArmLeft/Mesh", "ArmRight/Mesh", "LegLeft/Mesh", "LegRight/Mesh"]:
			var mesh := person.get_node_or_null("Model/" + part) as MeshInstance3D
			# Một hộp chỉ có 12 tam giác.
			if mesh == null or mesh.mesh == null or mesh.mesh.get_faces().size() / 3 <= 12:
				bad.append(path.get_file() + " " + part)
		person.free()
	_check("người có thân và tay chân nhiều mặt, lỗi: %s" % [bad], bad.is_empty())


func _test_leaves() -> void:
	var boxy: Array[String] = []
	for file in DirAccess.get_files_at(LeafRounder.FOLDER):
		if LeafRounder.is_leafy(file):
			var mesh := load(LeafRounder.FOLDER + file) as ArrayMesh
			if LeafRounder.round_leaves(mesh, false) != mesh:
				boxy.append(file)
	_check("không còn tán cây hình hộp, sót: %s" % [boxy], boxy.is_empty())
	var kit := BoxMesher.new()
	kit.add_box(Vector3(2, 1.5, 2), Vector3(0, 3, 0), Color(0.26, 0.4, 0.18))
	kit.add_box(Vector3(1, 1, 1), Vector3(5, 0.5, 0), Color(0.5, 0.3, 0.2))
	var before := kit.commit(null)
	var after := LeafRounder.round_leaves(before, false)
	_check("chỉ bo tán lá, đồ khác giữ nguyên", after != before and after.surface_get_array_len(0) == 80 * 3 + BoxMesher.VERTICES_PER_BOX)


func _test_vehicles() -> void:
	var boxy: Array[String] = []
	for id: String in VEHICLES + ["../war/jeep_body"] as Array[String]:
		var path := CITY + id + (".tres" if id.contains("/") else ".res")
		var normals: PackedVector3Array = (load(path) as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
		var slanted := 0
		for normal in normals:
			if absf(normal[normal.abs().max_axis_index()]) < 0.99:
				slanted += 1
		if slanted < normals.size() * 0.25 or normals.size() / 3 > 6000:
			boxy.append("%s (%d/%d)" % [id, slanted, normals.size()])
	_check("xe có thân vát, bánh tròn, không quá nặng, lỗi: %s" % [boxy], boxy.is_empty())
	var stuck: Array[String] = []
	for id: String in VEHICLES + ["cargo"] as Array[String]:
		var opening: OpeningData = load(CITY + id + "_opening.res")
		var closed: ArrayMesh = load(CITY + id + ".res")
		if opening.frame == null or opening.frame.surface_get_array_len(0) >= closed.surface_get_array_len(0):
			stuck.append(id)
	_check("mở nắp xe thì nắp cũ không nằm lại, lỗi: %s" % [stuck], stuck.is_empty())


## Thân xe boss phải khớp hộp va chạm, nòng dài đúng tới chỗ đạn bay ra, cả chiếc không quá nặng.
func _test_war_machines() -> void:
	var tank := ArmoredBoss.new(ArmoredBoss.Model.T90)
	var carrier := ArmoredBoss.new(ArmoredBoss.Model.BTR)
	var helicopter := EnemyHelicopter.new()
	var wrong: Array[String] = []
	for entry: Array in [[tank, "t90_hull", ["t90_turret", "t90_gun"]], [carrier, "btr_hull", ["btr_turret", "btr_gun"]], [helicopter, "heli_body", ["heli_rotor", "heli_tail_rotor"]]]:
		var machine: WarMachine = entry[0]
		var triangles := 0
		for id: String in [entry[1]] + entry[2]:
			triangles += (load("res://assets/war/%s.tres" % id) as ArrayMesh).surface_get_array_len(0) / 3
		var bounds := (load("res://assets/war/%s.tres" % entry[1]) as ArrayMesh).get_aabb()
		if triangles < 3500 or triangles > 14000:
			wrong.append("%s %d tam giác" % [entry[1], triangles])
		if bounds.position.y < -0.05 or machine != helicopter and (bounds.size.x - machine.hull_size.x > 0.6 or bounds.size.z - machine.hull_size.z > 0.9):
			wrong.append("%s %s" % [entry[1], bounds])
		machine.free()
	for entry: Array in [["t90_gun", 4.7], ["btr_gun", 2.3]]:
		var reach := -(load("res://assets/war/%s.tres" % entry[0]) as ArrayMesh).get_aabb().position.z
		if absf(reach - entry[1]) > 0.1:
			wrong.append("%s dài %.2f" % [entry[0], reach])
	_check("xe boss nhiều chi tiết, khớp va chạm và miệng nòng, lỗi: %s" % [wrong], wrong.is_empty())


## Hình không được lòi xa khối va chạm (mở cửa ra vẫn đụng đúng chỗ thấy), cũng không được quá nặng.
func _test_furniture() -> void:
	var bad: Array[String] = []
	var count := 0
	for folder: String in ["res://scenes/city/containers/", "res://scenes/city/furniture/"]:
		for file in DirAccess.get_files_at(folder):
			var id := file.get_basename()
			if not file.ends_with(".tscn") or id in VEHICLES or id == "cargo":
				continue
			count += 1
			var item: Node3D = load(folder + file).instantiate()
			var solid := AABB()
			for shape: CollisionShape3D in item.find_children("*", "CollisionShape3D", true, false):
				var size := (shape.shape as BoxShape3D).size
				var box := AABB(shape.position - size / 2.0, size)
				solid = box if solid.size == Vector3.ZERO else solid.merge(box)
			var mesh := (item.get_node("Mesh") as MeshInstance3D).mesh as ArrayMesh
			var look := mesh.get_aabb()
			var triangles := mesh.surface_get_array_len(0) / 3
			# Lá cây, đèn bàn, đầu giường được cao hơn; bề ngang thì phải khớp.
			if absf(look.size.x - solid.size.x) > 0.45 or absf(look.size.z - solid.size.z) > 0.45 or look.position.y < -0.05:
				bad.append("%s lệch cỡ %s / %s" % [id, look.size, solid.size])
			if triangles < 100 or triangles > 2500:
				bad.append("%s %d tam giác" % [id, triangles])
			item.free()
	_check("%d món đồ có hình chi tiết, khớp khối va chạm, lỗi: %s" % [count, bad], count >= 20 and bad.is_empty())


func _test_buildings() -> void:
	var bad: Array[String] = []
	var count := 0
	for file in DirAccess.get_files_at(CITY):
		if not file.ends_with("_walls.res"):
			continue
		count += 1
		var data: WallData = load(CITY + file)
		if data.mesh.surface_get_array_len(0) != data.centers.size() * BoxMesher.VERTICES_PER_BOX:
			bad.append(file)
	_check("%d bộ tường vẫn đủ một hộp mỗi đoạn để phá được, lỗi: %s" % [count, bad], count > 25 and bad.is_empty())
	bad.clear()
	for id: String in ["house_0", "house_1", "house_2"]:
		var house: Node3D = load("res://scenes/city/%s.tscn" % id).instantiate()
		var slopes := 0
		for shape: CollisionShape3D in house.get_node("Body").find_children("*", "CollisionShape3D", false):
			slopes += int(absf(shape.rotation.x) > 0.2)
		if slopes != 2 or (house.get_node("Mesh") as MeshInstance3D).get_aabb().end.y < 4.5:
			bad.append(id)
		house.free()
	_check("nhà nhỏ có mái dốc và va chạm của mái, lỗi: %s" % [bad], bad.is_empty())
	var home: Node3D = load("res://scenes/city/house_0.tscn").instantiate()
	home.position = Vector3(60, 0, 60)
	_room.add_child(home)
	await _frames(2)
	var walls: BreakableWalls = home.get_node("Walls")
	_check("tường trong scene dùng đúng mesh chung", walls._mesh.mesh == walls.data.mesh)
	walls._broken[Vector2i(0, 0)] = true
	walls._mark_dirty(0)
	await _frames(2)
	var pieces := walls._pieces.mesh
	var look: float = (pieces.surface_get_arrays(0)[Mesh.ARRAY_COLOR] as PackedColorArray)[0].a
	_check("tường vỡ dở vẫn ra gạch (%.2f)" % look, absf(look - 0.8) < 0.01 and pieces.surface_get_material(0) is ShaderMaterial)
	home.free()


func _spawn(id: String) -> Zombie:
	var zombie: Zombie = load("res://scenes/zombies/%s.tscn" % id).instantiate()
	zombie.position = Vector3(8, 0, -8)
	_room.add_child(zombie)
	await _frames(2)
	return zombie


func _bone(zombie: Zombie, bone: String) -> Vector3:
	var skeleton := zombie._body.skeleton
	return zombie.global_transform.affine_inverse() * (skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone))).origin
