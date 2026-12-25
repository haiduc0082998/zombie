extends SceneTree
## Kiểm tra nhanh Giai đoạn 1 bằng input giả lập. Chạy:
##   godot --headless --path . --script res://tests/smoke_test.gd
## Thoát với mã 0 nếu tất cả đạt.

var _failures := 0
var _room: Node3D
var _player: CharacterBody3D


func _initialize() -> void:
	_run()


func _run() -> void:
	_room = load("res://scenes/world/test_room.tscn").instantiate()
	root.add_child(_room)
	_player = _room.get_node("Player")
	var label: Label = _player.get_node("HUD/Prompt")
	await _frames(30)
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

	print("KẾT QUẢ: ", "ĐẠT" if _failures == 0 else "%d LỖI" % _failures)
	quit(mini(_failures, 1))


func _check(what: String, ok: bool) -> void:
	print("  ", "OK   " if ok else "LỖI  ", what)
	if not ok:
		_failures += 1


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _hold(action: String, count: int) -> void:
	Input.action_press(action)
	await _frames(count)
	Input.action_release(action)
	await _frames(15)


func _look_at(point: Vector3) -> void:
	var camera: Camera3D = _player.get_node("Camera")
	var to := point - camera.global_position
	_player.rotation.y = atan2(-to.x, -to.z)
	camera.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	await _frames(5)


func _press_interact() -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_E
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)
	await _frames(40)
