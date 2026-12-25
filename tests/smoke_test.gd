extends "res://tests/test_case.gd"
## Giai đoạn 1: di chuyển và tương tác. Cách chạy: xem README.md.


func _run() -> void:
	var label: Label = _player.get_node("HUD/Prompt")
	_check("đứng trên sàn", _player.is_on_floor() and absf(_player.position.y) < 0.05)

	Input.action_press("jump")
	await _frames(10)
	Input.action_release("jump")
	_check("nhảy", _player.position.y > 0.3)
	await _frames(60)

	await _hold("move_forward", 180)
	_check("cửa đóng chặn đường", _player.position.z > -3.0 and _player.position.z < -2.0)

	await _look_at(_room.get_node("Door/Panel").global_position)
	_check("HUD nhắc mở cửa", label.text == "[E] Mở cửa")
	await _press_interact()
	_check("cửa mở", _room.get_node("Door").is_open)
	_check("cửa mở ra xa người chơi", _room.get_node("Door").rotation.y > 1.5)
	_player.rotation.y = 0.0
	await _hold("move_forward", 90)
	_check("đi qua cửa", _player.position.z < -3.6)

	var lamp: Light3D = _room.get_node("Lamp")
	_player.position = Vector3(0.85, 0.05, -1.8)
	await _look_at(_room.get_node("LightSwitch").global_position)
	await _press_interact()
	_check("tắt đèn", not lamp.visible)
	await _press_interact()
	_check("bật đèn", lamp.visible)

	var drawer: Node3D = _room.get_node("Cabinet/DrawerTop")
	var closed_x := drawer.global_position.x
	_player.position = Vector3(2.3, 0.05, -0.5)
	await _look_at(drawer.global_position)
	await _press_interact()
	_check("ngăn kéo trượt vào trong phòng", drawer.global_position.x < closed_x - 0.3)
	_check("ngăn kéo dưới vẫn đóng", not _room.get_node("Cabinet/DrawerBottom").is_open)

	# Headless không khóa được chuột nên chỉ kiểm tra là không phát sinh lỗi script.
	var motion := InputEventMouseMotion.new()
	motion.screen_relative = Vector2(50, 0)
	Input.parse_input_event(motion)
	await _frames(3)
	_check("di chuột không gây lỗi", _errors.count == 0)
