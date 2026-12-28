extends "res://tests/test_case.gd"
## Bảy loại zombie đột biến và độ mạnh theo giai đoạn. Cách chạy: xem README.md.


func _run() -> void:
	_test_strength()
	await _test_bomber()
	await _test_toxic()
	await _test_wrecker()
	await _test_gunner()
	await _test_leaper()
	await _test_stalker()
	await _test_shaman()
	await _test_blood()


func _test_strength() -> void:
	var health: Array[float] = []
	for stage in [0, 1, 4, 99]:
		var zombie: Zombie = load("res://scenes/zombies/zombie.tscn").instantiate()
		Mutation.strengthen(zombie, stage)
		health.append(zombie.max_health)
		zombie.free()
	_check("yếu lúc đầu, mạnh dần, có giới hạn %s" % [health],
			health[0] < 100.0 and is_equal_approx(health[1], 100.0) and health[2] > 130.0 and health[3] <= 200.0)
	var missing: Array[String] = []
	var early := 0.0
	for entry in Mutation.LIST:
		early += Mutation.mutant_weight(entry, 0, true)
		if not ResourceLoader.exists(Mutation.PATH % entry[0]) or Mutation.mutant_weight(entry, entry[2], false) <= 0.0:
			missing.append(entry[0])
	_check("trước trăng máu đầu tiên không có con đột biến", early == 0.0)
	_check("mọi loại đột biến đều có scene, lỗi: %s" % [missing], missing.is_empty())


func _test_bomber() -> void:
	await _reset()
	var fence := await _build("fence", Vector3(8, 0, -6.5))
	var bomber := await _spawn("bomber", Vector3(8, 0, -10))
	var piece: BuildingPiece = fence.get_node("BuildingPiece")
	var health := [piece.health, piece.max_health]
	piece.destroyed.connect(func() -> void: health[0] = 0.0)
	# Hàng rào che mất người chơi; bầy trăng máu thì được gọi thẳng tới.
	bomber.join_horde(_player.global_position)
	var exploded := await _until(func() -> bool: return bomber._has_exploded, 600)
	_check("con phát nổ bị hàng rào chặn thì nổ", exploded)
	if health[0] > 0.0:
		health[0] = piece.health
	_check("vụ nổ làm hỏng hàng rào (còn %d / %d)" % health, health[0] < health[1])
	await _clear([bomber, fence])

	await _reset()
	bomber = await _spawn("bomber", Vector3(8, 0, -7))
	bomber.set_physics_process(false)
	Damageable.find_on(bomber).apply_damage(999.0, _player)
	await _frames(30)
	_check("bị hạ ở gần cũng nổ trúng người chơi (%d máu)" % _player.stats.health, bomber._has_exploded and _player.stats.health < 100.0 and not _player.stats.is_dead)
	await _clear([bomber])


func _test_toxic() -> void:
	await _reset()
	var toxic := await _spawn("toxic", Vector3(8, 0, -7))
	_check("đòn của con mang độc làm trúng độc", await _until(func() -> bool: return _player.stats.is_poisoned(), 400))
	_check("màn hình báo trúng độc", _player.get_node("HUD/Bleeding").visible and _player.get_node("HUD/Bleeding").text.contains("Trúng độc"))
	toxic.set_physics_process(false)
	var health := _player.stats.health
	await _frames(60)
	_check("độc rút máu dần", _player.stats.health < health - 1.0)
	_check("hộp cứu thương giải độc", _player.stats.consume(load("res://resources/items/medkit.tres")) and not _player.stats.is_poisoned())
	Damageable.find_on(toxic).apply_damage(999.0, _player)
	await _frames(2)
	var clouds := _room.find_children("*", "HazardZone", true, false)
	_check("chết thì để lại khí độc không làm choáng đồng bọn", clouds.size() == 1 and clouds[0].spares_zombies)
	await _clear([toxic] + clouds)


func _test_wrecker() -> void:
	await _reset()
	_player.position = Vector3(8, 0, 16)
	var fence := await _build("fence", Vector3(8, 0, -7))
	var wrecker := await _spawn("wrecker", Vector3(8, 0, -12))
	await _frames(20)
	_check("con phá căn cứ nhắm vào công trình", wrecker.siege_target() == fence)
	var is_down := [false]
	(fence.get_node("BuildingPiece") as BuildingPiece).destroyed.connect(func() -> void: is_down[0] = true)
	_check("và đập sập nó", await _until(func() -> bool: return is_down[0], 700))
	await _clear([wrecker, fence])


func _test_gunner() -> void:
	await _reset()
	var gunner := await _spawn("gunner", Vector3(8, 0, -14))
	_check("con dùng súng giơ súng từ xa", await _until(func() -> bool: return gunner.is_aiming(), 300))
	_check("và bắn trúng", await _until(func() -> bool: return _player.stats.health < 95.0, 1200))
	_check("vẫn đứng ngoài tầm tay (%.1f m)" % gunner.global_position.distance_to(_player.global_position),
			gunner.global_position.distance_to(_player.global_position) > gunner.attack_range)
	gunner.daze(2.0)
	await _frames(3)
	_check("bị choáng thì ngừng bắn", not gunner.is_aiming())
	await _clear([gunner])


func _test_leaper() -> void:
	await _reset()
	var fence := await _build("fence", Vector3(8, 0, -6))
	var leaper := await _spawn("leaper", Vector3(8, 0, -10))
	var peak := [0.0]
	var leapt := await _until(func() -> bool:
		peak[0] = maxf(peak[0], leaper.global_position.y)
		return _player.stats.health < 100.0, 500)
	_check("con nhảy vồ bay qua hàng rào (cao %.1f m) và đánh trúng" % peak[0], leapt and peak[0] > 1.5)
	_check("hàng rào còn nguyên", is_instance_valid(fence))
	await _clear([leaper, fence])


func _test_stalker() -> void:
	await _reset()
	var stalker := await _spawn("stalker", Vector3(8, 0, -13))
	stalker.chase_speed = 0.0
	await _look_at(stalker.global_position + Vector3.UP)
	_check("con tàng hình khó thấy từ xa", stalker.is_hidden())
	_player.flashlight.visible = true
	await _frames(3)
	_check("đèn pin rọi vào thì lộ", not stalker.is_hidden())
	_player.flashlight.visible = false
	await _frames(3)
	Damageable.find_on(stalker).apply_damage(5.0, _player)
	await _frames(3)
	_check("trúng đòn thì lộ", not stalker.is_hidden())
	await _clear([stalker])


func _test_shaman() -> void:
	await _reset()
	_player.position = Vector3(0, 0, 18)
	var hurt := await _spawn("zombie", Vector3(8, 0, -12))
	var shaman := await _spawn("shaman", Vector3(6, 0, -12))
	Damageable.find_on(hurt).apply_damage(60.0, null)
	await _frames(200)
	_check("con hồi máu chữa cho đồng bọn (%d máu)" % hurt._health, hurt._health > 50.0)
	Damageable.find_on(shaman).apply_damage(999.0, null)
	var health := hurt._health
	await _frames(200)
	_check("hạ nó thì bầy hết được chữa", is_equal_approx(hurt._health, health))
	await _clear([hurt, shaman])


func _test_blood() -> void:
	await _reset()
	var zombie: Zombie = load("res://scenes/zombies/zombie.tscn").instantiate()
	var speed := zombie.chase_speed
	zombie.make_blood()
	zombie.position = Vector3(8, 0, -12)
	_room.add_child(zombie)
	await _frames(2)
	_check("con trăng máu nhanh hơn và mắt đỏ", zombie.chase_speed > speed and zombie._body.mesh.material_override == ZombieBody.material(true))
	zombie.vanish()
	await _frames(2)
	_check("tan biến không để lại xác", not is_instance_valid(zombie))


func _reset() -> void:
	_player.position = Vector3(8, 0, -4)
	_player.velocity = Vector3.ZERO
	_player.stats.health = 100.0
	_player.stats.poison_left = 0.0
	_player.stats.bleed_left = 0.0
	await _frames(2)


func _until(is_done: Callable, limit: int) -> bool:
	for i in limit:
		if is_done.call():
			return true
		await physics_frame
	return is_done.call()


func _build(id: String, at: Vector3) -> Node3D:
	var data: BuildingData = load("res://resources/buildings/%s.tres" % id)
	var building: Node3D = data.scene.instantiate()
	building.get_node("BuildingPiece").data = data
	building.position = at
	_room.add_child(building)
	await _frames(2)
	return building


func _spawn(type: String, at: Vector3) -> Zombie:
	var zombie: Zombie = load(Mutation.PATH % type).instantiate()
	zombie.position = at
	zombie.rotation.y = PI
	_room.add_child(zombie)
	await _frames(3)
	return zombie


func _clear(nodes: Array) -> void:
	for i in nodes.size():
		if is_instance_valid(nodes[i]):
			nodes[i].queue_free()
	await _frames(3)
