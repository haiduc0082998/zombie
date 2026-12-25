extends "res://tests/test_case.gd"
## Ngày đêm, thời tiết, đèn pin, bầy zombie và thùng tiếp tế. Cách chạy: xem README.md.

var _clock: WorldClock
var _events: WorldEvents


func _scene_path() -> String:
	return "res://scenes/city/city.tscn"


func _run() -> void:
	_clock = _room.get_node("WorldClock")
	_events = _room.get_node("WorldEvents")
	_player.stats.set_physics_process(false)
	_test_clock()
	_test_weather()
	await _test_status()
	await _test_senses()
	await _test_horde()
	await _test_supplies()


func _set_hour(hour: float) -> void:
	_clock.hour = hour
	_clock.settle()


func _test_clock() -> void:
	var hours: PackedInt32Array = []
	var listen := func(_day: int, hour: int) -> void: hours.append(hour)
	_clock.hour_passed.connect(listen)
	_clock.hour = 6.0
	_clock.advance(_clock.day_seconds)
	_check("hết phần ngày thì tới 18 giờ", is_equal_approx(_clock.hour, 18.0) and _clock.is_night())
	_clock.advance(_clock.night_seconds)
	_check("hết phần đêm thì sang 6 giờ sáng ngày 2", is_equal_approx(_clock.hour, 6.0) and _clock.day == 2)
	_check("không sót giờ nào", hours.size() == 24 and hours[0] == 7 and hours[23] == 6 and hours.has(0))
	_clock.hour_passed.disconnect(listen)
	var sun: DirectionalLight3D = _room.get_node("Sun")
	var world: WorldEnvironment = _room.get_node("Environment")
	_clock.set_weather(WorldClock.Weather.CLEAR)
	_set_hour(12.0)
	var noon := [sun.light_energy, world.environment.ambient_light_energy]
	_set_hour(0.0)
	_check("nửa đêm tối hơn giữa trưa nhưng vẫn còn ánh trăng", sun.light_energy < noon[0] * 0.5 and sun.light_energy > 0.1
			and world.environment.ambient_light_energy < noon[1])


func _test_weather() -> void:
	_set_hour(12.0)
	_check("trời quang ban ngày: zombie bình thường", is_equal_approx(Zombie.sight_scale, 1.0)
			and is_equal_approx(Zombie.hearing_scale, 1.0) and is_equal_approx(Zombie.speed_scale, 1.0))
	_clock.set_weather(WorldClock.Weather.FOG)
	_clock.settle()
	_check("sương mù che mắt zombie", Zombie.sight_scale < 0.6)
	_clock.set_weather(WorldClock.Weather.STORM)
	_clock.settle()
	_check("bão át tiếng động", Zombie.hearing_scale < 0.5)
	_clock.set_weather(WorldClock.Weather.CLEAR)
	_set_hour(0.0)
	_check("ban đêm zombie nhìn kém, chạy nhanh", Zombie.sight_scale < 0.7 and Zombie.speed_scale > 1.1)


func _test_status() -> void:
	await _frames(30)
	var text: String = _player.get_node("HUD/WorldStatus/Time").text
	_check("màn hình hiện ngày giờ và thời tiết", text.contains("Ngày 2") and text.contains("00:00") and text.contains("Quang đãng"))
	_events.announced.emit("Thử radio")
	_check("bản tin radio hiện lên", _player.get_node("HUD/WorldStatus/Radio").text == "Thử radio")


func _test_senses() -> void:
	(_room.get_node("ZombieSpawner") as ZombieSpawner).set_physics_process(false)
	# Con đứng yên, quay mặt về phía người chơi, xa hơn tầm nhìn ban đêm và gần hơn tầm nhìn ban ngày.
	var zombie: Zombie = load("res://scenes/zombies/zombie.tscn").instantiate()
	_room.add_child(zombie)
	zombie.set_physics_process(false)
	_player.set_physics_process(false)
	_player.global_position = Vector3(17, 40, 17)
	zombie.global_position = _player.global_position + Vector3(0, 0, zombie.sight_range * 0.85)
	await _frames(3)
	_check("đêm tối, đèn tắt: không bị thấy", not zombie._sees(_player))
	await _press_key(KEY_T)
	_check("T bật đèn pin", _player.flashlight.visible)
	_check("bật đèn pin thì bị thấy", zombie._sees(_player))
	await _press_key(KEY_T)
	_check("T lần nữa thì tắt", not _player.flashlight.visible)

	Zombie.hearing_scale = 0.4
	zombie.hear_noise(zombie.global_position + Vector3(10, 0, 0), 20.0)
	_check("tiếng động cách 10 m bị bão át", zombie.state == Zombie.State.WANDER)
	Zombie.hearing_scale = 1.0
	zombie.hear_noise(zombie.global_position + Vector3(10, 0, 0), 20.0)
	_check("trời lặng thì nghe thấy", zombie.state == Zombie.State.SEARCH)
	zombie.free()


func _test_horde() -> void:
	var spawner: ZombieSpawner = _room.get_node("ZombieSpawner")
	_player.global_position = Vector3(17, 0.1, 17)
	_player.set_physics_process(true)
	spawner.set_physics_process(true)
	for i in 1200:
		await physics_frame
		if spawner.alive_count() >= 8:
			break
	var before := spawner.alive_count()
	var is_warned := [false]
	_events.announced.connect(func(_text: String) -> void: is_warned[0] = true, CONNECT_ONE_SHOT)
	_clock.hour_passed.emit(1, WorldEvents.HORDE_HOUR)
	var hunting := 0
	for zombie: Zombie in get_nodes_in_group(Zombie.GROUP):
		hunting += 1 if zombie.state in [Zombie.State.SEARCH, Zombie.State.CHASE] else 0
	_check("22 giờ: bầy kéo tới (%d trên %d con)" % [hunting, before], before >= 8 and hunting >= mini(before, WorldEvents.horde_size(1)) and is_warned[0])
	_check("bầy đông dần nhưng có giới hạn", WorldEvents.horde_size(1) < WorldEvents.horde_size(5)
			and WorldEvents.horde_size(100) == WorldEvents.HORDE_MAX)
	spawner.set_physics_process(false)
	for zombie in get_nodes_in_group(Zombie.GROUP):
		zombie.queue_free()
	await _frames(2)


func _test_supplies() -> void:
	_check("ngày lẻ không có hàng, ngày chẵn có", not WorldEvents.is_drop_day(1) and WorldEvents.is_drop_day(2))
	# Máy chủ đường đi nối ô theo giờ thật nên phải chờ tới khi có chỗ thả.
	var gate := Time.get_ticks_msec() + 20000
	var probe := Vector3.INF
	while not probe.is_finite() and Time.get_ticks_msec() < gate:
		await physics_frame
		OS.delay_msec(5)
		var offset := Vector2.from_angle(randf() * TAU) * 40.0
		probe = WorldEvents.open_ground(_player.get_world_3d(), _player.global_position + Vector3(offset.x, 0.0, offset.y))
	_clock.hour = 10.0
	_clock.hour_passed.emit(2, WorldEvents.DROP_HOUR)
	var drops := get_nodes_in_group(SupplyDrop.GROUP)
	_check("10 giờ ngày 2 có thùng tiếp tế rơi", drops.size() == 1)
	if drops.is_empty():
		return
	var drop: SupplyDrop = drops[0]
	var distance := drop.global_position.distance_to(_player.global_position)
	_check("rơi cách người chơi vừa tầm (%d m)" % distance, distance > 15.0 and distance < 62.0)
	_check("đang rơi thì chưa chạm đất", not drop.has_landed and drop._crate.position.y > 20.0)
	await _frames(ceili(SupplyDrop.FALL_SECONDS * 60.0) + 10)
	_check("đã đáp xuống, có khói", drop.has_landed and absf(drop._crate.position.y) < 0.01 and drop.has_node("Smoke"))
	_player.global_position = drop.global_position + Vector3(0, 0.05, 1.4)
	drop._crate.get_node("Interactable").interact(_player)
	await _frames(40)
	_check("mở ra có đồ quân sự", _player.get_node("HUD/InventoryPanel").visible and not drop._crate.get_node("Inventory").is_empty())
	_clock.hour_passed.emit(3, WorldEvents.DROP_HOUR)
	_check("ngày sau không rơi thêm", get_nodes_in_group(SupplyDrop.GROUP).size() == 1)
