extends SceneTree
## Nền chung cho các test: dựng phòng mẫu, giả lập input, đếm lỗi.
## Lỗi script cũng tính là hỏng. Test con ghi đè `_run()`. Thoát với mã 0 nếu tất cả đạt.

var _failures := 0
var _errors := ErrorCounter.new()
var _room: Node3D
var _player: Player


func _initialize() -> void:
	_start()


func _start() -> void:
	OS.add_logger(_errors)
	# Không đụng tới bản lưu thật của người chơi.
	SaveGame.folder = "user://test_saves/%d_%d" % [OS.get_process_id(), int(Time.get_unix_time_from_system())]
	Graphics.settings_path = SaveGame.folder + "_settings.cfg"
	_room = load(_scene_path()).instantiate()
	# Tọa độ trong test là tọa độ lúc dựng; layout_test tự chọn bản đồ khác.
	if _room is City:
		(_room as City).map_seed = _map_seed()
	root.add_child(_room)
	_player = _room.get_node("Player")
	# Đứng yên ở 8 giờ sáng, trời quang; weather_test tự cho chạy lại.
	if _room.has_node("WorldClock"):
		_room.get_node("WorldClock").set_process(false)
		# Trạm buôn chỉ dựng khi mission_test gọi.
		_room.get_node("Missions").set_physics_process(false)
	# Zombie của phòng mẫu làm nhiễu các test khác; test zombie tự thả con của nó.
	if _room.has_node("Zombies"):
		_room.get_node("Zombies").free()
	# Maya bắn hộ và dựng trại sẽ làm lệch các test khác; maya_test tự gọi cô ấy.
	if _room.has_node("MayaStory") and not _wants_maya():
		_room.get_node("MayaStory").retire()
	await process_frame
	# Cắn là ngẫu nhiên nên tắt đi; grapple_test tự bật lại.
	_player.grapple.immune_left = INF
	_player.stats.illness.is_scratch_safe = true
	await _frames(30)
	await _run()
	_check("không có lỗi script", _errors.count == 0)
	print("KẾT QUẢ: ", "ĐẠT" if _failures == 0 else "%d LỖI" % _failures)
	quit(mini(_failures, 1))


func _scene_path() -> String:
	return "res://scenes/world/test_room.tscn"


func _wants_maya() -> bool:
	return false


func _map_seed() -> int:
	return 0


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


class ErrorCounter extends Logger:
	var count := 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String,
			_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_WARNING:
			count += 1
