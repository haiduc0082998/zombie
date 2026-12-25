extends "res://tests/test_case.gd"
## Tường phá được: máu từng mảng, vũ khí, lỗ thủng và zombie to. Cách chạy: xem README.md.

const SPOT := Vector3(12, 0, 14)

var _walls: BreakableWalls


func _run() -> void:
	await _test_partition()
	await _test_brick()
	await _test_shotgun()
	await _test_walk_through()
	await _test_brute()


func _test_partition() -> void:
	await _build(BreakableWalls.Kind.PARTITION)
	_check("tường nguyên chỉ có một khối", _walls.get_shape_owners().size() == 1)
	await _arm("knife")
	var knife_hits := await _hits_to_break(40)
	_check("dao phá vách rất chậm (%d nhát)" % knife_hits, knife_hits >= 15 and knife_hits <= 25)
	_check("chỉ vỡ đúng một mảng", _walls.broken_count() == 1 and _walls.get_shape_owners().size() > 1)
	_check("nhìn và bắn xuyên qua lỗ được", _ray(1.5).is_empty() and not _ray(0.5).is_empty())
	await _build(BreakableWalls.Kind.PARTITION)
	await _arm("axe")
	var axe_hits := await _hits_to_break(10)
	_check("rìu phá vách nhanh (%d nhát)" % axe_hits, axe_hits == 2)


func _test_brick() -> void:
	await _build(BreakableWalls.Kind.BRICK)
	await _arm("knife")
	_check("dao không phá được gạch", await _hits_to_break(25) == 0)
	await _arm("axe")
	var axe_hits := await _hits_to_break(20)
	await _build(BreakableWalls.Kind.BRICK)
	await _arm("sledgehammer")
	var hammer_hits := await _hits_to_break(20)
	_check("búa tạ phá gạch nhanh hơn rìu (%d và %d nhát)" % [hammer_hits, axe_hits], hammer_hits == 4 and axe_hits == 8)


func _test_shotgun() -> void:
	await _build(BreakableWalls.Kind.PARTITION)
	_player.weapon.holster()
	_player.pick_up(_item("shotgun"), 1)
	_player.weapon.equipped.rounds_loaded = 6
	await _stand(1.5)
	var shots := 0
	while _walls.broken_count() == 0 and shots < 6:
		_player.weapon.try_fire()
		shots += 1
		await _frames(60)
	_check("súng săn bắn thủng vách (%d phát)" % shots, _walls.broken_count() > 0 and shots <= 4)


func _test_walk_through() -> void:
	await _build(BreakableWalls.Kind.PARTITION)
	for height: float in [0.5, 1.5]:
		_strike(height, 200.0)
	await _frames(3)
	await _stand(1.5)
	await _hold("move_forward", 70)
	_check("đi lọt qua lỗ thủng", _player.position.z < SPOT.z - 1.4)


func _test_brute() -> void:
	await _build(BreakableWalls.Kind.BRICK)
	_player.position = SPOT + Vector3(0, 0.05, -5.0)
	_player.stats.health = 100.0
	var walker := await _chase("zombie")
	await _frames(400)
	_check("zombie thường không đập tường", _walls.broken_count() == 0)
	walker.free()
	var brute := await _chase("brute")
	for i in 60:
		_player.stats.health = 100.0
		await _frames(60)
		if brute.global_position.z < SPOT.z - 1.3:
			break
	_check("brute đập tường gạch rồi chui qua (vỡ %d mảng)" % _walls.broken_count(),
			_walls.broken_count() >= 2 and brute.global_position.z < SPOT.z - 1.3)
	brute.free()


## Thả ở phía bên kia tường, cho đi thẳng tới người chơi.
func _chase(id: String) -> Zombie:
	var zombie: Zombie = load("res://scenes/zombies/%s.tscn" % id).instantiate()
	zombie.position = SPOT + Vector3(0, 0.05, 1.0)
	_room.add_child(zombie)
	await _frames(3)
	zombie.hear_noise(_player.position, 50.0)
	zombie.search_seconds = 1000.0
	return zombie


# Tường dài 9 m, cao 3 m, chắn ngang trước mặt.
func _build(kind: BreakableWalls.Kind) -> void:
	if is_instance_valid(_walls):
		_walls.free()
	var data := WallData.new()
	var size := Vector3(9, 3, 0.2)
	data.add(Vector3(0, 1.5, 0), size, Color.GRAY, kind)
	var mesher := BoxMesher.new()
	mesher.add_box(size, Vector3(0, 1.5, 0), Color.GRAY)
	data.mesh = mesher.commit(StandardMaterial3D.new())
	_walls = BreakableWalls.new()
	_walls.data = data
	var mesh := MeshInstance3D.new()
	mesh.name = "Mesh"
	mesh.mesh = data.mesh
	_walls.add_child(mesh)
	var damageable := Damageable.new()
	damageable.name = "Damageable"
	_walls.add_child(damageable)
	_walls.position = SPOT + Vector3(0, 0, -1.0)
	_room.add_child(_walls)
	await _frames(2)


func _item(id: String) -> ItemData:
	return (load("res://resources/items/%s.tres" % id) as ItemData).make_instance()


func _arm(id: String) -> void:
	_player.weapon.holster()
	_player.equipment.put(Equipment.Slot.MELEE, null)
	_player.pick_up(_item(id), 1)
	if _player.weapon.equipped == null:
		await _press_key(KEY_4)


func _stand(look_height: float) -> void:
	_player.position = SPOT + Vector3(0, 0.03, 0.2)
	_player.velocity = Vector3.ZERO
	await _frames(5)
	await _look_at(SPOT + Vector3(0, look_height, -1.0))


## Số nhát tới khi thêm một mảng vỡ; 0 nếu đánh hết `limit` nhát vẫn chưa.
func _hits_to_break(limit: int) -> int:
	await _stand(1.5)
	var before := _walls.broken_count()
	for i in limit:
		_player.weapon.try_fire()
		await _frames(ceili(_player.weapon.equipped.fire_interval * 60.0) + 2)
		if _walls.broken_count() > before:
			return i + 1
	return 0


func _strike(height: float, amount: float) -> void:
	(_walls.get_node("Damageable") as Damageable).apply_damage_at(SPOT + Vector3(0, height, -0.9), amount, _player)


func _ray(height: float) -> Dictionary:
	return _player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			SPOT + Vector3(0, height, 0), SPOT + Vector3(0, height, -2), 1))
