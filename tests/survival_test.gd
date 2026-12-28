extends "res://tests/test_case.gd"
## Giai đoạn 2: chỉ số, túi đồ, nhặt, dùng và bỏ vật phẩm. Cách chạy: xem README.md.

const WATER: ItemData = preload("res://resources/items/water_bottle.tres")
const CANNED: ItemData = preload("res://resources/items/canned_food.tres")
const CRACKERS: ItemData = preload("res://resources/items/crackers.tres")


func _run() -> void:
	await _test_low_health()
	_test_inventory()
	_test_stats()
	_test_stamina()
	await _test_pickup()
	await _test_panel()
	await _test_drop()
	await _test_death()


func _test_inventory() -> void:
	var bag := Inventory.new()
	bag.capacity = 2
	root.add_child(bag)
	_check("chồng đầy tràn sang ô mới", bag.add(WATER, 4) == 0 and bag.count_at(0) == 3 and bag.count_at(1) == 1)
	_check("túi đầy trả lại phần dư", bag.add(WATER, 5) == 3 and bag.total_of(WATER) == 6)
	_check("túi đầy không nhận loại khác", bag.add(CANNED) == 1)
	bag.remove_at(0, 3)
	_check("ô hết đồ thì trống", bag.item_at(0) == null and bag.add(CANNED) == 0)
	bag.free()


func _test_stats() -> void:
	var stats := SurvivalStats.new()
	stats.advance(10.0)
	_check("đói và khát giảm dần", stats.hunger < 70.0 and stats.thirst < 60.0)
	stats.health = 50.0
	stats.advance(1.0)
	_check("no đủ thì hồi máu", stats.health > 50.0)
	stats.thirst = 0.0
	_check("khát làm đi chậm", is_equal_approx(stats.speed_multiplier(), 0.6))
	var before := stats.health
	stats.advance(1.0)
	_check("cạn nước thì mất máu", stats.health < before)
	stats.hunger = 50.0
	stats.thirst = 50.0
	stats.consume(CRACKERS)
	_check("bánh quy: no hơn, khát hơn", stats.hunger == 70.0 and stats.thirst == 42.0)
	stats.thirst = 100.0
	_check("không phí nước khi đã đủ", not stats.consume(WATER))
	stats.free()


func _test_stamina() -> void:
	var stats := SurvivalStats.new()
	stats.is_sprinting = true
	stats.advance(3.0)
	_check("chạy tốn thể lực", stats.stamina < 70.0)
	stats.advance(20.0)
	_check("cạn thể lực thì không chạy được", stats.stamina == 0.0 and not stats.can_sprint())
	stats.is_sprinting = false
	stats.advance(1.0)
	_check("mới hồi chút ít vẫn chưa chạy được", stats.stamina > 0.0 and not stats.can_sprint())
	stats.advance(3.0)
	_check("nghỉ đủ thì chạy lại được", stats.can_sprint())
	_check("thiếu sức thì không trừ", not stats.spend_stamina(99.0) and stats.stamina > 0.0)
	stats.free()


func _test_pickup() -> void:
	_player.position = Vector3(-2.6, 0.05, -0.6)
	var water: Node3D = _room.get_node("WaterOnTable")
	await _look_at(water.global_position + Vector3.UP * 0.1)
	_check("HUD nhắc nhặt", _player.get_node("HUD/Prompt").text == "[E] Nhặt Nước đóng chai")
	await _press_interact()
	_check("nhặt nước trên bàn", not is_instance_valid(water) and _player.inventory.total_of(WATER) == 1)

	var drawer: Node3D = _room.get_node("Cabinet/DrawerTop")
	var inside: Node3D = drawer.get_node("WaterInDrawer")
	_player.position = Vector3(2.5, 0.05, -0.5)
	await _look_at(drawer.global_position)
	_check("ngăn kéo đóng che đồ bên trong", _player.get_node("HUD/Prompt").text == "[E] Mở ngăn kéo")
	await _press_interact()
	await _look_at(inside.global_position + Vector3.UP * 0.1)
	await _press_interact()
	_check("nhặt nước trong ngăn kéo", _player.inventory.total_of(WATER) == 3)
	var canned: Node3D = drawer.get_node("CannedInDrawer")
	await _look_at(canned.global_position + Vector3.UP * 0.06)
	await _press_interact()
	_check("nhặt đồ hộp trong ngăn kéo", _player.inventory.total_of(CANNED) == 1)
	await _look_at(drawer.get_node("Handle").global_position)
	await _press_interact()
	var lower: Node3D = _room.get_node("Cabinet/DrawerBottom")
	await _look_at(lower.get_node("Handle").global_position)
	await _press_interact()
	await _look_at(lower.get_node("CrackersInDrawer").global_position + Vector3.UP * 0.03)
	await _press_interact()
	_check("nhặt bánh quy ở ngăn dưới", _player.inventory.total_of(CRACKERS) == 3)


func _test_panel() -> void:
	var panel: Control = _player.get_node("HUD/InventoryPanel")
	await _press_key(KEY_TAB)
	_check("Tab mở túi đồ", panel.visible)
	var start := _player.position
	await _hold("move_back", 30)
	_check("mở túi thì đứng yên", _player.position.distance_to(start) < 0.05)

	_player.stats.thirst = 40.0
	await _click_slot(0, MOUSE_BUTTON_LEFT)
	_check("chuột trái uống nước", _player.stats.thirst > 74.0 and _player.inventory.total_of(WATER) == 2)
	_player.stats.thirst = 100.0
	await _click_slot(0, MOUSE_BUTTON_LEFT)
	_check("đủ nước thì giữ lại chai", _player.inventory.total_of(WATER) == 2)
	await _press_key(KEY_TAB)
	_check("Tab đóng túi đồ", not panel.visible)


func _test_drop() -> void:
	_player.position = Vector3(0.0, 0.05, 1.0)
	_player.rotation.y = 0.0
	await _frames(5)
	await _press_key(KEY_TAB)
	await _click_slot(0, MOUSE_BUTTON_RIGHT)
	await _press_key(KEY_TAB)
	var dropped := _room.get_child(-1) as Pickup
	_check("chuột phải bỏ nước ra", dropped != null and _player.inventory.total_of(WATER) == 1)
	_check("đồ nằm trên sàn", dropped != null and absf(dropped.global_position.y) < 0.02)
	await _look_at(dropped.global_position + Vector3.UP * 0.1)
	await _press_interact()
	_check("nhặt lại được", _player.inventory.total_of(WATER) == 2)


func _test_death() -> void:
	_player.stats.hunger = 0.0
	_player.stats.thirst = 0.0
	_player.stats.health = 0.5
	await _frames(60)
	_check("cạn máu thì chết", _player.stats.is_dead and _player.get_node("HUD/DeathScreen").visible)
	await _press_key(KEY_TAB)
	_check("chết rồi không mở được túi", not _player.get_node("HUD/InventoryPanel").visible)
	current_scene = _room
	_player.get_node("HUD/DeathScreen/Center/Rows/Restart").pressed.emit()
	await _frames(10)
	var fresh: Player = current_scene.get_node("Player")
	_check("chơi lại từ đầu", not fresh.stats.is_dead and fresh.stats.health == 100.0)


func _click_slot(slot: int, button: MouseButton) -> void:
	await _click(_player.get_node("HUD/InventoryPanel").get_node("%Grid").get_child(slot), button)


func _test_low_health() -> void:
	var view: LowHealthView = _player.get_node("HUD/LowHealth")
	var stats := _player.stats
	stats.health = 26.0
	await _frames(40)
	_check("còn trên 25 máu thì màn hình bình thường", not view.visible)
	stats.health = 24.0
	await _frames(60)
	var light := view.strength
	_check("dưới 25 máu thì mờ đi", view.visible and light > 0.3)
	stats.health = 5.0
	await _frames(60)
	_check("càng ít máu càng mờ", view.strength > light + 0.2)
	stats.health = 100.0
	await _frames(90)
	_check("hồi máu thì rõ lại", not view.visible)
	var splash: HurtFlashView = _player.get_node("HUD/HurtFlash")
	_check("chưa trúng đòn thì không có máu văng", not splash.visible)
	stats.take_damage(10.0)
	await _frames(5)
	_check("trúng đòn thì máu văng lên màn hình", splash.visible)
	await _frames(90)
	_check("máu văng tan hết", not splash.visible)
	stats.health = 100.0
