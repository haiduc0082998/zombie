extends "res://tests/test_case.gd"
## Đánh cận chiến: nhịp vung, lúc trúng, và động tác của zombie. Cách chạy: xem README.md.


func _run() -> void:
	await _test_weapon("knife", 60.0)
	await _test_weapon("axe", 25.0)
	await _test_zombie_swing()


func _test_weapon(id: String, health_left: float) -> void:
	var weapon := _player.weapon
	weapon.holster()
	_player.equipment.put(Equipment.Slot.MELEE, null)
	_player.pick_up(load("res://resources/items/%s.tres" % id).make_instance(), 1)
	_player.position = Vector3(6, 0.05, -6)
	var zombie := await _spawn_zombie(Vector3(6, 0, -7.4))
	zombie.set_physics_process(false)
	await _look_at(zombie.global_position + Vector3.UP * 1.1)
	_check(id + ": đang cầm", weapon.equipped != null and weapon.equipped.id == StringName(id))
	_check(id + ": vung được", weapon.try_fire())
	_check(id + ": chưa trúng ngay lúc bấm", zombie._health == 100.0 and not weapon.try_fire())
	await _frames(ceili(weapon.equipped.strike_delay * 60.0) + 3)
	_check(id + ": trúng khi lưỡi tới nơi, một lần", is_equal_approx(zombie._health, health_left))
	await _frames(70)
	var hold: Node3D = weapon.get_node("Hold")
	_check(id + ": đánh xong tay về chỗ cũ", hold.rotation.length() < 0.02 and is_equal_approx(zombie._health, health_left))

	weapon.try_fire()
	weapon.holster()
	await _frames(40)
	_check(id + ": cất đi giữa chừng thì không trúng", is_equal_approx(zombie._health, health_left))
	zombie.free()


func _test_zombie_swing() -> void:
	_player.stats.health = 100.0
	var zombie := await _spawn_zombie(Vector3(6, 0, -7.0))
	var is_swinging := false
	var drawn_back := INF
	while _player.stats.health >= 100.0 and _errors.count == 0:
		await physics_frame
		if zombie._body.is_playing("Attack"):
			is_swinging = true
			drawn_back = minf(drawn_back, _reach(zombie))
	_check("zombie lấy đà trước khi đánh", is_swinging)
	_check("tay zombie vươn tới lúc trúng (%.2f -> %.2f m)" % [drawn_back, _reach(zombie)], _reach(zombie) > drawn_back + 0.15)
	zombie.free()


# Tay đang đánh vươn ra trước ngực bao xa.
func _reach(zombie: Zombie) -> float:
	var skeleton := zombie._body.skeleton
	var hand := skeleton.get_bone_global_pose(skeleton.find_bone("hand.L" if zombie._body.is_playing("Attack_Left") else "hand.R")).origin
	return -(zombie.global_transform.affine_inverse() * (skeleton.global_transform * hand)).z


func _spawn_zombie(at: Vector3) -> Zombie:
	var zombie: Zombie = load("res://scenes/zombies/zombie.tscn").instantiate()
	zombie.position = at
	zombie.rotation.y = PI
	_room.add_child(zombie)
	await _frames(3)
	return zombie
