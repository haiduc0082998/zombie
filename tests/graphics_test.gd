extends "res://tests/test_case.gd"
## Mức đồ họa: đổi tay, tự hạ khi máy đuối, nhớ lựa chọn; zombie xa và khuất tính thưa nhịp. Cách chạy: xem README.md.


func _scene_path() -> String:
	return "res://scenes/city/city.tscn"


func _run() -> void:
	var graphics: Graphics = get_first_node_in_group(Graphics.GROUP)
	var spawner: ZombieSpawner = _room.get_node("ZombieSpawner")
	spawner.set_physics_process(false)
	var sun: DirectionalLight3D = _room.get_node("Sun")
	var crowd := spawner.max_alive
	_check("máy mới: tự động", graphics.choice == Graphics.AUTO and graphics.level == Graphics.Level.HIGH)
	_check("khung 3D nhỏ lại theo số hàng", is_equal_approx(Graphics.scale_for(1504, 720), 720.0 / 1504.0)
			and Graphics.scale_for(600, 720) == 1.0 and Graphics.scale_for(1504, 0) == 1.0)

	for i in 5:
		graphics.judge(60.0)
	_check("máy đuối thì hạ tới mức thấp nhất", graphics.level == Graphics.Level.LOWEST)
	_check("thấp nhất: không bóng, ít zombie hơn", not sun.shadow_enabled and spawner.max_alive < crowd)
	for i in Graphics.FAST_SAMPLES * 5:
		graphics.judge(10.0)
	_check("mức đã làm đuối thì không tự nâng lại", graphics.level == Graphics.Level.LOWEST)
	graphics.choose(Graphics.AUTO)
	for i in Graphics.FAST_SAMPLES * 5:
		graphics.judge(10.0)
	_check("chọn lại tự động, dư sức lâu thì nâng dần", graphics.level == Graphics.Level.HIGH)
	_check("mức cao như cũ", sun.shadow_enabled and spawner.max_alive == crowd)

	var menu: GameMenu = _player.get_node("HUD").game_menu
	graphics.choose(Graphics.Level.HIGH)
	graphics.cycle()
	graphics.cycle()
	menu._refresh_graphics()
	_check("bảng tạm dừng ghi mức đang dùng", "Rất thấp" in menu._quality.text)
	graphics.show_fps(true)
	var other := Graphics.new()
	other._load_settings()
	_check("lần sau vào game vẫn nhớ", other.choice == Graphics.Level.LOWEST and other.is_fps_shown)
	other.free()

	var zombie: Zombie = load("res://scenes/zombies/zombie.tscn").instantiate()
	_room.add_child(zombie)
	_player.global_position = Vector3(17, 0.1, 17)
	await _frames(5)
	var ahead := -_player.global_basis.z
	for row: Array in [[ahead * 2.0, 1, 1], [ahead * 20.0, 2, 1], [ahead * 40.0, 3, 1], [ahead * -40.0, 3, 6]]:
		zombie.global_position = _player.global_position + row[0]
		zombie.state = Zombie.State.WANDER
		zombie._choose_stride()
		_check("cách %d m: tính 1/%d bước" % [(row[0] as Vector3).length(), row[1]],
				zombie._step_stride == row[1] and zombie._animation_stride == row[2])
	DirAccess.remove_absolute(Graphics.settings_path)
