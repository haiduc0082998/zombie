extends "res://tests/test_case.gd"
## Zombie chộp tay cắn, gạt ra, chảy máu và băng bó. Cách chạy: xem README.md.

const BANDAGE: ItemData = preload("res://resources/items/bandage.tres")


func _run() -> void:
	await _test_push_away()
	await _test_bitten()
	await _test_bandage()
	await _test_interrupted()


func _test_push_away() -> void:
	var zombie := await _grabbed()
	_check("zombie chộp tay thì chưa mất máu", _player.stats.health == 100.0 and _player.get_node("HUD/Grapple").visible)
	var start := _player.position
	await _hold("move_back", 15)
	_check("bị ghì thì không đi được", _player.position.distance_to(start) < 0.1)
	_check("thấy cánh tay đang đỡ", _player.get_node("Camera/BraceArm").visible)
	for i in Grapple.PUSHES_NEEDED + 1:
		await _press_key(KEY_F)
	_check("nhấn F đủ thì gạt được, không bị cắn", not _player.grapple.is_active() and _player.stats.health == 100.0
			and not _player.stats.is_bleeding())
	_check("gạt tốn thể lực", _player.stats.stamina < 90.0)
	await _frames(25)
	_check("zombie bị đẩy lùi", zombie.global_position.distance_to(_player.global_position) > 1.3)
	_check("chưa bị chộp lại ngay", _player.grapple.immune_left > 0.0 and not _player.grapple.try_start(zombie))
	zombie.free()


func _test_bitten() -> void:
	var zombie := await _grabbed()
	await _frames(ceili(Grapple.BITE_SECONDS * 60.0) + 5)
	zombie.free()
	var after_bite := _player.stats.health
	_check("không gạt kịp thì bị cắn", after_bite < 90.0 and not _player.grapple.is_active())
	_check("bị cắn thì chảy máu", _player.stats.is_bleeding() and _player.get_node("HUD/Bleeding").visible)
	await _frames(180)
	_check("chảy máu thì mất máu dần", _player.stats.health < after_bite - 2.5)


func _test_bandage() -> void:
	var stats := _player.stats
	stats.health = 100.0
	_check("đủ máu vẫn băng được khi đang chảy máu", stats.consume(BANDAGE) and not stats.is_bleeding())
	_check("không chảy máu, đủ máu thì không phí băng", not stats.consume(BANDAGE))
	var fresh := SurvivalStats.new()
	fresh.hunger = 40.0
	fresh.start_bleeding()
	for i in 40:
		fresh.advance(1.0)
	_check("không băng thì vết cắn tự khô, mất khoảng 30 máu", not fresh.is_bleeding() and absf(fresh.health - 70.0) < 2.0)
	fresh.free()


func _test_interrupted() -> void:
	var zombie := await _grabbed()
	zombie.get_node("Damageable").apply_damage(999.0, _player)
	await _frames(3)
	_check("zombie chết giữa chừng thì thoát", not _player.grapple.is_active() and not _player.stats.is_bleeding())
	zombie.free()
	zombie = await _grabbed()
	zombie.free()
	await _frames(3)
	_check("zombie biến mất thì thoát", not _player.grapple.is_active())

	_player.stats.stamina = 0.0
	zombie = await _grabbed()
	_player.stats.stamina = 0.0
	for i in Grapple.PUSHES_NEEDED * 2 + 2:
		await _press_key(KEY_F)
	_check("kiệt sức vẫn gạt được nhưng phải nhấn gấp đôi", not _player.grapple.is_active() and not _player.stats.is_bleeding())
	zombie.free()


# Thả một con chắc chắn cắn ngay trước mặt rồi chờ nó chộp.
func _grabbed() -> Zombie:
	_player.position = Vector3(6, 0.05, -6)
	_player.rotation.y = 0.0
	_player.stats.health = 100.0
	_player.stats.stamina = 100.0
	_player.grapple.immune_left = 0.0
	var zombie: Zombie = load("res://scenes/zombies/zombie.tscn").instantiate()
	zombie.position = Vector3(6, 0, -7.1)
	zombie.rotation.y = PI
	zombie.bite_chance = 1.0
	_room.add_child(zombie)
	var waited := 0
	while not _player.grapple.is_active() and waited < 180:
		await physics_frame
		waited += 1
	_check("bị chộp", _player.grapple.is_active())
	return zombie
