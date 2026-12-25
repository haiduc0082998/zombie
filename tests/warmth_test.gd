extends "res://tests/test_case.gd"
## Thân nhiệt, đồ giữ ấm và đống lửa. Cách chạy: xem README.md.

const WOOD: ItemData = preload("res://resources/items/wood.tres")


func _scene_path() -> String:
	return "res://scenes/city/city.tscn"


func _run() -> void:
	(_room.get_node("ZombieSpawner") as ZombieSpawner).set_physics_process(false)
	_test_stats()
	_test_night_is_survivable()
	_test_gear()
	await _test_shelter()
	await _test_campfire()


func _test_stats() -> void:
	var stats := SurvivalStats.new()
	stats.hunger = 100.0
	stats.thirst = 100.0
	stats.advance(5.0)
	_check("trời ấm thì thân nhiệt giữ nguyên", stats.warmth == 100.0)
	stats.chill = 1.0
	stats.advance(20.0)
	var bare := stats.warmth
	stats.warmth = 100.0
	stats.insulation = 0.5
	stats.advance(20.0)
	_check("đêm lạnh dần, mặc ấm thì chậm hơn", bare < 95.0 and stats.warmth > bare)
	stats.warmth = 20.0
	stats.health = 50.0
	stats.advance(1.0)
	_check("đang run thì máu không tự hồi", stats.is_shivering() and stats.health == 50.0)
	stats.warmth = 0.0
	stats.advance(1.0)
	_check("lạnh cóng thì mất máu", stats.health < 50.0)
	stats.is_near_fire = true
	stats.advance(5.0)
	_check("gần lửa thì ấm lại nhanh", stats.warmth > 30.0)
	stats.free()


func _test_night_is_survivable() -> void:
	var clock: WorldClock = _room.get_node("WorldClock")
	var stats := SurvivalStats.new()
	stats.chill = 1.0
	stats.insulation = 0.18
	stats.advance(clock.night_seconds)
	_check("áo dài tay đủ qua một đêm quang mà chưa lạnh cóng (còn %d)" % stats.warmth, stats.warmth > 20.0)
	stats.free()


func _test_gear() -> void:
	var jacket: ItemData = load("res://resources/items/leather_jacket.tres").make_instance()
	_player.pick_up(jacket, 1)
	if _player.equipment.item_in(Equipment.Slot.SHIRT) == null:
		_player.use_slot(0)
	_check("mặc áo khoác da thì cản được 30% hơi lạnh", is_equal_approx(_player.stats.insulation, 0.3))


func _test_shelter() -> void:
	var clock: WorldClock = _room.get_node("WorldClock")
	clock.hour = 0.0
	clock.set_weather(WorldClock.Weather.STORM)
	clock.settle()
	_check("trong nhà ít lạnh hơn ngoài bão", clock.chill(true) < 0.5 and clock.chill(false) > 1.5)
	_check("căn hộ khởi đầu có mái che", WorldClock.has_roof(_player))
	clock._roof_left = 0.0
	clock._follow_camera(0.1)
	_check("chỉ số của người chơi nhận độ lạnh trong nhà", is_equal_approx(_player.stats.chill, clock.chill(true)))
	await _frames(2)


func _test_campfire() -> void:
	_player.set_physics_process(false)
	_player.global_position = Vector3(17, 0.05, 17)
	var fire: Campfire = load("res://scenes/buildings/campfire.tscn").instantiate()
	_room.add_child(fire)
	fire.global_position = Vector3(17, 0.0, 15)
	await _frames(2)
	_check("đứng gần lửa thì ấm", Campfire.is_warm_at(_player))
	fire.global_position.y = 200.0
	_check("đứng xa thì không", not Campfire.is_warm_at(_player))
	fire.fuel_seconds = 100.0
	await _frames(80)
	_check("ngoài mưa lửa tàn nhanh", fire.fuel_seconds < 97.0)
	fire.fuel_seconds = 0.0
	await _frames(20)
	_check("hết gỗ thì tắt", not fire.is_burning() and not fire.get_node("Light").visible)
	var interactable: Interactable = fire.get_node("Interactable")
	interactable.interact(_player)
	_check("không có gỗ thì không nhóm được", not fire.is_burning())
	_player.inventory.add(WOOD, 1)
	interactable.interact(_player)
	_check("thêm một gỗ thì cháy lại", fire.is_burning() and _player.inventory.total_of(WOOD) == 0)
	var names := _player.builder.catalog.map(func(data: BuildingData) -> StringName: return data.id)
	_check("có trong bảng xây dựng", names.has(&"campfire"))
	fire.free()
