extends "res://tests/test_case.gd"
## Các loại zombie và ô trang bị mới. Cách chạy: xem README.md.


func _run() -> void:
	await _test_types()
	await _test_gear()
	await _test_guns()


func _test_types() -> void:
	var times: Dictionary[String, int] = {}
	for type: String in ["zombie", "runner", "brute", "screamer", "crawler", "soldier_zombie"]:
		_player.position = Vector3(8, 0, -4)
		_player.stats.health = 100.0
		var zombie := await _spawn(type, Vector3(8, 0, -12))
		var frames := 0
		while _player.stats.health >= 100.0 and frames < 700:
			await physics_frame
			frames += 1
		times[type] = frames
		_check("%s thấy, đuổi và đánh trúng (%d khung)" % [type, frames], frames < 700)
		zombie.free()
	_check("runner tới nhanh nhất, crawler chậm nhất",
			times["runner"] < times["zombie"] and times["zombie"] < times["brute"] and times["brute"] < times["crawler"])

	_player.position = Vector3(8, 0, -4)
	var listener := await _spawn("zombie", Vector3(-15, 0, 15))
	listener.rotation.y = 0.0
	var screamer := await _spawn("screamer", Vector3(8, 0, -12))
	await _frames(30)
	_check("screamer gọi con ở xa", listener.state == Zombie.State.SEARCH)
	listener.free()
	screamer.free()

	var brute := await _spawn("brute", Vector3(8, 0, -12))
	var damageable: Damageable = brute.get_node("Damageable")
	damageable.apply_damage_at(brute.global_position + Vector3.UP, 100.0, _player)
	_check("brute chịu được nhiều đạn", brute.state != Zombie.State.DEAD)
	damageable.apply_damage_at(brute.global_position + Vector3.UP * 2.0, 120.0, _player)
	_check("bắn đầu hạ được brute", brute.state == Zombie.State.DEAD)


func _test_guns() -> void:
	var wall: Array[String] = []
	for id: String in ["revolver", "machine_pistol", "carbine", "sniper_rifle", "machine_gun", "auto_shotgun"]:
		var gun := _item(id) as WeaponData
		var slot := _player.equipment.slot_for(gun) as Equipment.Slot
		_player.weapon.holster()
		_player.equipment.put(slot, gun)
		_player.weapon.toggle(gun)
		_player.inventory.add(gun.ammo, 5)
		_player.weapon.start_reload()
		await _frames(ceili(gun.reload_time * 60.0) + 5)
		var loaded := gun.rounds_loaded
		if loaded != mini(5, gun.magazine_size) or not _player.weapon.try_fire() or gun.rounds_loaded != loaded - 1:
			wall.append(id)
		_player.inventory.take(gun.ammo, 99)
	_check("6 súng mới đều nạp và bắn được, lỗi: %s" % [wall], wall.is_empty())


func _test_gear() -> void:
	var gear := _player.equipment
	for id: String in ["mask", "gloves", "cargo_pants", "boots", "belt"]:
		_player.pick_up(_item(id), 1)
	_check("mặc đủ 5 món mới", gear.item_in(Equipment.Slot.MASK) and gear.item_in(Equipment.Slot.GLOVES)
			and gear.item_in(Equipment.Slot.PANTS) and gear.item_in(Equipment.Slot.BOOTS) and gear.item_in(Equipment.Slot.BELT))
	_check("quần và đai thêm 10 ô", _player.inventory.capacity == 15)
	_check("giày tăng tốc, găng nạp nhanh", gear.speed_bonus() > 0.09 and gear.reload_bonus() > 0.19)

	_player.stats.health = 50.0
	_player.inventory.add(_item("bandage"), 1)
	_player.use_slot(0)
	_check("băng gạc hồi máu", _player.stats.health >= 75.0 and _player.inventory.is_empty())

	_player.pick_up(_item("knife"), 1)
	_player.pick_up(_item("shotgun"), 1)
	_check("nhặt súng thì đổi từ dao sang súng", not _player.weapon.equipped.is_melee)
	_player.weapon.equipped.rounds_loaded = 1
	var target: Node3D = _room.get_node("TargetNear")
	_player.position = Vector3(0, 0, -6)
	await _look_at(target.global_position + Vector3.UP * 1.0)
	_player.weapon.try_fire()
	_check("một phát súng săn hạ bia ở gần", target.is_down)


func _item(id: String) -> ItemData:
	return (load("res://resources/items/%s.tres" % id) as ItemData).make_instance()


func _spawn(type: String, at: Vector3) -> Zombie:
	var zombie: Zombie = load("res://scenes/zombies/%s.tscn" % type).instantiate()
	zombie.position = at
	zombie.rotation.y = PI
	_room.add_child(zombie)
	await _frames(3)
	return zombie
