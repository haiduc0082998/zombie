extends "res://tests/test_case.gd"
## Đêm trăng máu: lịch, đợt tấn công, tan biến lúc trời sáng, zombie đột biến sau đó, lưu và tải. Cách chạy: xem README.md.

var _clock: WorldClock
var _moon: BloodMoon
var _spawner: ZombieSpawner
var _news: Array[String] = []


func _scene_path() -> String:
	return "res://scenes/city/city.tscn"


func _run() -> void:
	_clock = _room.get_node("WorldClock")
	_moon = _room.get_node("BloodMoon")
	_spawner = _room.get_node("ZombieSpawner")
	_player.stats.set_physics_process(false)
	(_room.get_node("WorldEvents") as WorldEvents).announced.connect(func(text: String) -> void: _news.append(text))
	_test_schedule()
	await _test_night()
	await _test_dawn()


func _set_time(day: int, hour: float) -> void:
	_clock.day = day
	_clock.hour = hour
	_clock.settle()


func _test_schedule() -> void:
	var nights: Array[int] = []
	for day in range(1, 10):
		_set_time(day, 22.0)
		if _clock.is_blood_moon():
			nights.append(day)
	_check("trăng máu vào đêm 3, 6, 9: %s" % [nights], nights == [3, 6, 9])
	_set_time(4, 3.0)
	_check("rạng sáng hôm sau vẫn là trăng máu", _clock.is_blood_moon() and _clock.redness() > 0.99)
	_check("chưa qua đêm thì chưa đột biến", BloodMoon.stage_at(4, 3.0) == 0)
	_check("6 giờ sáng là qua giai đoạn mới", BloodMoon.stage_at(4, 6.0) == 1 and BloodMoon.stage_at(7, 6.0) == 2)
	_set_time(3, 12.0)
	_check("ban ngày thì chưa đỏ", not _clock.is_blood_moon() and _clock.redness() < 0.01)
	_check("đếm ngược đúng", BloodMoon.nights_left(1, 8.0) == 2 and BloodMoon.nights_left(3, 8.0) == 0 and BloodMoon.nights_left(4, 8.0) == 2)
	_set_time(1, 8.0)
	_moon.refresh()
	_check("ngày đầu ít zombie hơn (%d con)" % _spawner.crowd_limit(), _spawner.crowd_limit() < 30)


func _test_night() -> void:
	_spawner.set_physics_process(true)
	_player.global_position = Vector3(17, 0.1, 17)
	var types: Dictionary[String, bool] = {}
	for i in 60:
		var sample := _spawner.create_zombie(true)
		types[sample.scene_file_path.get_file()] = true
		sample.free()
	_check("đợt đầu tiên chưa có con đột biến", not types.has("bomber.tscn") and not types.has("toxic.tscn"))
	_set_time(3, 18.1)
	await _frames(40)
	_check("18 giờ: báo trăng máu", _moon.is_active and _news.any(func(text: String) -> bool: return text.contains("TRĂNG MÁU")))
	_check("chưa tới 19 giờ thì chưa thả", _moon.alive_count() == 0)
	await _frames(20)
	_check("màn hình báo trăng máu", _player.get_node("HUD/WorldStatus/Time").text.contains("TRĂNG MÁU"))
	_set_time(3, 21.0)
	_clock.hour_passed.emit(3, WorldEvents.HORDE_HOUR)
	_check("đêm này không có thêm bầy thường", not _news.has("Bầy zombie đang kéo tới!"))
	# Đường đi nối ô theo giờ thật nên chờ bằng điều kiện.
	var limit := BloodMoon.alive_limit(0)
	var gate := Time.get_ticks_msec() + 40000
	while _moon.alive_count() < limit and Time.get_ticks_msec() < gate:
		_player.stats.health = 100.0
		await physics_frame
	var hunting := 0
	var is_bloody := true
	for zombie: Zombie in _moon.get_children():
		is_bloody = is_bloody and zombie.is_blood
		hunting += 1 if zombie.state in [Zombie.State.SEARCH, Zombie.State.CHASE, Zombie.State.DEAD] else 0
	_check("bầy hung hãn kéo tới (%d con, %d đang săn)" % [_moon.alive_count(), hunting],
			_moon.alive_count() == limit and is_bloody and hunting == _moon.get_child_count())
	_check("tổng số zombie vẫn trong giới hạn", _spawner.crowd_limit() + _moon.alive_count() <= _spawner.max_alive)

	var left := _moon.remaining()
	var victim: Zombie = _moon.get_child(0)
	Damageable.find_on(victim).apply_damage(9999.0, _player)
	_check("hạ một con thì bớt một con", _moon.pack()["left"] <= left - 1)
	var packed := _moon.pack()
	var other := BloodMoon.new()
	other.setup(_clock, _spawner, _room.get_node("WorldEvents"))
	other.unpack(packed)
	_check("tải game giữa đêm thì đợt tấn công còn đúng số con", other.is_active and other.remaining() == packed["left"])
	other.free()
	other = BloodMoon.new()
	other.setup(_clock, _spawner, _room.get_node("WorldEvents"))
	other.unpack({})
	_check("bản lưu cũ không có mục trăng máu vẫn tải được", not other.is_active)
	other.free()


func _test_dawn() -> void:
	_news.clear()
	_set_time(4, 6.0)
	await _frames(40)
	var bloody := get_nodes_in_group(Zombie.GROUP).filter(func(zombie: Zombie) -> bool: return zombie.is_blood)
	_check("trời sáng thì bầy tan biến hết (còn %d)" % bloody.size(), not _moon.is_active and bloody.is_empty() and _moon.remaining() == 0)
	_check("báo có đột biến: %s" % [_news], _news.any(func(text: String) -> bool: return text.contains("con phát nổ") and text.contains("con mang độc")))
	var types: Dictionary[String, int] = {}
	for i in 300:
		var sample := _spawner.create_zombie()
		types[sample.scene_file_path.get_file()] = 1
		sample.free()
	_check("sau đó có con phát nổ và mang độc, chưa có con dùng súng",
			types.has("bomber.tscn") and types.has("toxic.tscn") and not types.has("gunner.tscn"))
	_spawner.stage = 4
	types.clear()
	for i in 1500:
		var sample := _spawner.create_zombie()
		types[sample.scene_file_path.get_file().get_basename()] = 1
		sample.free()
	_check("sau bốn đêm trăng máu có đủ mọi loại", Mutation.LIST.all(func(entry: Array) -> bool: return types.has(entry[0])))
