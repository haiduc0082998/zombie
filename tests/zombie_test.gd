extends "res://tests/test_case.gd"
## Giai đoạn 3: zombie phát hiện, đuổi, phá cửa, đánh và chết. Cách chạy: xem README.md.

const ZOMBIE := preload("res://scenes/zombies/zombie.tscn")


func _run() -> void:
	await _test_sight()
	await _test_hearing()
	await _test_chase_and_attack()
	await _test_obstacles()
	await _test_door()
	await _test_shooting()
	await _test_far_away()


# Con ở xa chạy thưa nhịp để nhẹ máy, nhưng tốc độ đi không được đổi.
func _test_far_away() -> void:
	_player.set_physics_process(false)
	_player.position = Vector3(5, 0, 60)
	var zombie := await _spawn(Vector3(5, 0, -6), 0.0)
	await _frames(20)
	zombie._go_to(Vector3(5, 0, -11))
	await _frames(30)
	var from := zombie.position
	await _frames(120)
	var walked := zombie.position.distance_to(from)
	_check("zombie ở xa vẫn đi đúng tốc độ (%.2f m trong 2 giây)" % walked, zombie._step_stride > 1 and absf(walked - zombie.wander_speed * 2.0) < 0.2)
	zombie.free()


func _test_sight() -> void:
	_player.position = Vector3(5, 0, -6)
	var behind := await _spawn(Vector3(5, 0, -11), 0.0)
	await _frames(30)
	_check("quay lưng thì không thấy", behind.state == Zombie.State.WANDER)
	behind.free()

	var facing := await _spawn(Vector3(5, 0, -11), PI)
	await _frames(30)
	_check("nhìn thấy thì đuổi", facing.state == Zombie.State.CHASE)
	facing.free()

	_player.position = Vector3(0, 0, 0)
	var outside := await _spawn(Vector3(0, 0, -7), PI)
	await _frames(30)
	_check("cửa đóng che tầm nhìn", outside.state == Zombie.State.WANDER)
	outside.free()


func _test_hearing() -> void:
	_player.position = Vector3(0, 0, 0)
	var zombie := await _spawn(Vector3(0, 0, -8), 0.0)
	zombie.hear_noise(Vector3.ZERO, 5.0)
	_check("tiếng động xa thì không nghe", zombie.state == Zombie.State.WANDER)
	zombie.hear_noise(Vector3.ZERO, 50.0)
	await _frames(60)
	_check("đi tới tiếng động ở gốc bản đồ", zombie.position.z > -7.0)
	zombie.free()
	zombie = await _spawn(Vector3(0, 0, -8), 0.0)
	_player.position = Vector3(0, 0, 2)
	zombie.position = Vector3(0, 0, -4)
	Input.action_press("sprint")
	await _hold("move_forward", 40)
	Input.action_release("sprint")
	_check("nghe tiếng chạy qua cửa", zombie.state == Zombie.State.SEARCH)
	zombie.free()


func _test_chase_and_attack() -> void:
	_player.position = Vector3(5, 0, -6)
	_player.stats.health = 100.0
	var zombie := await _spawn(Vector3(5, 0, -11), PI)
	await _frames(240)
	_check("đuổi kịp và đánh", _player.stats.health < 95.0)
	_check("không đánh dồn dập", _player.stats.health > 50.0)

	# Trốn ra sau nhà: mất dấu, lục tìm rồi bỏ cuộc.
	_player.position = Vector3(0, 0, 18)
	await _frames(30)
	_check("mất dấu thì đi tìm", zombie.state == Zombie.State.SEARCH)
	zombie.free()

	var searcher := await _spawn(Vector3(6, 0, -12), 0.0)
	searcher.hear_noise(Vector3(4, 0, -12), 10.0)
	await _frames(500)
	_check("tìm không thấy thì bỏ cuộc", searcher.state == Zombie.State.WANDER)
	searcher.free()

	_player.position = Vector3(0, 0, -6)
	_player.stats.is_dead = true
	var calm := await _spawn(Vector3(0, 0, -9), PI)
	await _frames(30)
	_check("bỏ qua người chơi đã chết", calm.state == Zombie.State.WANDER)
	_player.stats.is_dead = false
	calm.free()


func _test_obstacles() -> void:
	# Ngoài nhà, đối diện qua bức tường: phải đi vòng qua cửa.
	_room.get_node("Door/Interactable").interact(_player)
	await _frames(40)
	_player.position = Vector3(-2.6, 0, -0.6)
	_player.stats.health = 100.0
	var zombie := await _spawn(Vector3(3, 0, -5), 0.0)
	zombie.hear_noise(_player.position, 50.0)
	await _frames(480)
	_check("đi vòng qua cửa mở và tránh bàn", zombie.position.distance_to(_player.position) < 1.6)
	zombie.free()
	_check("cửa mở không bị phá oan", not _room.get_node("Door").is_broken)
	_player.position = Vector3(0, 0, 0)
	_room.get_node("Door/Interactable").interact(_player)
	await _frames(40)


func _test_door() -> void:
	var door: Node3D = _room.get_node("Door")
	_player.position = Vector3(0, 0, 1)
	_player.stats.health = 100.0
	var zombie := await _spawn(Vector3(0, 0, -6), PI)
	zombie.hear_noise(_player.position, 50.0)
	await _frames(150)
	_check("cửa đóng chặn zombie", not door.is_broken and zombie.position.z < -3.0)
	_check("zombie đập cửa", door.health < 100.0)
	await _frames(500)
	_check("cửa bị phá sập", door.is_broken)
	_check("zombie xông vào đánh", zombie.position.z > -2.5 and _player.stats.health < 100.0)
	zombie.free()


func _test_shooting() -> void:
	var weapon := _player.weapon
	var gun: WeaponData = load("res://resources/items/pistol.tres").make_instance()
	gun.rounds_loaded = 12
	_player.pick_up(gun, 1)
	Input.action_press("aim")
	_player.position = Vector3(6, 0, -6)
	_player.stats.health = 100.0

	var zombie := await _spawn(Vector3(6, 0, -14), 0.0)
	await _shoot_at(zombie, 1.1)
	_check("bắn thân chưa chết", zombie.state != Zombie.State.DEAD)
	_check("bị bắn thì tìm tới", zombie.state in [Zombie.State.SEARCH, Zombie.State.CHASE])
	for i in 3:
		await _shoot_at(zombie, 1.1)
	_check("bốn phát thân thì chết", zombie.state == Zombie.State.DEAD)
	await _frames(40)
	var health := _player.stats.health
	_player.position = zombie.position + Vector3(0, 0, 0.5)
	await _frames(60)
	_check("xác không cản và không đánh", _player.stats.health >= health and zombie.collision_layer == 0)

	_player.position = Vector3(6, 0, -6)
	var second := await _spawn(Vector3(6, 0, -14), 0.0)
	await _shoot_at(second, 1.65)
	_check("một phát vào đầu thì chết", second.state == Zombie.State.DEAD)
	Input.action_release("aim")


func _spawn(at: Vector3, angle: float) -> Zombie:
	var zombie: Zombie = ZOMBIE.instantiate()
	zombie.position = at
	zombie.rotation.y = angle
	_room.add_child(zombie)
	await _frames(3)
	return zombie


func _shoot_at(zombie: Zombie, height: float) -> void:
	await _frames(15)
	await _look_at(zombie.global_position + Vector3.UP * height)
	await _look_at(zombie.global_position + Vector3.UP * height)
	_player.weapon.try_fire()
