extends "res://tests/test_case.gd"
## Bản đồ lớn: mở, đặt, đổi, xóa dấu, phóng to, lưu. Cách chạy: xem README.md.

var _map: MapPanel


func _scene_path() -> String:
	return "res://scenes/city/city.tscn"


func _map_seed() -> int:
	return 777


func _run() -> void:
	_room.get_node("ZombieSpawner").set_physics_process(false)
	_player.stats.set_physics_process(false)
	_map = _player.get_node("HUD/MapPanel")
	await _press_key(KEY_M)
	await _frames(5)
	_check("M mở bản đồ, hiện con trỏ chuột", _map.visible)
	var here := Vector2(_player.global_position.x, _player.global_position.z)
	_check("cả thế giới nằm gọn trong khung", [Vector2(-254, -254), Vector2(254, 254), here].all(
			func(point: Vector2) -> bool: return Rect2(Vector2.ZERO, _map._view.size).has_point(_map.to_view(point))))
	await _mouse(here, MOUSE_BUTTON_LEFT)
	_check("nhấn chuột đặt dấu căn cứ đúng chỗ", _player.marks.size() == 1 and _player.marks[0]["kind"] == MapMarks.Kind.BASE
			and _player.marks[0]["at"].distance_to(here) < 3.0)
	await _click(_map.button_for(MapMarks.Kind.DANGER), MOUSE_BUTTON_LEFT)
	await _mouse(Vector2(180, -120), MOUSE_BUTTON_LEFT)
	_check("chọn loại khác rồi đặt", _player.marks.size() == 2 and _player.marks[1]["kind"] == MapMarks.Kind.DANGER)
	await _click(_map.button_for(MapMarks.Kind.GOAL), MOUSE_BUTTON_LEFT)
	await _mouse(Vector2(180, -120), MOUSE_BUTTON_LEFT)
	_check("nhấn lên dấu cũ thì đổi loại", _player.marks.size() == 2 and _player.marks[1]["kind"] == MapMarks.Kind.GOAL)

	var target := Vector2(100, 60)
	var before := _map.screen_point(target)
	for i in 4:
		await _mouse(target, MOUSE_BUTTON_WHEEL_UP)
	_check("lăn chuột phóng to quanh con trỏ", _map._zoom > 2.0 and _map.screen_point(target).distance_to(before) < 3.0)
	await _drag(_map.screen_point(target), Vector2(-80, 40))
	_check("kéo thì bản đồ trượt theo, không đặt dấu", _map.screen_point(target).distance_to(before + Vector2(-80, 40)) < 4.0 and _player.marks.size() == 2)
	await _mouse(target, MOUSE_BUTTON_LEFT)
	_check("đặt dấu đúng chỗ khi đang phóng to", _player.marks.size() == 3 and _player.marks[2]["at"].distance_to(target) < 1.5)
	await _mouse(target, MOUSE_BUTTON_RIGHT)
	_check("chuột phải xóa dấu", _player.marks.size() == 2)
	await _press_key(KEY_M)
	_check("M đóng bản đồ", not _map.visible)
	await _press_key(KEY_M)
	await _press_key(KEY_ESCAPE)
	_check("Esc cũng đóng, không mở bảng tạm dừng", not _map.visible and not paused)
	await _press_key(KEY_K)
	_check("K tắt tiếng", AudioServer.is_bus_mute(0))
	await _press_key(KEY_K)

	var save: SaveGame = get_first_node_in_group(SaveGame.GROUP)
	save.write(SaveGame.MANUAL)
	var state: Dictionary = SaveGame.read_latest()["player"]
	_player.marks.clear()
	_player.unpack(state)
	_check("dấu được lưu và tải lại", _player.marks.size() == 2 and _player.marks[0]["at"].distance_to(here) < 3.0)
	state.erase("marks")
	_player.unpack(state)
	_check("bản lưu cũ chưa có dấu vẫn tải được", _player.marks.is_empty())


func _send(event: InputEventMouse, point: Vector2) -> void:
	event.position = root.get_final_transform() * point
	event.global_position = event.position
	Input.parse_input_event(event)
	await _frames(2)


func _mouse(at: Vector2, button: MouseButton) -> void:
	var point := _map.screen_point(at)
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = pressed
		await _send(event, point)


func _drag(from: Vector2, by: Vector2) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	await _send(press, from)
	for i in 4:
		var move := InputEventMouseMotion.new()
		move.relative = root.get_final_transform().basis_xform(by / 4.0)
		move.button_mask = MOUSE_BUTTON_MASK_LEFT
		await _send(move, from + by * (i + 1) / 4.0)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	await _send(release, from + by)
