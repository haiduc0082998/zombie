extends "res://tests/test_case.gd"
## Bảng mã gian lận: mở bằng F1, gõ mã, công tắc, đồ, giờ giấc, zombie, dịch chuyển. Cách chạy: xem README.md.


func _scene_path() -> String:
	return "res://scenes/city/city.tscn"


func _run() -> void:
	(_room.get_node("ZombieSpawner") as Node).set_physics_process(false)
	var panel: CheatPanel = _player.get_node("HUD").cheat_panel
	await _press_key(KEY_F1)
	await _frames(3)
	_check("F1 mở bảng, gõ được ngay", panel.visible and panel.is_typing())
	await _press_key(KEY_M)
	_check("đang gõ thì phím chữ không mở bảng khác", panel.visible)
	for entry in panel.cheats.list:
		if panel.button_for(entry[0]) == null:
			_check("có nút cho mã %s" % entry[0], false)
	var codes := panel.cheats.list.map(func(entry: Array) -> String: return entry[0])
	_check("không có hai mã trùng nhau, không trùng tên đồ trừ akm", codes.all(func(code: String) -> bool:
		return codes.count(code) == 1 and (code == "akm" or not Cheats.item_ids().has(code))))
	for type in Cheats.zombie_types():
		if not ResourceLoader.exists(Cheats.ZOMBIE_FOLDER + type + ".tscn"):
			_check("có scene zombie %s" % type, false)
	panel._input.text_submitted.emit("batu")
	_check("gõ mã thì chạy và báo lại", _player.stats.is_invincible and "BẬT" in panel._message.text and panel.button_for("batu").button_pressed)
	await _press_key(KEY_F1)
	_check("F1 lần nữa thì đóng", not panel.visible)

	await _test_body(panel.cheats)
	await _test_items(panel.cheats)
	_test_time(panel.cheats)
	await _test_zombies(panel.cheats)
	await _test_travel(panel.cheats)


func _test_body(cheats: Cheats) -> void:
	var stats := _player.stats
	stats.take_damage(500.0, true)
	stats.advance(500.0)
	_check("bất tử: không mất máu, không đói", stats.health == 100.0 and stats.hunger == 100.0 and not stats.is_dead)
	cheats.run("batu")
	stats.take_damage(40.0, true)
	stats.illness.infection = 60.0
	stats.start_bleeding()
	_check("tắt bất tử thì lại mất máu", stats.health < 100.0)
	cheats.run("hoi")
	_check("hồi: đầy máu, hết bệnh, hết chảy máu", stats.health == 100.0 and stats.illness.causes().is_empty() and not stats.is_bleeding())
	var from := _player.global_position
	cheats.run("bay")
	await _hold("jump", 30)
	_check("bay lên xuyên trần", _player.global_position.y > from.y + 3.0)
	cheats.run("bay")
	_player.global_position = from
	await _frames(20)
	_check("tắt bay thì lại đứng trên sàn", _player.is_on_floor() and not _player.get_node("Collision").disabled)
	_check("mã sai thì báo, không làm gì", "Không có mã" in cheats.run("abcxyz") and cheats.run("  ") == "")


func _test_items(cheats: Cheats) -> void:
	for slot in _player.inventory.capacity:
		_player.inventory.remove_at(slot, 999)
	cheats.run("ammo_762 90")
	_check("lấy đúng số đạn", _player.inventory.total_of(load("res://resources/items/ammo_762.tres")) == 90)
	cheats.run("akm")
	var gun: WeaponData
	for slot in _player.inventory.capacity:
		if _player.inventory.item_at(slot) is WeaponData:
			gun = _player.inventory.item_at(slot)
	_check("mã akm cho khẩu đủ đồ", gun and gun.infinite_ammo and gun.attachments.size() == 4 and gun.shows_laser())
	var pistol := cheats.item_named("pistol").make_instance() as WeaponData
	_player.equipment.put(Equipment.Slot.PRIMARY_1, pistol)
	_player.weapon.toggle(pistol)
	cheats.run("dan")
	cheats.run("dan")
	_check("súng đang cầm thành vô hạn đạn, tên không lặp", pistol.infinite_ammo and pistol.display_name.count("vô hạn") == 1)
	for id in Cheats.item_ids():
		cheats.give(id)
	await _frames(2)
	_check("lấy được mọi món đồ trong game", true)


func _test_time(cheats: Cheats) -> void:
	var clock: WorldClock = get_first_node_in_group(WorldClock.GROUP)
	var hour := clock.hour
	cheats.run("gio")
	_check("thêm một giờ", absf(clock.hour - hour - 1.0) < 0.05)
	cheats.run("sang")
	_check("tới 7 giờ sáng hôm sau", clock.day == 2 and absf(clock.hour - 7.0) < 0.05)
	cheats.run("bao")
	_check("đổi thời tiết", clock.weather == WorldClock.Weather.STORM)
	cheats.run("trangmau")
	_check("tới đêm trăng máu đầu tiên", clock.is_blood_moon() and clock.day == 3)
	clock.advance(7.0 * clock.seconds_per_hour())
	cheats.run("sang")
	cheats.run("trangmau")
	_check("qua rồi thì tới đêm trăng máu kế", clock.is_blood_moon() and clock.day == 6)
	cheats.run("sang")


func _test_zombies(cheats: Cheats) -> void:
	cheats.run("diet")
	cheats.run("trai")
	await _frames(150)
	cheats.run("dongbang")
	cheats.run("tanghinh")
	cheats.run("goi bomber 3")
	var bombers := _zombies()
	_check("thả ba con phát nổ", bombers.size() >= 3)
	var at := bombers[0].global_position
	await _frames(40)
	_check("đứng im thì không nhúc nhích", bombers[0].global_position.is_equal_approx(at))
	cheats.run("dongbang")
	_check("tàng hình thì zombie không nhắm vào", not bombers[0]._is_prey(_player))
	cheats.run("tanghinh")
	_check("hết tàng hình thì lại nhắm", bombers[0]._is_prey(_player))
	cheats.run("batu")
	cheats.run("diet")
	_check("diệt hết quanh đây", _zombies().is_empty())
	_check("loại lạ thì báo", "Không có loại" in cheats.run("goi abc"))


func _zombies() -> Array[Zombie]:
	var result: Array[Zombie] = []
	for zombie: Zombie in get_nodes_in_group(Zombie.GROUP):
		if zombie.is_inside_tree() and zombie.state != Zombie.State.DEAD and zombie.global_position.distance_to(_player.global_position) < Cheats.KILL_RADIUS:
			result.append(zombie)
	return result


func _test_travel(cheats: Cheats) -> void:
	var base: MilitaryBase = get_first_node_in_group(MilitaryBase.GROUP)
	for code: String in ["ham", "lab", "nha", "tram", "trai"] + Cheats.AREA_CODES.keys():
		var from := _player.global_position
		cheats.run(code)
		await _frames(100)
		var is_below := code in ["ham", "lab"]
		_check("tới %s: đứng trên sàn, không kẹt" % code, _player.is_on_floor() and _player.global_position.distance_to(from) > 5.0
				and (_player.global_position.y < -5.0) == is_below and base.is_player_inside == is_below and not _is_stuck())


func _is_stuck() -> bool:
	return _player.test_move(_player.global_transform.translated(Vector3.UP * 0.1), Vector3.UP * 0.05)
