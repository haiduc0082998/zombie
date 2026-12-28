extends "res://tests/test_case.gd"
## Giai đoạn 7.1: muối khoáng, nóng, dinh dưỡng, giấc ngủ, đề kháng và cách chúng nối với nhau. Cách chạy: xem README.md.

var _clock: WorldClock


func _scene_path() -> String:
	return "res://scenes/city/city.tscn"


func _run() -> void:
	(_room.get_node("ZombieSpawner") as ZombieSpawner).set_physics_process(false)
	_player.stats.set_physics_process(false)
	_clock = _room.get_node("WorldClock")
	_test_salt()
	_test_heat()
	_test_diet()
	_test_immunity()
	_test_tiredness()
	_test_notices()
	_test_is_repeatable()
	_test_items()
	_test_climate()
	_test_gentle_start()
	await _test_sleep()
	await _test_panel()
	_test_saving()


func _test_salt() -> void:
	var stats := SurvivalStats.new()
	stats.thirst = 20.0
	stats.hydration.salt = 50.0
	stats.consume(_item("water_bottle"))
	_check("uống nước lã thì muối loãng ra", stats.hydration.salt < 47.0 and stats.thirst > 50.0)
	var resting := SurvivalStats.new()
	var running := SurvivalStats.new()
	running.is_sprinting = true
	resting.advance(60.0)
	running.advance(60.0)
	_check("chạy thì mất muối nhanh hơn", running.hydration.salt < resting.hydration.salt - 3.0)
	stats.hydration.salt = 20.0
	stats.stamina = 0.0
	resting.stamina = 0.0
	stats.advance(2.0)
	resting.advance(2.0)
	_check("thiếu muối thì hồi sức chậm", stats.stamina < resting.stamina * 0.8)
	stats.hydration.salt = 5.0
	stats.thirst = 100.0
	_check("cạn muối thì chuột rút, đi chậm", stats.speed_multiplier() < 0.9)
	_check("đủ nước vẫn uống được gói bù khoáng, hết chuột rút", stats.consume(_item("rehydration_salts")) and stats.speed_multiplier() == 1.0)
	for body: SurvivalStats in [stats, resting, running]:
		body.free()


func _test_heat() -> void:
	var bare := SurvivalStats.new()
	var dressed := SurvivalStats.new()
	dressed.insulation = 0.6
	for body: SurvivalStats in [bare, dressed]:
		body.hotness = 1.0
		_pass(body, 60)
	_check("giữa trưa sa mạc: mặc ấm nóng %d, mặc mỏng nóng %d" % [dressed.temperature.heat, bare.temperature.heat],
			dressed.temperature.is_hot() and not bare.temperature.is_hot())
	_check("nóng thì khát nhanh, mất muối", dressed.thirst < bare.thirst and dressed.hydration.salt < bare.hydration.salt - 1.0)
	_pass(dressed, 60)
	dressed.thirst = 60.0
	dressed.hunger = 60.0
	var before := dressed.health
	_pass(dressed, 5)
	_check("ở lì thì sốc nhiệt, mất máu", dressed.temperature.has_heatstroke() and dressed.health < before)
	var heat := dressed.temperature.heat
	dressed.consume(_item("water_bottle"))
	_check("uống nước thì mát bớt", dressed.temperature.heat < heat - 10.0)
	dressed.hotness = 0.0
	_pass(dressed, 90)
	_check("vào chỗ mát thì hết nóng", dressed.temperature.heat <= 0.0 and dressed.speed_multiplier() == 1.0)
	var plains := SurvivalStats.new()
	plains.hotness = WorldClock.PLAINS_HEAT
	plains.insulation = 0.5
	_pass(plains, 180)
	_check("trưa đồng bằng mặc đủ đồ vẫn chưa nóng", not plains.temperature.is_hot())
	for body: SurvivalStats in [bare, dressed, plains]:
		body.free()


func _test_diet() -> void:
	# Năm ngày chỉ ăn bánh mì, uống nước lã; so với ăn đồ hộp, uống nước cam.
	var plain := _live_on(["bread"], ["water_bottle"], 5)
	var varied := _live_on(["canned_food"], ["juice"], 5)
	_check("chỉ ăn bánh mì: no %d mà đạm còn %d, vitamin còn %d" % [plain.hunger, plain.nutrition.protein, plain.nutrition.vitamins],
			plain.hunger > 40.0 and plain.nutrition.lacks_protein() and plain.nutrition.lacks_vitamins())
	_check("ăn uống đủ thứ thì không thiếu gì", BodyReport.active(varied).filter(func(id: StringName) -> bool: return id != &"tired" and id != &"exhausted").is_empty())
	plain.nutrition.protein = 10.0
	plain.hunger = 100.0
	plain.thirst = 100.0
	varied.hunger = 100.0
	varied.thirst = 100.0
	plain.health = 50.0
	varied.health = 50.0
	plain.advance(10.0)
	varied.advance(10.0)
	_check("thiếu đạm thì lành chậm", plain.health < varied.health - 1.0)
	_check("no rồi vẫn ăn thêm được món có đạm", plain.consume(_item("jerky")))
	plain.free()
	varied.free()


func _test_immunity() -> void:
	var strong := SurvivalStats.new()
	var weak := SurvivalStats.new()
	strong.rest.value = 100.0
	strong.nutrition.protein = 100.0
	strong.nutrition.vitamins = 100.0
	weak.rest.value = 5.0
	weak.nutrition.protein = 5.0
	weak.nutrition.vitamins = 5.0
	for body: SurvivalStats in [strong, weak]:
		body.hunger_drain = 0.0
		body.thirst_drain = 0.0
		_pass(body, 400)
	_check("thiếu ngủ, thiếu chất thì đề kháng tụt (%d so với %d)" % [weak.immunity.level, strong.immunity.level],
			weak.immunity.is_weak() and not strong.immunity.is_weak())
	for body: SurvivalStats in [strong, weak]:
		body.illness.infect()
		_pass(body, 60)
	_check("đề kháng yếu thì nhiễm trùng nặng nhanh hơn", weak.illness.infection > strong.illness.infection * 1.25)
	for body: SurvivalStats in [strong, weak]:
		body.illness.cold = 60.0
		_pass(body, 60)
	_check("đề kháng yếu thì lâu khỏi cảm", weak.illness.cold > strong.illness.cold + 3.0)
	strong.free()
	weak.free()


func _test_tiredness() -> void:
	var stats := SurvivalStats.new()
	_check("mới chơi thì tay vững", stats.tremor() == 0.0)
	stats.rest.value = 5.0
	var shaky := stats.tremor()
	_check("thiếu ngủ thì tay run, đi chậm", shaky > 0.5 and stats.speed_multiplier() < 1.0)
	stats.consume(_item("coffee"))
	_check("cà phê đỡ run nhưng không thay giấc ngủ", stats.tremor() < shaky and stats.rest.value == 5.0)
	stats.free()
	var fresh := SurvivalStats.new()
	fresh.hunger_drain = 0.0
	fresh.thirst_drain = 0.0
	_pass(fresh, 300)
	_check("thức một ngày chưa buồn ngủ", not fresh.rest.is_tired())
	_pass(fresh, 400)
	_check("thức hơn hai ngày thì buồn ngủ", fresh.rest.is_tired())
	fresh.free()


func _test_notices() -> void:
	var stats := SurvivalStats.new()
	var told: Array[String] = []
	stats.noticed.connect(func(message: String) -> void: told.append(message))
	_pass(stats, 5)
	_check("khỏe thì không nhắc gì", told.is_empty())
	stats.hydration.salt = 20.0
	stats.rest.value = 20.0
	_pass(stats, 30)
	_check("mỗi tình trạng báo đúng một lần, có lời khuyên", told.size() == 2 and "muối" in told[0] and "giường" in told[1])
	var missing := BodyReport.TEXTS.values().filter(func(text: Array) -> bool: return text[0].is_empty() or text[1].is_empty())
	_check("tình trạng nào cũng có tên và lời khuyên", missing.is_empty())
	stats.free()


func _test_is_repeatable() -> void:
	var results: Array[Array] = []
	for time in 2:
		var stats := _live_on(["canned_food", "crackers"], ["water_bottle"], 2)
		results.append(stats.body_state + [stats.hunger, stats.thirst, stats.health])
		stats.free()
	_check("cùng cách sống thì ra cùng kết quả", results[0] == results[1])


func _test_items() -> void:
	var bad: Array[String] = []
	for id: String in ["rehydration_salts", "vitamins"]:
		var item := _item(id)
		var medical: LootTable = load("res://resources/loot/medical.tres")
		if (item.mesh == null or item.mesh.get_surface_count() != 1 or not SurvivalStats.is_consumable(item) or TradePrices.value_of(item) <= TradePrices.OTHER
				or not medical.entries.any(func(entry: LootEntry) -> bool: return entry.item == item)):
			bad.append(id)
	_check("hai món mới có hình, có giá, có trong tủ thuốc, lỗi: %s" % [bad], bad.is_empty())
	_check("mô tả ghi thành phần: %s" % _item("jerky").nutrition_text(), "Đạm +34" in _item("jerky").nutrition_text())


func _test_climate() -> void:
	_clock.set_weather(WorldClock.Weather.CLEAR)
	_clock.hour = 12.0
	_clock.settle()
	_clock._is_in_desert = true
	var desert := _clock.hotness(false)
	_check("mái che và đồng bằng mát hơn sa mạc", _clock.hotness(true) < desert * 0.5)
	_clock._is_in_desert = false
	_check("đồng bằng mát hơn sa mạc", _clock.hotness(false) < desert * 0.6)
	_clock._is_in_desert = true
	_clock.set_weather(WorldClock.Weather.STORM)
	_clock.settle()
	_check("mây che thì bớt nóng", _clock.hotness(false) < desert * 0.5)
	_clock.hour = 23.0
	_check("đêm thì không nóng", _clock.hotness(false) < 0.01)
	_clock.set_weather(WorldClock.Weather.CLEAR)
	_clock.hour = 8.0
	_clock.settle()


# Ngày đầu phải dễ: chơi bình thường một ngày rưỡi thì chưa gặp tình trạng xấu nào ngoài đói khát.
func _test_gentle_start() -> void:
	var stats := _live_on(["crackers"], ["water_bottle"], 1)
	_pass(stats, 150)
	var found := BodyReport.active(stats).filter(func(id: StringName) -> bool: return id != &"hungry" and id != &"thirsty")
	_check("ngày đầu chưa bị gì thêm: %s" % [found], found.is_empty())
	stats.free()


func _test_sleep() -> void:
	var stats := _player.stats
	var bed: Node3D = load("res://scenes/buildings/bed.tscn").instantiate()
	bed.position = _player.global_position + Vector3(0, 30, 0)
	_room.add_child(bed)
	var fire: Campfire = load("res://scenes/buildings/campfire.tscn").instantiate()
	fire.position = bed.position + Vector3(40, 0, 0)
	_room.add_child(fire)
	await _frames(3)
	fire.set_physics_process(false)
	stats.hunger = 80.0
	stats.thirst = 80.0
	stats.rest.value = 95.0
	_check("tỉnh như sáo thì không ngủ được", Sleep.refusal(_player, bed) == "Bạn chưa buồn ngủ")
	stats.rest.value = 20.0
	stats.start_bleeding()
	_check("đang chảy máu thì không ngủ được", not Sleep.refusal(_player, bed).is_empty())
	stats.bleed_left = 0.0
	var zombie: Zombie = load("res://scenes/zombies/zombie.tscn").instantiate()
	zombie.position = _player.global_position + Vector3(0, 0.1, 6)
	_room.add_child(zombie)
	zombie.set_physics_process(false)
	zombie.state = Zombie.State.CHASE
	_check("zombie đang đuổi thì không ngủ được", "kẻ địch" in Sleep.refusal(_player, bed))
	zombie.free()
	_clock.day = 1
	_clock.hour = 8.5
	fire.fuel_seconds = 100.0
	_check("đủ điều kiện thì ngủ được", Sleep.refusal(_player, bed).is_empty())
	bed.get_node("Interactable").interact(_player)
	await _frames(90)
	_check("ngủ dậy tỉnh táo, trôi vài giờ (%.1f giờ)" % _clock.hour, stats.rest.value > 95.0 and _clock.hour > 13.0 and _clock.hour < 18.0)
	_check("ngủ vẫn đói khát dần, lửa vẫn cháy", stats.hunger < 78.0 and stats.thirst < 75.0 and fire.fuel_seconds < 10.0 and not stats.is_asleep)
	stats.rest.value = 0.0
	stats.hunger = 90.0
	stats.thirst = 90.0
	_clock.hour = 20.0
	var story := Sleep.run(_player)
	_check("bầy đêm kéo tới thì giật mình dậy lúc 22 giờ: %s" % story, int(_clock.hour) == WorldEvents.HORDE_HOUR and "bầy" in story)
	_clock.day = BloodMoon.EVERY_NIGHTS
	_clock.hour = 15.0
	stats.rest.value = 0.0
	story = Sleep.run(_player)
	_check("trăng máu lên thì dậy ngay", int(_clock.hour) == WorldClock.DUSK and "trăng máu" in story)
	_check("đêm trăng máu không ngủ được", "trăng máu" in Sleep.refusal(_player, bed))
	_clock.day = 1
	_clock.hour = 9.0
	stats.rest.value = 0.0
	stats.thirst = 12.0
	story = Sleep.run(_player)
	_check("khát quá thì tỉnh giấc, không chết trong lúc ngủ", "khát" in story and not stats.is_dead)
	bed.free()
	fire.free()
	var old_bed: Node = load("res://scenes/city/furniture/old_bed_0.tscn").instantiate()
	_check("giường cũ trong nhà cũng ngủ được", Interactable.find_on(old_bed) is SleepSpot)
	old_bed.free()


func _test_panel() -> void:
	var stats := _player.stats
	stats.body_state = [20.0, 0.0, 80.0, 80.0, 90.0, 75.0]
	stats.hunger = 80.0
	stats.thirst = 80.0
	stats.warmth = 100.0
	stats.changed.emit()
	var panel: BodyPanel = _player.get_node("HUD/BodyPanel")
	await _press_key(KEY_J)
	_check("J mở bảng Cơ thể, nói rõ bị gì và nên làm gì", panel.visible and "Thiếu muối" in panel.advice_text() and "Ăn đồ mặn" in panel.advice_text())
	_check("HUD ghi tình trạng", "Thiếu muối" in (_player.get_node("HUD/Bleeding") as Label).text)
	await _press_key(KEY_J)
	_check("J đóng bảng", not panel.visible)


func _test_saving() -> void:
	var stats := _player.stats
	stats.body_state = [31.0, 42.0, 53.0, 64.0, 75.0, 86.0]
	var saved := _player.pack()
	stats.body_state = [80.0, 0.0, 75.0, 75.0, 90.0, 75.0]
	_player.unpack(saved)
	_check("lưu và tải giữ nguyên cơ thể", stats.body_state == [31.0, 42.0, 53.0, 64.0, 75.0, 86.0])
	stats.body_state = [10.0, 20.0]
	_check("bản lưu thiếu chỉ số thì giữ mức đang có", stats.body_state == [10.0, 20.0, 53.0, 64.0, 75.0, 86.0])
	stats.body_state = [31.0]
	saved["stats"].erase(&"body_state")
	_player.unpack(saved)
	_check("bản lưu cũ vẫn tải được", stats.hydration.salt == 31.0)


## Sống `days` ngày bình thường: đói thì ăn, khát thì uống, mỗi ngày chạy một phút.
func _live_on(foods: Array, drinks: Array, days: int) -> SurvivalStats:
	var stats := SurvivalStats.new()
	var meals := 0
	for second in days * 300:
		stats.is_sprinting = second % 300 < 60 and stats.can_sprint()
		stats.advance(1.0)
		if stats.hunger < 55.0:
			stats.consume(_item(foods[meals % foods.size()]))
			meals += 1
		if stats.thirst < 55.0:
			stats.consume(_item(drinks[0]))
	stats.is_sprinting = false
	return stats


func _pass(stats: SurvivalStats, seconds: int) -> void:
	for second in seconds:
		stats.advance(1.0)


func _item(id: String) -> ItemData:
	return load("res://resources/items/%s.tres" % id)
