extends "res://tests/test_case.gd"
## Giai đoạn 7.3: triệu chứng, khám, liều thuốc, kết luận, lây bệnh, cư dân ốm. Cách chạy: xem README.md.


func _run() -> void:
	_test_symptoms()
	_test_examination()
	_test_doses()
	_test_care()
	_test_notes()
	_test_verdict()
	_test_saving()
	await _test_panel()
	await _test_smoke()
	await _test_members()
	await _test_contagion()


func _test_symptoms() -> void:
	var by_symptom: Dictionary[StringName, int] = {}
	for setup: Dictionary in [{"infection": 60.0}, {"cold": 50.0}, {"cold": 85.0}, {"gut": 70.0}, {"gut": 30.0}, {"upset": 40.0}, {"airway": 50.0}]:
		var illness := Illness.new()
		for property: String in setup:
			illness.set(property, setup[property])
		_check("%s có triệu chứng và có trong sổ tay" % [setup], not illness.symptoms().is_empty() and illness.causes().size() == 1
				and Diagnosis.CAUSES.has(illness.causes()[0]))
		for id in illness.symptoms():
			by_symptom[id] = by_symptom.get(id, 0) + 1
	_check("sốt, ho, đau bụng đều có nhiều nguyên nhân", by_symptom[&"fever"] + by_symptom[&"high_fever"] >= 3 and by_symptom[&"cough"] >= 3 and by_symptom[&"stomach"] >= 2)
	_check("khỏe thì không có triệu chứng", Illness.new().symptoms().is_empty() and Illness.new().fever() == 0.0)


func _test_examination() -> void:
	var illness := Illness.new()
	var heat := BodyHeat.new()
	_check("khỏe thì 36,7 độ", _found(illness, heat, true, 0) == "36,7°C")
	illness.cold = 85.0
	var lung := _found(illness, heat, true, 0).to_float()
	_check("không có nhiệt kế thì chỉ sờ trán", "sờ trán thấy nóng" == _found(illness, heat, false, 0))
	var lung_breath := _found(illness, heat, true, 2)
	illness.cold = 50.0
	_check("cảm và viêm phổi khám ra khác nhau", _found(illness, heat, true, 2) != lung_breath and "38" not in _found(illness, heat, true, 0) and lung >= 38.0)
	illness.cold = 85.0
	illness.relief_left = 60.0
	_check("thuốc giảm đau che bớt sốt, bảng khám có nhắc", Examination.temperature(illness, heat, 35.0) < 37.7
			and Examination.findings(illness, heat, 35.0, false, true).any(func(entry: Array) -> bool: return "che bớt" in entry[1]))
	heat.heat = 80.0
	illness = Illness.new()
	_check("say nóng cũng làm nhiệt kế lên cao, có ghi là do trời", "39" in _found(illness, heat, true, 0) and "vì trời" in _found(illness, heat, true, 0))
	var every := ""
	for value: float in [20.0, 50.0, 90.0]:
		illness.infection = value
		illness.cold = value
		illness.gut = value
		illness.upset = value
		illness.airway = value
		for entry in Examination.findings(illness, heat, 35.0, false, true):
			every += entry[1]
	_check("kết quả khám không nói thẳng tên bệnh", not "nhiễm" in every.to_lower() and not "viêm" in every.to_lower() and not "cảm lạnh" in every.to_lower())


func _test_doses() -> void:
	var stats := _healthy()
	stats.illness.infection = 60.0
	stats.consume(_item("antibiotics"))
	stats.consume(_item("antibiotics"))
	_check("hai liều thì chưa sao", not stats.is_poisoned() and not stats.illness.is_upset())
	_check("biết trước liều thứ ba là quá", stats.illness.is_over_limit(_item("antibiotics")))
	stats.consume(_item("antibiotics"))
	_check("liều thứ ba thì trúng độc, buồn nôn", stats.is_poisoned() and stats.illness.is_upset() and stats.illness.fever() > 1.0)
	stats.free()
	stats = _healthy()
	stats.illness.infection = 90.0
	stats.illness.antibiotic_left = 30.0
	var before := stats.illness.infection
	for second in 30:
		stats.advance(1.0)
	var lowest := stats.illness.infection
	for second in 60:
		stats.advance(1.0)
	_check("hết thuốc mà chưa khỏi thì bệnh nặng lại", lowest < before - 10.0 and stats.illness.infection > lowest + 5.0)
	stats.free()
	stats = _healthy()
	stats.health = 50.0
	for i in 3:
		stats.consume(_item("painkillers"))
	_check("lạm dụng thuốc giảm đau để hồi máu thì quá liều", stats.is_poisoned())
	stats.free()


func _test_care() -> void:
	var resting := Illness.new()
	var working := Illness.new()
	var neglected := Illness.new()
	for illness: Illness in [resting, working, neglected]:
		illness.cold = 60.0
	for second in 60:
		resting.advance(1.0, false, 1.0, Illness.care_level(true, true, true))
		working.advance(1.0, false, 1.0, Illness.care_level(true, true, false))
		neglected.advance(1.0, false, 1.0, Illness.care_level(false, false, false))
	_check("nghỉ, ấm, ăn đủ thì mau khỏi (%.0f, %.0f, %.0f)" % [resting.cold, working.cold, neglected.cold],
			resting.cold < working.cold - 5.0 and working.cold < neglected.cold - 3.0)


func _test_notes() -> void:
	var stats := _healthy()
	stats.thirst = 30.0
	var water := WaterSource.RAW_WATER.with_quality(Vector3(60, 80, 0))
	stats.consume(water)
	stats.advance(130.0)
	_check("nhớ lại được đã uống gì, bao lâu: %s" % [stats.illness.notes()], "nước" in stats.illness.notes()[0] and "2 phút" in stats.illness.notes()[0])
	for i in 10:
		stats.illness.note("Chuyện %d" % i)
	_check("chỉ nhớ vài chuyện gần nhất", stats.illness.notes().size() == Illness.MAX_NOTES and "Chuyện 9" in stats.illness.notes()[0])
	stats.advance(Illness.NOTE_SECONDS + 5.0)
	_check("lâu quá thì quên", stats.illness.notes().is_empty())
	stats.free()


func _test_verdict() -> void:
	for guess: StringName in [&"", &"smoke", &"lung"]:
		var illness := Illness.new()
		var told: Array[String] = []
		illness.recovered.connect(func(message: String) -> void: told.append(message))
		illness.airway = 40.0
		illness.advance(1.0, false)
		illness.conclusion = guess
		_check("chưa khỏi thì chưa nói đúng sai", told.is_empty())
		illness.airway = 0.0
		illness.advance(1.0, false)
		var expected := "kết luận đúng" if guess == &"smoke" else "Thật ra là" if guess else "Đã khỏi:"
		_check("khỏi thì tổng kết: %s" % [told], told.size() == 1 and expected in told[0] and "khói" in told[0] and illness.conclusion == &"")


func _test_saving() -> void:
	var illness := Illness.new()
	illness.airway = 100.0
	illness.antibiotic_left = 177.0
	illness.advance(1.0, false)
	illness.conclusion = &"smoke"
	illness.note("Ăn bánh")
	illness.advance(120.0, false)
	var packed: Array = bytes_to_var(var_to_bytes(illness.state))
	var copy := Illness.new()
	copy.state = packed
	_check("lưu và tải giữ nguyên thuốc, kết luận, chuyện đã nhớ", copy.airway == illness.airway and copy.antibiotic_left > 50.0 and copy.conclusion == &"smoke" and copy.notes() == illness.notes()
			and copy._had == illness._had)
	copy.state = [50.0, 0.0, 0.0, false, 10.0, 0.0, 0.0]
	_check("bản lưu 7.2 vẫn tải được", copy.infection == 50.0 and copy.airway == 0.0 and copy.conclusion == &"" and copy.notes().is_empty())


func _test_panel() -> void:
	var stats := _player.stats
	var bag := _player.inventory
	for slot in bag.capacity:
		bag.remove_at(slot, 999)
	stats.illness.cold = 85.0
	await _press_key(KEY_J)
	var body: BodyPanel = _player.get_node("HUD/BodyPanel")
	_check("bảng Cơ thể nói triệu chứng và gợi ý", "Khó thở" in body.advice_text() and not "iêm phổi" in body.advice_text())
	await _click(body.exam_button, MOUSE_BUTTON_LEFT)
	var panel: ExamPanel = _player.get_node("HUD/ExamPanel")
	_check("nút Khám mở bảng khám", panel.visible and not body.visible and "khò khè" in panel.text())
	_check("bảng khám vừa màn hình", panel.size.y <= 720.0 and panel.size.x <= 1200.0)
	bag.add(_item("thermometer"), 1)
	bag.add(_item("antibiotics"), 3)
	panel.refresh()
	_check("có nhiệt kế thì ra số độ", "°C" in panel.text())
	await _click(panel.cause_button(&"lung"), MOUSE_BUTTON_LEFT)
	_check("chọn kết luận thì hiện sổ tay", stats.illness.conclusion == &"lung" and "Uống kháng sinh" in panel.text())
	await _frames(2)
	_check("HUD ghi điều mình đoán", "bạn đoán: viêm phổi" in (_player.get_node("HUD/Bleeding") as Label).text)
	panel.use_medicine(_item("antibiotics"))
	panel.use_medicine(_item("antibiotics"))
	_check("uống thuốc ngay trong bảng", bag.total_of(_item("antibiotics")) == 1 and stats.illness.antibiotic_left > 300.0)
	panel.use_medicine(_item("antibiotics"))
	_check("sắp quá liều thì cảnh báo, chưa mất thuốc", bag.total_of(_item("antibiotics")) == 1 and "quá liều" in panel.text() and not stats.is_poisoned())
	panel.use_medicine(_item("antibiotics"))
	_check("nhấn lần nữa thì vẫn dùng và chịu hậu quả", bag.total_of(_item("antibiotics")) == 0 and stats.is_poisoned())
	await _press_key(KEY_ESCAPE)
	_check("Esc đóng bảng khám", not panel.visible)
	for slot in bag.capacity:
		if bag.item_at(slot) == _item("thermometer"):
			_player.use_slot(slot)
	_check("dùng nhiệt kế thì mở bảng khám, không mất", panel.visible and bag.total_of(_item("thermometer")) == 1)
	_player.close_menus()
	stats.illness.state = []
	stats.poison_left = 0.0


func _test_smoke() -> void:
	for i in 14:
		HazardZone.choke_player(_player)
	_check("đứng trong khói vài giây thì ho, không sốt", &"cough" in _player.stats.illness.symptoms() and _player.stats.illness.fever() == 0.0)
	_player.stats.illness.state = []


func _test_members() -> void:
	var member := await _join("An", Vector3(12, 0, 8))
	member.set_job(Survivor.Job.WOOD)
	var fit := member.productivity()
	member.illness.cold = 50.0
	_check("cư dân ốm thì làm chậm", member.productivity() < fit and not member.is_bedridden())
	member.illness.cold = 85.0
	var before := member.health
	member._work_left = 30.0
	member._advance_illness(10.0)
	member._live(1.0)
	_check("ốm nặng thì nằm nghỉ, mất máu dần", member.is_bedridden() and member.health < before and member._work_left == 30.0)
	await _press_key(KEY_N)
	var community: CommunityPanel = _player.get_node("HUD/CommunityPanel")
	var row := community.get_node("%Members").get_child(0)
	_check("bảng cộng đồng ghi triệu chứng", "khó thở" in (row.get_child(0) as Label).text and "ốm" in (row.get_child(1) as Button).text)
	await _click(row.get_child(2), MOUSE_BUTTON_LEFT)
	var panel: ExamPanel = _player.get_node("HUD/ExamPanel")
	_check("khám được cư dân", panel.visible and "Khám An" in panel.text())
	_player.inventory.add(_item("antibiotics"), 1)
	panel.use_medicine(_item("antibiotics"))
	_check("cho cư dân uống thuốc trong túi mình", member.illness.antibiotic_left > 170.0 and _player.inventory.total_of(_item("antibiotics")) == 0)
	for second in 60:
		member._advance_illness(1.0)
	_check("đúng thuốc thì cư dân đỡ", not member.illness.has_pneumonia())
	var saved := member.pack()
	member.illness.state = []
	member.unpack(saved)
	_check("lưu và tải giữ bệnh của cư dân", member.illness.is_sick())
	saved.erase("illness")
	saved.erase("warmth")
	member.unpack(saved)
	_check("bản lưu cũ của cư dân vẫn tải được", member.illness.causes().is_empty())
	member._take_in(WaterSource.RAW_WATER.with_quality(Vector3(60, 90, 0)))
	for second in 90:
		member._advance_illness(1.0)
	_check("ăn uống bẩn thì cư dân đau bụng", member.illness.has_stomach_ache())
	member.illness.state = []
	member.temperature.warmth = 20.0
	member._chill = 1.5
	for second in 120:
		member._advance_illness(1.0)
	_check("nằm ngoài lạnh lâu thì cư dân ốm", member.illness.is_sick())
	member.illness.infection = 100.0
	member.health = 1.0
	member._advance_illness(5.0)
	_check("bỏ mặc thì chết vì bệnh", member.is_dead and Community.members(self).is_empty())
	panel.refresh()
	_check("người đang khám chết thì bảng không lỗi", "Không còn" in panel.text())
	_player.close_menus()


func _test_contagion() -> void:
	var sick := await _join("Bình", Vector3(12, 0, 8))
	var near := await _join("Chi", Vector3(13.5, 0, 8))
	var far := await _join("Dũng", Vector3(20, 0, 8))
	_player.position = Vector3(-15, 0, -15)
	sick.illness.airway = 60.0
	Contagion.spread(sick, sick.illness, "Bình", 1.0)
	_check("ho vì khói thì không lây", near.illness.cold == 0.0)
	sick.illness.cold = 50.0
	Contagion.spread(sick, sick.illness, "Bình", 1.0)
	_check("một lần ho chưa đủ bệnh", near.illness.cold > 0.0 and not near.illness.is_sick())
	Contagion.spread(sick, sick.illness, "Bình", 1.0)
	_check("ở gần người ho lâu thì lây, ở xa thì không", near.illness.is_sick() and far.illness.cold == 0.0 and "Bình" in near.illness.notes()[0])
	for i in 2:
		_player.position = sick.position + Vector3(0, 0, 1.5)
		Contagion.spread(sick, sick.illness, "Bình", 1.0)
	_check("người chơi cũng bị lây", _player.stats.illness.is_sick())


func _found(illness: Illness, heat: BodyHeat, has_thermometer: bool, index: int) -> String:
	return Examination.findings(illness, heat, 35.0, false, has_thermometer)[index][1]


func _healthy() -> SurvivalStats:
	var stats := SurvivalStats.new()
	stats.hunger_drain = 0.0
	stats.thirst_drain = 0.0
	stats.hunger = 100.0
	stats.thirst = 100.0
	return stats


func _join(person: String, at: Vector3) -> Survivor:
	var survivor: Survivor = load("res://scenes/npcs/survivor.tscn").instantiate()
	survivor.display_name = person
	survivor.position = at
	survivor.illness.is_scratch_safe = true
	survivor.walk_speed = 0.0
	_room.add_child(survivor)
	await _frames(3)
	var data: BuildingData = load("res://resources/buildings/bed.tres")
	var bed: Node3D = data.scene.instantiate()
	(bed.get_node("BuildingPiece") as BuildingPiece).data = data
	bed.position = at + Vector3(0, 0, -3)
	_room.add_child(bed)
	survivor.try_recruit(_player)
	return survivor


func _item(id: String) -> ItemData:
	return load("res://resources/items/%s.tres" % id)
