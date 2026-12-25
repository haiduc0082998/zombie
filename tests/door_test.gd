extends "res://tests/test_case.gd"
## Cửa kẹt, tông cửa và thể lực. Cách chạy: xem README.md.


func _run() -> void:
	var door: Node3D = _room.get_node("Door")
	var stats := _player.stats
	door.set("is_jammed", true)
	_player.position = Vector3(0, 0.05, -1.4)
	await _look_at(door.get_node("Panel").global_position)
	_check("HUD báo cửa kẹt", _player.get_node("HUD/Prompt").text == "[E] Cửa kẹt: đạp cửa (hoặc Shift chạy húc vào)")
	await _test_kick(door)
	door.set("jam_strength", 6)
	stats.stamina = 100.0

	_player.rotation.y = 0.0
	await _hold("move_forward", 90)
	_check("đi bộ vào thì không tông", door.jam_strength == 6 and stats.stamina == 100.0)

	stats.stamina = 10.0
	_player.position = Vector3(0, 0.05, 0.5)
	await _sprint(45)
	_check("đuối sức thì tông không ăn thua", door.jam_strength == 6 and door.is_jammed)

	stats.stamina = 100.0
	stats.is_exhausted = false
	_player.position = Vector3(0, 0.05, 0.5)
	var sprinted := 0
	Input.action_press("sprint")
	Input.action_press("move_forward")
	while door.jam_strength == 6 and sprinted < 120:
		await physics_frame
		sprinted += 1
	_check("tông lần một: cửa rung, mất thể lực", door.is_jammed and stats.stamina < 75.0 and stats.stamina > 50.0)
	await _frames(4)
	_check("bị dội ngược lại", _player.velocity.z > 0.5)
	await _frames(150)
	Input.action_release("sprint")
	Input.action_release("move_forward")
	_check("giữ chạy thì tông tiếp, cửa bung", door.is_open and not door.is_jammed)
	_check("chạy lọt qua cửa", _player.position.z < -3.6)
	await _frames(60)
	_check("cửa mở hẳn, xa người tông", door.rotation.y > 1.5)
	var camera: Camera3D = _player.get_node("Camera")
	_check("đứng yên thì camera về chỗ cũ", camera.position.distance_to(Vector3(0, 1.65, 0)) < 0.01 and absf(camera.rotation.z) < 0.01)

	_player.position = Vector3(6, 0.05, 14)
	_player.rotation.y = PI
	stats.stamina = 5.0
	await _sprint(60)
	_check("hết thể lực thì chỉ còn đi bộ", stats.is_exhausted and not stats.is_sprinting)


# Đạp hai cú cửa vẫn kẹt; đặt lại độ kẹt để phần húc bên dưới dùng tiếp cánh cửa này.
func _test_kick(door: Node3D) -> void:
	var stats := _player.stats
	var leg: Node3D = _player.get_node("KickLeg")
	await _press_key(KEY_E)
	await _frames(8)
	_check("nhấn E thì co chân, chưa chạm cửa", leg.visible and door.jam_strength == 6)
	await _press_key(KEY_E)
	await _frames(8)
	_check("đạp trúng: cửa bớt kẹt, tốn thể lực", door.jam_strength == 4 and stats.stamina < 83.0)
	await _frames(40)
	_check("hạ chân xuống, bấm dồn không đạp thêm", not leg.visible and door.jam_strength == 4 and not door.is_open)

	stats.stamina = 5.0
	await _press_key(KEY_E)
	_check("đuối sức thì không đạp được", not leg.visible and door.jam_strength == 4)
	stats.stamina = 100.0
	door.set("jam_strength", 2)
	await _press_interact()
	await _frames(20)
	_check("đạp đủ thì cửa bung", door.is_open and door.rotation.y > 1.4)
	# Đóng lại rồi làm kẹt lần nữa.
	door.get_node("Interactable").interact(_player)
	await _frames(40)
	door.set("is_jammed", true)


func _sprint(count: int) -> void:
	Input.action_press("sprint")
	await _hold("move_forward", count)
	Input.action_release("sprint")
