extends SceneTree
## Nền chung cho các test: dựng phòng mẫu, giả lập input, đếm lỗi.
## Test con ghi đè `_run()`. Thoát với mã 0 nếu tất cả đạt.

var _failures := 0
var _room: Node3D
var _player: Player


func _initialize() -> void:
	_start()


func _start() -> void:
	_room = load("res://scenes/world/test_room.tscn").instantiate()
	root.add_child(_room)
	_player = _room.get_node("Player")
	await _frames(30)
	await _run()
	print("KẾT QUẢ: ", "ĐẠT" if _failures == 0 else "%d LỖI" % _failures)
	quit(mini(_failures, 1))


func _run() -> void:
	pass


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


func _press_key(keycode: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = keycode
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _press_interact() -> void:
	await _press_key(KEY_E)
	await _frames(40)


func _click(control: Control, button: MouseButton) -> void:
	var point := root.get_final_transform() * control.get_global_rect().get_center()
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.position = point
		event.global_position = point
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)
