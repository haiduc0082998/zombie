extends "res://tests/test_case.gd"
## Trạm buôn, giá cả và ba loại nhiệm vụ. Cách chạy: xem README.md.

const WOOD: ItemData = preload("res://resources/items/wood.tres")

var _missions: Missions
var _panel: TradePanel


func _scene_path() -> String:
	return "res://scenes/city/city.tscn"


func _run() -> void:
	_missions = _room.get_node("Missions")
	_panel = _player.get_node("HUD/TradePanel")
	(_room.get_node("ZombieSpawner") as ZombieSpawner).set_physics_process(false)
	_player.stats.set_physics_process(false)
	_test_prices()
	await _test_post()
	if _missions.post == null:
		return
	_test_trade()
	await _test_panel()
	_test_fetch()
	_test_clear()
	await _test_rescue()
	_test_abandon()


func _test_prices() -> void:
	var bad: PackedStringArray = []
	for file in DirAccess.get_files_at("res://resources/items"):
		var item: ItemData = load("res://resources/items/" + file.trim_suffix(".remap"))
		var count := TradePrices.bundle_of(item, 99)
		# Đồ dùng mãi không hết thì người buôn không mua.
		if item.is_infinite:
			if TradePrices.sell_price(item, 1) > 0:
				bad.append(item.id)
			continue
		if (TradePrices.value_of(item) <= 0 or TradePrices.sell_price(item, count)
				>= TradePrices.buy_price(item, count, TradePrices.MAX_TRUST)):
			bad.append(item.id)
	_check("món nào cũng có giá, mua đi bán lại luôn lỗ [%s]" % " ".join(bad), bad.is_empty())
	_check("súng bắn tỉa AWM đắt hơn súng lục", TradePrices.value_of(load("res://resources/items/awm.tres"))
			> TradePrices.value_of(load("res://resources/items/pistol.tres")))


func _test_post() -> void:
	_player.set_physics_process(false)
	_player.global_position = Vector3(17, 0.05, 17)
	# Máy chủ đường đi nối ô theo giờ thật.
	var gate := Time.get_ticks_msec() + 20000
	while not _missions.place_post() and Time.get_ticks_msec() < gate:
		await physics_frame
		OS.delay_msec(5)
	_check("dựng được trạm buôn gần người chơi", _missions.post != null
			and _missions.post.global_position.distance_to(_player.global_position) < 58.0)


func _test_trade() -> void:
	var post := _missions.post
	_player.inventory.add(WOOD, 10)
	_check("bán gỗ được nửa giá trị", post.sell(0, _player) == "" and _missions.credit == 1 and _player.inventory.total_of(WOOD) == 9)
	var water := _slot_of(&"water_bottle")
	_check("thiếu điểm thì không mua được", post.buy(water, _player) != "" and _missions.credit == 1)
	_missions.credit = 100
	_check("đủ điểm thì mua được, trừ đúng giá", post.buy(water, _player) == "" and _missions.credit == 92
			and _player.inventory.total_of(load("res://resources/items/water_bottle.tres")) == 1)
	_missions.trust = 4
	_check("uy tín giảm giá", TradePrices.buy_price(load("res://resources/items/medkit.tres"), 1, 4) == 32)
	_missions.trust = 0


func _slot_of(id: StringName) -> int:
	var stock := _missions.post.stock
	for slot in stock.capacity:
		if stock.item_at(slot) and stock.item_at(slot).id == id:
			return slot
	return -1


func _test_panel() -> void:
	_player.set_physics_process(true)
	_player.global_position = _missions.post.to_global(Vector3(0, 0.05, 1.6))
	await _look_at(_missions.post.to_global(Vector3(0, 0.9, 0)))
	await _press_interact()
	_check("bấm E mở bảng trạm buôn", _panel.visible)
	var slot := _slot_of(&"canned_food")
	var before := _missions.credit
	await _click(_panel.goods_button(slot), MOUSE_BUTTON_LEFT)
	_check("bấm vào hàng thì mua", _missions.credit == before - 10)
	await _press_key(KEY_ESCAPE)
	_check("Esc đóng bảng", not _panel.visible)


func _test_fetch() -> void:
	_check("nhận việc tìm đồ", _missions.start(Missions.Kind.FETCH) and _missions.state == Missions.State.ACTIVE)
	_player.inventory.set_capacity(20)
	_player.inventory.take(_missions.wanted, 99)
	_check("thiếu đồ thì chưa lĩnh được", not _missions.claim(_player))
	_player.inventory.add(_missions.wanted, _missions.needed)
	var before := _missions.credit
	_check("đủ đồ thì lĩnh thưởng, đồ bị lấy đi", _missions.claim(_player) and _missions.credit == before + _missions.reward
			and _player.inventory.total_of(_missions.wanted) == 0 and _missions.trust == 1)


func _test_clear() -> void:
	_check("nhận việc dọn khu", _missions.start(Missions.Kind.CLEAR) and _missions.marker(_player).is_finite())
	_missions.on_zombie_died(_missions.target + Vector3(200, 0, 0))
	_check("hạ ở chỗ khác không tính", _missions.progress == 0)
	var zombie: Zombie = load("res://scenes/zombies/zombie.tscn").instantiate()
	zombie.position = _missions.target
	_room.add_child(zombie)
	(zombie.get_node("Damageable") as Damageable).apply_damage(9999.0, _player)
	_check("hạ zombie trong khu thì tính", _missions.progress == 1)
	zombie.free()
	for i in _missions.needed - 1:
		_missions.on_zombie_died(_missions.target)
	_check("đủ số thì về trạm", _missions.state == Missions.State.READY
			and _missions.marker(_player) == _missions.post.global_position and _missions.claim(_player))


func _test_rescue() -> void:
	_check("nhận việc cứu người", _missions.start(Missions.Kind.RESCUE))
	var stranded := _missions.stranded
	_check("có zombie vây quanh", stranded.guards_left() == Missions.RESCUE_GUARDS)
	stranded.get_node("Interactable").interact(_player)
	_check("còn zombie thì chưa cứu được", _missions.state == Missions.State.ACTIVE)
	for guard in stranded.guards:
		(guard.get_node("Damageable") as Damageable).apply_damage(9999.0, _player)
	stranded.get_node("Interactable").interact(_player)
	_check("hạ hết thì cứu được", _missions.state == Missions.State.READY and _missions.claim(_player))
	await _frames(ceili(Stranded.LEAVE_SECONDS * 60.0) + 10)
	_check("người được cứu rời đi", not is_instance_valid(stranded))


func _test_abandon() -> void:
	(_room.get_node("WorldClock") as WorldClock).hour_passed.emit(1, 9)
	_check("9 giờ radio giao việc", _missions.state == Missions.State.ACTIVE)
	_missions.abandon()
	_check("bỏ việc được", _missions.state == Missions.State.NONE and _missions.summary(_player) == "")
