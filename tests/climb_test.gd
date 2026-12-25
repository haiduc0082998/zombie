extends "res://tests/test_case.gd"
## Leo tường, chui cửa sổ, ngã đau. Cách chạy: xem README.md.

## Chỗ trống ngoài nhà của phòng mẫu.
const SPOT := Vector3(12, 0, 14)


func _run() -> void:
	await _test_box()
	await _test_thin_wall()
	await _test_window()
	await _test_refusals()
	await _test_fall()


func _test_box() -> void:
	var box := _box(Vector3(3, 2.0, 3), SPOT + Vector3(0, 1.0, -2.3))
	await _stand(SPOT)
	_check("HUD nhắc leo", _player.get_node("HUD/Prompt").text == "[Space] Leo")
	await _jump(90)
	_check("leo lên khối cao 2 m", absf(_player.position.y - 2.0) < 0.1 and _player.is_on_floor())
	_check("leo cao tốn thể lực", _player.stats.stamina < 100.0)
	box.free()


func _test_thin_wall() -> void:
	var wall := _box(Vector3(4, 1.6, 0.2), SPOT + Vector3(0, 0.8, -0.9))
	await _stand(SPOT)
	await _jump(90)
	_check("trèo qua tường mỏng", _player.position.z < SPOT.z - 1.3 and _player.position.y < 0.1)
	wall.free()


func _test_window() -> void:
	# Tường có lỗ cửa sổ cao 1,0 tới 2,1 m như trong thành phố; bên ngoài là khoảng không cao 3 m.
	var up := Vector3(0, 3, 0)
	var parts := [
		_box(Vector3(3, 0.2, 3), SPOT + up + Vector3(0, -0.1, 0.7)),
		_box(Vector3(3, 1.0, 0.2), SPOT + up + Vector3(0, 0.5, -0.9)),
		_box(Vector3(3, 0.9, 0.2), SPOT + up + Vector3(0, 2.55, -0.9)),
		_box(Vector3(0.8, 3, 0.2), SPOT + up + Vector3(-1.1, 1.5, -0.9)),
		_box(Vector3(0.8, 3, 0.2), SPOT + up + Vector3(1.1, 1.5, -0.9)),
	]
	await _stand(SPOT + up)
	var lowest_eye := INF
	Input.action_press("jump")
	for i in 60:
		await physics_frame
		if absf(_player.position.z - (SPOT.z - 0.9)) < 0.2:
			lowest_eye = minf(lowest_eye, _player.get_node("Camera").global_position.y - up.y)
	Input.action_release("jump")
	await _frames(60)
	_check("chui qua cửa sổ, đầu không đụng khung (%.2f)" % lowest_eye, lowest_eye > 1.0 and lowest_eye < 2.05)
	_check("ra ngoài rồi rơi xuống đất", _player.position.z < SPOT.z - 1.2 and _player.position.y < 0.1)
	_check("rơi một tầng thì không sao", _player.stats.health == 100.0)
	for part: Node in parts:
		part.free()


func _test_refusals() -> void:
	var wall := _box(Vector3(4, 5, 0.4), SPOT + Vector3(0, 2.5, -1.0))
	await _stand(SPOT)
	await _jump(60)
	_check("tường quá cao thì chỉ nhảy tại chỗ", _player.position.y < 0.1 and _player.position.z > SPOT.z - 0.7)
	wall.free()
	wall = _box(Vector3(4, 1.6, 0.2), SPOT + Vector3(0, 0.8, -0.9))
	await _stand(SPOT)
	_player.stats.stamina = 2.0
	await _jump(10)
	_check("đuối sức thì không leo", not _player.climber.is_active())
	wall.free()


func _test_fall() -> void:
	_player.stats.health = 100.0
	_player.stats.protection = 0.5
	_player.position = SPOT + Vector3(0, 10, 0)
	await _frames(120)
	_check("rơi 10 m thì đau, giáp không đỡ (%.0f)" % _player.stats.health,
			_player.stats.health < 80.0 and _player.stats.health > 50.0)


func _stand(at: Vector3) -> void:
	_player.position = at + Vector3.UP * 0.03
	_player.velocity = Vector3.ZERO
	_player.rotation.y = 0.0
	_player.stats.stamina = 100.0
	_player.stats.health = 100.0
	await _frames(15)


func _jump(count: int) -> void:
	Input.action_press("jump")
	await _frames(3)
	Input.action_release("jump")
	await _frames(count)


func _box(size: Vector3, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	body.position = at
	_room.add_child(body)
	return body
