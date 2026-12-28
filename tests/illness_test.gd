extends "res://tests/test_case.gd"
## Viêm, nhiễm trùng, cảm lạnh, viêm phổi và thuốc chữa. Cách chạy: xem README.md.

const MEDICINES: Array[String] = ["antiseptic", "antibiotics", "cold_medicine", "painkillers"]


func _run() -> void:
	_test_wound()
	_test_infection()
	_test_cold()
	_test_relief()
	_test_items()
	await _test_player()


func _test_wound() -> void:
	var stats := _healthy()
	stats.start_bleeding()
	stats.consume(_item("bandage"))
	stats.advance(60.0)
	_check("băng kịp thì không viêm", not stats.illness.is_inflamed())
	stats.start_bleeding()
	stats.advance(stats.bleed_seconds + 0.1)
	_check("để máu tự khô thì viêm", stats.illness.is_inflamed() and not stats.is_bleeding())
	stats.illness.infection = 0.0
	stats.health = 100.0
	stats.start_bleeding()
	_check("bôi cồn lúc đang chảy máu được một lần", stats.consume(_item("antiseptic")) and not stats.consume(_item("antiseptic")))
	stats.advance(stats.bleed_seconds + 0.1)
	_check("đã sát trùng thì để khô cũng không viêm", not stats.illness.is_inflamed())
	stats.start_bleeding()
	stats.advance(stats.bleed_seconds + 0.1)
	_check("vết thương mới thì phải sát trùng lại", stats.illness.is_inflamed())
	stats.illness.infection = 0.0
	stats.illness.on_scratched(1.0)
	_check("bị cào có thể viêm", stats.illness.is_inflamed())
	stats.free()


func _test_infection() -> void:
	var stats := _healthy()
	var messages: Array[String] = []
	stats.illness.worsened.connect(func(message: String) -> void: messages.append(message))
	stats.illness.infect()
	stats.health = 50.0
	stats.advance(1.0)
	_check("đang viêm thì máu không tự hồi", stats.health == 50.0)
	var seconds := _seconds_until(stats, stats.illness.is_infected)
	_check("viêm thành nhiễm trùng sau %d giây, đủ thời gian tìm thuốc" % seconds, seconds > 120 and seconds < 300)
	_check("nhiễm trùng thì chậm lại, cồn không còn tác dụng", stats.speed_multiplier() < 1.0 and not stats.consume(_item("antiseptic")))
	_seconds_until(stats, stats.illness.is_septic)
	var before := stats.health
	stats.advance(5.0)
	_check("nhiễm trùng máu thì mất máu, báo đủ ba lần", stats.health < before and messages.size() == 3)
	_check("kháng sinh không hết ngay", stats.consume(_item("antibiotics")) and stats.illness.is_septic())
	_check("nặng thì uống hai liều vẫn trong giới hạn", stats.consume(_item("antibiotics")) and not stats.is_poisoned())
	seconds = _seconds_until(stats, func() -> bool: return not stats.illness.is_inflamed())
	_check("nhiễm trùng máu: hai liều chữa hết sau %d giây" % seconds, seconds > 100 and seconds <= 260 and stats.speed_multiplier() == 1.0)
	stats.advance(100.0)
	_check("khỏe thì không phí thuốc", not stats.consume(_item("antibiotics")) and not stats.consume(_item("cold_medicine")))
	stats.illness.infect()
	stats.health = 100.0
	_check("hộp cứu thương chữa được viêm nhẹ", stats.consume(_item("medkit")) and not stats.illness.is_inflamed())
	stats.free()


func _test_cold() -> void:
	var stats := _healthy()
	var coughs := [0]
	stats.illness.coughed.connect(func() -> void: coughs[0] += 1)
	stats.chill = 1.0
	stats.warmth = 20.0
	var seconds := _seconds_until(stats, stats.illness.is_sick)
	_check("run lâu (%d giây) thì cảm lạnh" % seconds, seconds > 30 and seconds < 120)
	stats.chill = 0.0
	stats.warmth = 100.0
	for i in 40:
		stats.advance(0.5)
	_check("cảm thì ho", coughs[0] > 0)
	stats.illness.cold = 50.0
	stats.consume(_item("antibiotics"))
	stats.illness.cold = 50.0
	stats.advance(1.0)
	_check("kháng sinh không chữa cảm, còn hại dạ dày", stats.illness.cold > 49.0 and stats.illness.is_upset())
	stats.illness.antibiotic_left = 0.0
	stats.illness.upset = 0.0
	stats.illness.cold = 50.0
	stats.consume(_item("cold_medicine"))
	seconds = _seconds_until(stats, func() -> bool: return not stats.illness.is_sick())
	_check("thuốc cảm làm mau khỏi (%d giây)" % seconds, seconds < 45)
	stats.illness.cold = 40.0
	_seconds_until(stats, func() -> bool: return stats.illness.cold <= 0.0)
	_check("ấm lại thì cảm tự khỏi", stats.illness.cold <= 0.0)
	stats.illness.cold = 75.0
	stats.health = 80.0
	stats.advance(20.0)
	_check("viêm phổi không tự khỏi và mất máu", stats.illness.has_pneumonia() and stats.health < 80.0)
	stats.consume(_item("cold_medicine"))
	stats.advance(30.0)
	_check("thuốc cảm không chữa được viêm phổi", stats.illness.has_pneumonia())
	stats.consume(_item("antibiotics"))
	stats.advance(60.0)
	_check("kháng sinh thì đỡ", not stats.illness.has_pneumonia())
	stats.free()


func _test_relief() -> void:
	var stats := _healthy()
	stats.illness.infection = 50.0
	_check("thuốc giảm đau làm hết chậm", stats.speed_multiplier() < 1.0 and stats.consume(_item("painkillers")) and stats.speed_multiplier() == 1.0)
	stats.advance(121.0)
	_check("hết thuốc thì chậm lại, bệnh vẫn nặng thêm", stats.speed_multiplier() < 1.0 and stats.illness.infection > 60.0)
	stats.free()


func _test_items() -> void:
	var bad: Array[String] = []
	var medical: LootTable = load("res://resources/loot/medical.tres")
	for id in MEDICINES:
		var item := _item(id)
		var is_found := medical.entries.any(func(entry: LootEntry) -> bool: return entry.item == item)
		if item.mesh == null or item.mesh.get_surface_count() != 1 or not is_found or TradePrices.value_of(item) <= TradePrices.OTHER:
			bad.append(id)
	_check("thuốc có hình, có giá, có trong tủ thuốc, lỗi: %s" % [bad], bad.is_empty())
	_check("có tiếng ho", Sfx.stream("cough") != null)


func _test_player() -> void:
	var stats := _player.stats
	stats.illness.infection = 50.0
	stats.illness.cold = 35.0
	await _frames(3)
	var label: Label = _player.get_node("HUD/Bleeding")
	_check("HUD chỉ ghi triệu chứng: %s" % label.text, label.visible and "Sốt" in label.text and "Ho" in label.text and "Vết thương đau" in label.text
			and not "Cảm" in label.text and not "Nhiễm" in label.text)
	var saved := _player.pack()
	stats.illness.state = [0.0, 0.0, 0.0, false]
	await _frames(3)
	_check("khỏi thì HUD tắt", not label.visible)
	_player.unpack(saved)
	_check("lưu và tải giữ nguyên bệnh", stats.illness.infection >= 50.0 and stats.illness.cold > 30.0)
	_player.inventory.add(_item("antibiotics"), 1)
	_player.use_slot(0)
	_check("dùng thuốc trong túi thì có tác dụng và hết thuốc", stats.illness.antibiotic_left > 170.0 and _player.inventory.total_of(_item("antibiotics")) == 0)
	var zombie: Zombie = load("res://scenes/zombies/zombie.tscn").instantiate()
	# Ngoài tầm nhìn, chỉ có thể nghe.
	zombie.position = _player.position + Vector3(0, 0, 5)
	_room.add_child(zombie)
	zombie.set_physics_process(false)
	await _frames(2)
	stats.illness.coughed.emit()
	_check("zombie ở gần nghe tiếng ho", zombie.state == Zombie.State.SEARCH)
	zombie.free()


func _healthy() -> SurvivalStats:
	var stats := SurvivalStats.new()
	stats.hunger_drain = 0.0
	stats.thirst_drain = 0.0
	stats.hunger = 100.0
	stats.thirst = 100.0
	return stats


func _seconds_until(stats: SurvivalStats, is_done: Callable) -> int:
	for second in 1000:
		if is_done.call():
			return second
		stats.advance(1.0)
	return 1000


func _item(id: String) -> ItemData:
	return load("res://resources/items/%s.tres" % id)
