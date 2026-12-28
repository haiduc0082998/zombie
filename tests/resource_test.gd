extends "res://tests/test_case.gd"
## Giai đoạn 7.2: chất lượng theo từng món, nước, đồ ăn ôi, kim loại gỉ, hóa chất kỵ nhau. Cách chạy: xem README.md.

var _clock: WorldClock
var _aging: ItemAging


func _scene_path() -> String:
	return "res://scenes/city/city.tscn"


func _run() -> void:
	(_room.get_node("ZombieSpawner") as ZombieSpawner).set_physics_process(false)
	_player.stats.set_physics_process(false)
	_player.set_physics_process(false)
	_clock = _room.get_node("WorldClock")
	_aging = _room.get_node("ItemAging")
	_player.inventory.set_capacity(30)
	_test_stacks()
	_test_water()
	_test_gut()
	_test_food()
	_test_rust()
	await _test_jam()
	_test_aging()
	_test_climate()
	_test_saving()
	await _test_sources()
	await _test_barrel()
	await _test_panel()
	_test_maintenance()
	_test_chemistry()
	await _test_reaction()
	_test_is_repeatable()


func _bag(slots := 6) -> Inventory:
	var bag := Inventory.new()
	bag.capacity = slots
	root.add_child(bag)
	return bag


func _item(id: String) -> ItemData:
	return (load("res://resources/items/%s.tres" % id) as ItemData).make_instance()


func _bread(freshness: float) -> FoodData:
	var bread: FoodData = _item("bread")
	bread.freshness = freshness
	return bread


func _water(kind: WaterSource.Kind) -> WaterData:
	return WaterSource.RAW_WATER.with_quality(WaterSource.QUALITY[kind])


func _test_stacks() -> void:
	var bag := _bag()
	var other := _bag()
	bag.add(_bread(90.0), 1)
	bag.add(_bread(80.0), 1)
	_check("độ tươi gần nhau thì dồn chung, lấy trung bình", bag.count_at(0) == 2 and is_equal_approx((bag.item_at(0) as FoodData).freshness, 85.0))
	bag.add(_bread(10.0), 1)
	_check("ổ đã mốc nằm riêng", bag.count_at(0) == 2 and bag.count_at(1) == 1 and bag.total_of(_item("bread")) == 3)
	bag.move_to(0, other, 1)
	other.item_at(0).age(30.0, 1.0, 0.0)
	_check("chia chồng thì mỗi bên cũ riêng", (other.item_at(0) as FoodData).freshness < 60.0 and is_equal_approx((bag.item_at(0) as FoodData).freshness, 85.0))
	_check("định nghĩa gốc không bị đổi", (load("res://resources/items/bread.tres") as FoodData).freshness == 100.0)
	bag.add(_water(WaterSource.Kind.WELL), 1)
	bag.add(_water(WaterSource.Kind.SWAMP), 1)
	_check("nước giếng không trộn với nước đầm", bag.item_at(2) != null and bag.item_at(3) != null and bag.take(_water(WaterSource.Kind.WELL), 2) == 2)
	bag.free()
	other.free()


func _test_water() -> void:
	var lake := _water(WaterSource.Kind.LAKE)
	_check("nước hồ: %s" % lake.state_text(), lake.look_text() == "đục ngầu" and lake.microbe_dose() > 0.5)
	lake.age(4.0, 1.0, 0.0)
	_check("để lắng thì bớt đục nhưng không hết khuẩn", lake.turbidity <= 25.0 and lake.microbes > 55.0)
	lake.boil()
	_check("đun thì hết khuẩn, cặn còn nguyên", lake.microbe_dose() == 0.0 and lake.turbidity > 20.0)
	lake.age(24.0, 1.0, 0.0)
	_check("đun rồi thì khuẩn không mọc lại", lake.microbes == 0.0)
	var filtered := _water(WaterSource.Kind.LAKE)
	filtered.filter()
	_check("lọc thì trong veo mà vẫn còn khuẩn", filtered.look_text() == "nước trong" and filtered.microbe_dose() > 0.1)
	var murky := _water(WaterSource.Kind.LAKE)
	murky.disinfect()
	filtered.disinfect()
	_check("viên khử trùng chỉ mạnh khi nước trong", murky.microbe_dose() > 0.2 and filtered.microbe_dose() == 0.0)
	var oily := _water(WaterSource.Kind.OILY)
	oily.boil()
	_check("đun không làm mất hóa chất", oily.chemical_dose() > 0.4 and "hóa chất" in oily.state_text())
	oily.filter()
	_check("lọc rồi thì nước loang dầu mới uống được", oily.chemical_dose() == 0.0 and oily.microbe_dose() == 0.0)
	_check("nước mưa uống liều cũng không sao", _water(WaterSource.Kind.RAIN).microbe_dose() == 0.0)


func _test_gut() -> void:
	var stats := SurvivalStats.new()
	var told: Array[String] = []
	stats.illness.worsened.connect(func(message: String) -> void: told.append(message))
	stats.thirst = 30.0
	stats.consume(_water(WaterSource.Kind.LAKE))
	stats.advance(10.0)
	_check("uống nước bẩn chưa đau ngay", stats.illness.symptoms().is_empty())
	for second in 60:
		stats.advance(1.0)
	_check("một lúc sau thì đau bụng, có nói vì sao", &"stomach" in stats.illness.symptoms() and told.size() == 1 and "vừa ăn uống gì" in told[0])
	var healthy := SurvivalStats.new()
	healthy.thirst = stats.thirst
	healthy.hydration.salt = stats.hydration.salt
	stats.advance(20.0)
	healthy.advance(20.0)
	_check("đau bụng thì mất nước và muối nhanh", stats.thirst < healthy.thirst - 1.5 and stats.hydration.salt < healthy.hydration.salt - 1.0)
	stats.illness.gut = 70.0
	var is_taken := &"cramps" in stats.illness.symptoms() and stats.consume(_item("antibiotics"))
	for second in 150:
		stats.advance(1.0)
	_check("kháng sinh chữa được, từ từ", is_taken and stats.illness.symptoms().is_empty())
	stats.illness.gut = 30.0
	stats.hunger = 90.0
	stats.thirst = 90.0
	stats.hydration.salt = 90.0
	for second in 240:
		stats.advance(1.0)
	_check("nhẹ thì tự khỏi (còn %.1f, nguy cơ %.2f)" % [stats.illness.gut, stats.illness._risk], stats.illness.gut <= 1.0)
	stats.thirst = 30.0
	stats.consume(_water(WaterSource.Kind.OILY))
	_check("uống nước đầy hóa chất thì trúng độc", stats.poison_left > 5.0)
	stats.illness.state = [1.0, 2.0, 3.0, false]
	_check("bản lưu cũ chưa có bệnh ruột vẫn tải được", stats.illness.gut == 0.0 and stats.illness.cold == 2.0)
	stats.free()
	healthy.free()


func _test_food() -> void:
	var cool := _bread(100.0)
	var hot := _bread(100.0)
	cool.age(24.0, 0.5, 0.0)
	hot.age(24.0, 1.6, 0.0)
	_check("trời lạnh thì lâu hỏng hơn (%d so với %d)" % [cool.freshness, hot.freshness], cool.state_level() == 0 and hot.freshness < cool.freshness - 25.0)
	var jerky := _item("jerky")
	jerky.age(72.0, 1.0, 0.0)
	_check("đồ khô để ba ngày vẫn tốt, đồ hộp không hỏng", jerky.state_level() == 0 and not _item("canned_food").has_state())
	var stats := SurvivalStats.new()
	stats.hunger = 20.0
	stats.consume(_bread(5.0))
	_check("đồ hỏng chỉ còn nửa chất và làm đau bụng", is_equal_approx(stats.hunger, 35.0) and stats.illness._swallowed > 40.0)
	_check("đồ hỏng không bán được", TradePrices.sell_price(_bread(5.0), 1) == 0)
	stats.free()
	var bag := _bag()
	bag.add(_bread(5.0), 1)
	_check("cộng đồng không ăn đồ hỏng", Community.take_food(bag) == null and Community.food_count(bag) == 0)
	bag.free()
	var random := RandomNumberGenerator.new()
	random.seed = 5
	var early := _bread(100.0)
	var late := _bread(100.0)
	early.wear_as_found(random, 0.0)
	late.wear_as_found(random, 24.0 * 8.0)
	_check("bánh mì lục được sau tám ngày thì đã hỏng", early.state_level() == 0 and late.state_level() == 2)


func _test_rust() -> void:
	var dry := _item("machete") as WeaponData
	var wet := _item("machete") as WeaponData
	var oiled := _item("machete") as WeaponData
	oiled.maintain(_item("gun_oil"))
	dry.age(12.0, 1.0, 0.0)
	wet.age(12.0, 1.0, 1.0)
	oiled.age(12.0, 1.0, 1.0)
	_check("dính mưa mau gỉ, có dầu thì không (%.0f, %.0f, %.0f)" % [dry.rust, wet.rust, oiled.rust], dry.rust < 3.0 and wet.rust > 25.0 and oiled.rust < 5.0)
	wet.rust = 80.0
	_check("dao gỉ thì yếu: %s" % wet.state_text(), wet.power() < dry.power() * 0.75)
	wet.maintain(_item("rust_remover"))
	_check("axit tẩy sạch gỉ nhưng để trơ kim loại", wet.rust == 0.0 and wet.is_bare)
	wet.age(12.0, 1.0, 0.0)
	_check("trơ kim loại thì mau gỉ lại", wet.rust > dry.rust * 2.0)
	var bat := _item("baseball_bat") as WeaponData
	bat.age(100.0, 1.0, 1.0)
	_check("gậy gỗ không gỉ", bat.rust == 0.0 and bat.state_text().is_empty())
	_check("súng gỉ thì mất giá", TradePrices.sell_price(_rusty("pistol", 100.0), 1) < TradePrices.sell_price(_item("pistol"), 1))


func _rusty(id: String, rust: float) -> WeaponData:
	var gun := _item(id) as WeaponData
	gun.rust = rust
	return gun


func _test_jam() -> void:
	var clean := _item("pistol") as WeaponData
	var rusty := _rusty("pistol", 100.0)
	var shots := 0
	while not rusty.is_jammed and shots < 100:
		rusty.count_shot()
		shots += 1
	for i in 500:
		clean.count_shot()
	_check("súng gỉ nặng kẹt sau %d phát, súng sạch không bao giờ kẹt" % shots, shots > 8 and shots < 30 and not clean.is_jammed)
	rusty.rounds_loaded = 5
	_player.weapon.toggle(rusty)
	await _frames(2)
	_check("kẹt thì không bắn được", not _player.weapon.try_fire() and rusty.rounds_loaded == 5)
	_player.weapon.start_reload()
	await _frames(90)
	_check("nhấn R thì gỡ được", not rusty.is_jammed and _player.weapon.try_fire() and rusty.rounds_loaded == 4)
	_player.weapon.holster()


func _test_aging() -> void:
	var bag := _player.inventory
	bag.unpack([])
	bag.add(_bread(52.0), 1)
	var told: Array[String] = []
	var listen := func(message: String) -> void: told.append(message)
	_player.notified.connect(listen)
	_clock.hour = 8.0
	_clock.day = 1
	bag.aged_to = -1.0
	_aging._last_hours = -1.0
	_aging.refresh()
	for hour in 6:
		_clock.advance(_clock.seconds_per_hour())
	_player.notified.disconnect(listen)
	var bread := bag.item_at(0) as FoodData
	_check("đồ trong túi cũ đi theo giờ (còn %.0f)" % bread.freshness, bread.freshness < 47.0 and bread.freshness > 30.0)
	_check("vừa ôi thì báo", told.any(func(message: String) -> bool: return "Bánh mì" in message and "ôi" in message))
	var chest := _bag()
	chest.add(_bread(100.0), 1)
	ItemAging.catch_up(chest)
	_clock.day += 1
	ItemAging.catch_up(chest)
	_check("tủ đã lục, hôm sau mở lại thì tính bù", (chest.item_at(0) as FoodData).freshness < 85.0)
	chest.free()
	var dropped := Pickup.spawn(_room, _bread(100.0), 1, _player.global_position + Vector3(1, 0, 0))
	_clock.advance(_clock.seconds_per_hour() * 5.0)
	_check("vứt xuống đất cũng không giữ được tươi", (dropped.item as FoodData).freshness < 97.0)
	dropped.free()
	_clock.day = 1
	_clock.hour = 8.0


func _test_climate() -> void:
	_clock.hour = 0.0
	_clock.set_weather(WorldClock.Weather.STORM)
	_clock.settle()
	var night := ItemAging.climate(false)
	_check("đêm mưa: lạnh nên lâu ôi, ẩm nên mau gỉ", night.x < 0.6 and night.y == 1.0 and ItemAging.climate(true).y == 0.0)
	_clock.hour = 12.0
	_clock.set_weather(WorldClock.Weather.CLEAR)
	_clock.settle()
	_check("trưa nắng thì mau ôi", ItemAging.climate(false).x > 1.3)
	_clock.hour = 8.0
	_clock.settle()


func _test_saving() -> void:
	var bag := _bag()
	var water := _water(WaterSource.Kind.LAKE)
	water.filter()
	var gun := _rusty("pistol", 33.0)
	gun.rounds_loaded = 4
	gun.oil_left = 7.0
	bag.add(_bread(61.0), 2)
	bag.add(water, 1)
	bag.add(gun, 1)
	bag.add(_rusty("machete", 44.0), 1)
	var packed := bag.pack()
	var loaded := _bag()
	loaded.unpack(packed)
	var again := loaded.item_at(2) as WeaponData
	_check("lưu và tải giữ tình trạng từng món", (loaded.item_at(0) as FoodData).freshness == 61.0 and loaded.count_at(0) == 2
			and (loaded.item_at(1) as WaterData).state_text() == water.state_text() and (loaded.item_at(1) as WaterData).microbes == water.microbes
			and again.rust == 33.0 and again.rounds_loaded == 4 and again.oil_left == 7.0 and (loaded.item_at(3) as WeaponData).rust == 44.0)
	_check("lưu lại lần nữa thì y hệt", loaded.pack() == packed)
	loaded.unpack([[0, "bread", 2], [1, "machete", 1], [2, {"id": "pistol", "rounds": 3, "endless": false, "parts": {}}, 1]])
	_check("bản lưu cũ vẫn tải được", (loaded.item_at(0) as FoodData).freshness == 100.0 and (loaded.item_at(1) as WeaponData).rust == 0.0
			and (loaded.item_at(2) as WeaponData).rounds_loaded == 3)
	bag.free()
	loaded.free()


func _test_sources() -> void:
	var sources := get_nodes_in_group(WaterSource.GROUP)
	_check("bản đồ có %d chỗ lấy nước" % sources.size(), sources.size() == WaterSource.LIST.size())
	# Mỗi chỗ phải với tới được: đứng cạnh mép rồi nhìn xuống.
	var space := _player.get_world_3d().direct_space_state
	await _frames(2)
	var bad: Array[String] = []
	for source: WaterSource in sources:
		var is_reachable := false
		for turn in 12:
			var side := Vector3(source.radius * 0.85, 0, 0).rotated(Vector3.UP, turn * TAU / 12.0)
			var edge := source.global_position + side
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(edge + side.normalized() * 0.8 + Vector3.UP * 1.2, edge, 5))
			is_reachable = is_reachable or (hit and hit.collider == source)
		if not is_reachable:
			bad.append("%s %s" % [WaterSource.NAMES[source.kind], source.global_position])
	_check("chỗ nào cũng múc được, lỗi: %s" % [bad], bad.is_empty())
	var bag := _player.inventory
	bag.unpack([])
	var well: WaterSource = sources.filter(func(source: WaterSource) -> bool: return source.kind == WaterSource.Kind.WELL)[0]
	well.get_child(1).interact(_player)
	_check("không có chai thì không múc được", bag.is_empty())
	bag.add(_item("empty_bottle"), 2)
	for child in well.get_children():
		if child is Interactable:
			child.interact(_player)
	_check("có chai rỗng thì múc được nước giếng", bag.total_of(_item("empty_bottle")) == 1 and bag.total_of(_item("raw_water")) == 1)
	bag.unpack([])
	bag.add(_item("water_bottle"), 1)
	_player.stats.thirst = 20.0
	_player.use_slot(0)
	_check("uống hết nước đóng chai thì còn vỏ", bag.total_of(_item("empty_bottle")) == 1 and _player.stats.thirst > 50.0)


func _test_barrel() -> void:
	var barrel: RainBarrel = load("res://scenes/buildings/rain_barrel.tscn").instantiate()
	_room.add_child(barrel)
	barrel.set_physics_process(false)
	barrel.global_position = _player.global_position + Vector3(2, 60, 0)
	await _frames(2)
	barrel.collect(60.0, false, 4.0)
	_check("không mưa thì thùng cạn", barrel.bottles == 0.0)
	barrel.collect(60.0, true, 4.0)
	_check("mưa một phút được vài chai", barrel.bottles > 3.0 and barrel.bottles < 6.0)
	barrel.collect(600.0, true, 40.0)
	_check("đầy thì thôi", barrel.bottles == RainBarrel.CAPACITY)
	barrel.collect(0.0, false, 40.0)
	_check("để lâu thì sinh khuẩn", barrel.microbes > 40.0)
	var state: Dictionary = barrel.save_state()
	_player.inventory.unpack([])
	_player.inventory.add(_item("empty_bottle"), 1)
	barrel.get_node("Interactable").interact(_player)
	_check("lấy nước mưa ra chai", _player.inventory.total_of(_item("raw_water")) == 1 and barrel.bottles == RainBarrel.CAPACITY - 1.0)
	barrel.load_state(state)
	_check("thùng nhớ mực nước", barrel.bottles == RainBarrel.CAPACITY)
	barrel.free()


func _test_panel() -> void:
	var bag := _player.inventory
	var panel: WaterPanel = _player.get_node("HUD/WaterPanel")
	bag.unpack([])
	bag.add(_water(WaterSource.Kind.LAKE), 2)
	bag.add(_item("water_filter"), 2)
	_player.use_slot(0)
	await _frames(2)
	_check("nhấn vào chai thì mở bảng xử lý", panel.visible and not panel.button(&"filter").disabled and panel.button(&"boil").disabled and panel.button(&"disinfect").disabled)
	panel.button(&"filter").pressed.emit()
	_check("lọc cả chồng, tốn hai lõi", panel.water().treatments == WaterData.Treatment.FILTERED and bag.total_of(_item("water_filter")) == 0)
	var fire: Campfire = load("res://scenes/buildings/campfire.tscn").instantiate()
	_room.add_child(fire)
	fire.global_position = _player.global_position + Vector3(1, 0, 0)
	fire.set_physics_process(false)
	fire.fuel_seconds = 100.0
	panel.refresh()
	panel.button(&"boil").pressed.emit()
	_check("cạnh lửa thì đun được, tốn lửa", panel.water().microbes == 0.0 and is_equal_approx(fire.fuel_seconds, 100.0 - Campfire.BOIL_SECONDS * 2.0))
	_player.stats.thirst = 20.0
	panel.button(&"drink").pressed.emit()
	_check("uống ngay trong bảng, trả vỏ chai", bag.count_at(0) == 1 and bag.total_of(_item("empty_bottle")) == 1 and _player.stats.illness._swallowed == 0.0)
	panel.button(&"pour").pressed.emit()
	_check("đổ đi thì giữ vỏ, bảng báo hết nước", bag.total_of(_item("raw_water")) == 0 and bag.total_of(_item("empty_bottle")) == 2 and panel.button(&"drink").disabled)
	fire.free()
	await _press_key(KEY_ESCAPE)
	_check("Esc đóng bảng", not panel.visible)


func _test_maintenance() -> void:
	var bag := _player.inventory
	bag.unpack([])
	var gun := _rusty("pistol", 70.0)
	_player._set_equipped(Equipment.Slot.SIDEARM, gun)
	_player.weapon.toggle(gun)
	bag.add(_item("rust_remover"), 1)
	bag.add(_item("gun_oil"), 2)
	_player.use_slot(0)
	_check("tẩy gỉ khẩu đang cầm", gun.rust == 0.0 and gun.is_bare and bag.total_of(_item("rust_remover")) == 0)
	_player.use_slot(1)
	_check("tra dầu ngay sau đó", gun.oil_left == 48.0 and not gun.is_bare)
	_player.use_slot(1)
	_check("còn dầu thì không phí thêm", bag.total_of(_item("gun_oil")) == 1)
	_player.weapon.holster()


func _test_chemistry() -> void:
	var tablets := _item("water_tablets")
	var acid := _item("rust_remover")
	var oil := _item("gun_oil")
	_check("axit gặp chất oxy hóa: khí độc", Chemistry.reaction_of([tablets, acid] as Array[ItemData]) == Chemistry.Reaction.TOXIC_GAS)
	_check("chất dễ cháy gặp chất oxy hóa: cháy", Chemistry.reaction_of([oil, tablets] as Array[ItemData]) == Chemistry.Reaction.FIRE)
	_check("axit với dầu thì yên", Chemistry.reaction_of([acid, oil] as Array[ItemData]) == Chemistry.Reaction.NONE)
	_check("nhãn có cảnh báo", "Axit" in acid.full_text() and "⚠" in tablets.full_text() and not "⚠" in _item("wood").full_text())
	for index in Recipes.LIST.size():
		var items: Array[ItemData] = []
		for id in Recipes.cost_of(index):
			items.append(Recipes.item_of(id))
		if Chemistry.reaction_of(items) != Chemistry.Reaction.NONE:
			_check("công thức %d không được tự phản ứng" % index, false)


func _test_reaction() -> void:
	var bag := _player.inventory
	bag.unpack([])
	_player.open_crafting()
	var panel: CraftingPanel = _player.get_node("HUD/CraftingPanel")
	panel.grid.put_at(0, _item("water_tablets"), 1)
	panel.grid.put_at(1, _item("rust_remover"), 1)
	panel.grid.put_at(2, _item("wood"), 1)
	await _frames(60)
	_check("xếp chung thì cảnh báo trước", panel.reaction() == Chemistry.Reaction.TOXIC_GAS and "NGUY HIỂM" in panel._hint.text)
	panel.grid.remove_at(1)
	await _frames(5)
	_check("gỡ ra kịp thì thôi", panel.reaction() == Chemistry.Reaction.NONE)
	panel.grid.put_at(1, _item("rust_remover"), 1)
	for frame in 900:
		if panel.reaction() == Chemistry.Reaction.NONE:
			break
		await process_frame
	var zones := _room.get_children().filter(func(node: Node) -> bool: return node is HazardZone)
	_check("để lâu thì khí độc bốc ra, bảng đóng, gỗ trả về túi", zones.size() == 1 and zones[0].kind == HazardZone.Kind.GAS and not panel.visible
			and bag.total_of(_item("wood")) == 1 and bag.total_of(_item("rust_remover")) == 0)
	for zone in zones:
		zone.free()


func _test_is_repeatable() -> void:
	var results: Array[Array] = []
	for time in 2:
		var water := _water(WaterSource.Kind.SWAMP)
		var bread := _bread(100.0)
		var knife := _rusty("machete", 10.0)
		for hour in 48:
			for item: ItemData in [water, bread, knife]:
				item.age(1.0, 1.0 + 0.5 * sin(hour), float(hour % 7 == 0))
		water.filter()
		results.append([water.pack_state(), bread.pack_state(), knife.pack_state()])
	_check("cùng cách làm thì ra cùng kết quả", results[0] == results[1])
