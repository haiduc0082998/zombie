extends "res://tests/test_case.gd"
## Kẻ cướp: phát hiện, bắn, đánh zombie, rơi vũ khí; zombie cảnh sát rơi súng. Cách chạy: xem README.md.


func _run() -> void:
	await _test_detection()
	await _test_shooting()
	await _test_death_drop()
	await _test_melee()
	await _test_versus_zombie()
	await _test_police_zombie()


func _test_detection() -> void:
	_player.position = Vector3(6, 0.05, -4)
	var raider := await _spawn("pistol", Vector3(6, 0, -14), 0.0)
	await _frames(30)
	_check("quay lưng thì chưa thấy", raider.state == Raider.State.PATROL)
	var friend := await _spawn("pistol", Vector3(12, 0, -14), 0.0)
	raider.rotation.y = PI
	await _frames(20)
	_check("thấy người chơi thì vào trận", raider.state == Raider.State.COMBAT)
	_check("báo động cho đồng bọn", friend.state != Raider.State.PATROL)
	raider.free()
	friend.free()


func _test_shooting() -> void:
	_player.stats.health = 100.0
	_player.position = Vector3(6, 0.05, -4)
	var raider := await _spawn("pistol", Vector3(6, 0, -13), PI)
	await _frames(35)
	_check("có thời gian phản ứng trước phát đầu", _player.stats.health == 100.0)
	await _frames(600)
	_check("bắn trúng người chơi (%.0f)" % _player.stats.health, _player.stats.health < 95.0)
	_check("không hạ gục trong 10 giây", _player.stats.health > 0.0)
	var near := raider.hit_chance(_player)
	_player.velocity = Vector3(5, 0, 0)
	_check("chạy thì khó trúng hơn", raider.hit_chance(_player) < near)
	# Trốn sau nhà.
	_player.velocity = Vector3.ZERO
	_player.position = Vector3(0, 0.05, 18)
	# Có thể hắn đang nấp thay đạn, xong mới đi tìm.
	for i in 300:
		await physics_frame
		if raider.state == Raider.State.SEARCH:
			break
	_check("mất dấu thì đi tìm", raider.state == Raider.State.SEARCH)
	raider.free()


func _test_death_drop() -> void:
	_player.stats.health = 100.0
	_player.position = Vector3(6, 0.05, -4)
	var raider := await _spawn("smg", Vector3(6, 0, -10), 0.0)
	raider.get_node("Damageable").apply_damage(999.0, _player)
	await _frames(5)
	var gun: Pickup = null
	var ammo: Pickup = null
	for pickup: Pickup in _room.find_children("*", "Pickup", true, false):
		if pickup.item.id == &"smg" and pickup.global_position.distance_to(raider.global_position) < 1.0:
			gun = pickup
		elif pickup.item.id == &"ammo_9mm" and pickup.global_position.distance_to(raider.global_position) < 1.0:
			ammo = pickup
	_check("chết thì rơi súng và đạn", raider.state == Raider.State.DEAD and gun != null and ammo != null)
	_check("súng rơi còn đạn trong băng", gun != null and gun.item.rounds_loaded > 0)
	gun.get_node("Interactable").interact(_player)
	_check("nhặt lên dùng được", _player.weapon.equipped != null and _player.weapon.equipped.id == &"smg")
	raider.free()


func _test_melee() -> void:
	_player.stats.health = 100.0
	_player.position = Vector3(6, 0.05, -4)
	var raider := await _spawn("axe", Vector3(6, 0, -10), PI)
	await _frames(240)
	_check("kẻ cầm rìu lao tới chém", _player.stats.health <= 80.0
			and raider.global_position.distance_to(_player.global_position) < 2.0)
	raider.free()


func _test_versus_zombie() -> void:
	_player.position = Vector3(-15, 0.05, 15)
	var raider := await _spawn("rifle", Vector3(8, 0, -8), 0.0)
	var zombie := await _spawn_zombie("zombie", Vector3(8, 0, -14))
	await _frames(400)
	_check("kẻ cướp bắn hạ zombie", zombie.state == Zombie.State.DEAD)
	zombie.free()
	raider.set_physics_process(false)
	# Nãy giờ nó đi lang thang, có thể đang đứng sau lưng con sắp thả.
	raider.global_position = Vector3(8, 0, -8)
	zombie = await _spawn_zombie("zombie", Vector3(8, 0, -11))
	zombie.rotation.y = PI
	zombie._wait_left = INF
	await _frames(300)
	_check("zombie cũng tấn công kẻ cướp", raider._health < raider.max_health)
	zombie.free()
	raider.free()


func _test_police_zombie() -> void:
	var police := await _spawn_zombie("police_zombie", Vector3(8, 0, -14))
	police.get_node("Damageable").apply_damage(999.0, _player)
	await _frames(3)
	var found: Dictionary[StringName, int] = {}
	for pickup: Pickup in _room.find_children("*", "Pickup", true, false):
		if pickup.global_position.distance_to(police.global_position) < 0.8:
			found[pickup.item.id] = pickup.count
	_check("cảnh sát zombie rơi súng lục và đạn", found.get(&"pistol", 0) == 1 and found.get(&"ammo_9mm", 0) == 16)


func _spawn(weapon: String, at: Vector3, angle: float) -> Raider:
	var raider: Raider = load("res://scenes/raiders/raider.tscn").instantiate()
	raider.weapon = load("res://resources/items/%s.tres" % weapon)
	raider.position = at
	raider.rotation.y = angle
	_room.add_child(raider)
	await _frames(3)
	return raider


func _spawn_zombie(type: String, at: Vector3) -> Zombie:
	var zombie: Zombie = load("res://scenes/zombies/%s.tscn" % type).instantiate()
	zombie.position = at
	zombie.rotation.y = PI
	_room.add_child(zombie)
	await _frames(3)
	return zombie
