extends "res://tests/test_case.gd"
## Giai đoạn 4: đặt, tháo dỡ công trình, vật liệu, điện và phá hoại. Cách chạy: xem README.md.

const WOOD: ItemData = preload("res://resources/items/wood.tres")
const SCRAP: ItemData = preload("res://resources/items/scrap.tres")
const GAS: ItemData = preload("res://resources/items/gas_can.tres")
const ZOMBIE := preload("res://scenes/zombies/zombie.tscn")

var _builder: Builder


func _run() -> void:
	_builder = _player.builder
	_player.pick_up((load("res://resources/items/backpack.tres") as ItemData).make_instance(), 1)
	await _test_menu()
	await _test_placement()
	await _test_demolish()
	await _test_storage()
	await _test_power()
	await _test_zombie_vs_fence()


func _test_menu() -> void:
	var menu: BuildMenu = _player.get_node("HUD/BuildMenu")
	_player.position = Vector3(12, 0, -10)
	await _press_key(KEY_B)
	var first: Button = menu.get_node("%List").get_child(0)
	_check("B mở bảng xây", menu.visible and menu.get_node("%List").get_child_count() == _builder.catalog.size())
	_check("thiếu vật liệu thì khóa nút", first.disabled)
	await _press_key(KEY_B)
	_check("B đóng bảng xây", not menu.visible)

	_player.position = Vector3(0, 0, 1)
	_check("tính cả vật liệu trong rương gần", BaseResources.total_of(_player, WOOD) == 40)
	await _press_key(KEY_B)
	first = menu.get_node("%List").get_child(0)
	await _click(first, MOUSE_BUTTON_LEFT)
	_check("chọn hàng rào thì vào chế độ xây", not menu.visible and _builder.current.id == &"fence")
	await _press_key(KEY_ESCAPE)
	_check("Esc thoát chế độ xây", _builder.current == null)


func _test_placement() -> void:
	_player.inventory.add(WOOD, 20)
	_player.inventory.add(SCRAP, 20)
	await _stand(Vector3(12, 0, -10))
	_builder.start(_data(&"fence"))
	await _frames(3)
	_check("chỗ trống thì đặt được", _builder.can_place and _builder.try_place())
	_check("trừ 4 gỗ", _player.inventory.total_of(WOOD) == 16)
	await _frames(3)
	_check("không đặt chồng lên nhau", not _builder.try_place() and _player.inventory.total_of(WOOD) == 16)

	var angle := (_builder.get_node("Ghost") as Node3D).global_rotation.y
	await _press_key(KEY_R)
	_check("R xoay công trình", absf(angle_difference(angle, (_builder.get_node("Ghost") as Node3D).global_rotation.y)) > 0.7)
	_builder.cancel()

	await _stand(Vector3(3, 0, 0.5))
	_player.rotation.y = -PI / 2.0
	_builder.start(_data(&"fence"))
	await _frames(3)
	_check("không đặt xuyên tường", not _builder.can_place)
	_builder.cancel()

	# Hai đoạn hàng rào nối thẳng, cạnh sát cạnh.
	await _stand(Vector3(14, 0, -10))
	_builder.start(_data(&"fence"))
	await _frames(3)
	_check("nối thẳng hàng rào", _builder.try_place())
	_builder.cancel()


func _test_demolish() -> void:
	await _stand(Vector3(12, 0, -10))
	var fence := _built("Fence")
	_player.position = fence.global_position + Vector3(0, 0, 1.3)
	await _look_at(fence.global_position + Vector3.UP)
	_check("HUD nhắc tháo dỡ", _player.get_node("HUD/Prompt").text == "[X] Tháo dỡ Hàng rào   [C] Dời hàng rào")
	var before := _player.inventory.total_of(WOOD)
	await _press_key(KEY_X)
	_check("X tháo dỡ, hoàn nửa vật liệu", not is_instance_valid(fence) and _player.inventory.total_of(WOOD) == before + 2)

	_player.position = Vector3(-2.2, 0, 2.2)
	var crate: Node3D = _room.get_node("StorageCrate")
	await _look_at(crate.global_position + Vector3.UP * 0.5)
	await _press_key(KEY_X)
	_check("đồ có sẵn không tháo được", is_instance_valid(crate))


func _test_storage() -> void:
	await _stand(Vector3(12, 0, -4))
	_player.inventory.add(WOOD, 20)
	_builder.start(_data(&"storage_crate"))
	await _frames(3)
	_check("đặt rương kho", _builder.try_place())
	_builder.cancel()
	await _frames(3)
	var crate: Node3D = _room.get_child(-1)
	var storage: Inventory = crate.get_node("Inventory")
	storage.add(GAS, 2)
	_builder.demolish(crate.get_node("BuildingPiece") as BuildingPiece)
	await _frames(3)
	_check("rương còn đồ thì không tháo", is_instance_valid(crate))
	var origin := crate.global_position
	Damageable.find_on(crate).apply_damage(999.0, _player)
	await _frames(3)
	var spilled := _room.get_child(-1) as Pickup
	_check("rương bị phá thì đồ rơi ra", not is_instance_valid(crate) and spilled and spilled.item == GAS
			and spilled.count == 2 and spilled.global_position.distance_to(origin) < 1.5)


func _test_power() -> void:
	_player.inventory.add(SCRAP, 20)
	_player.inventory.add(WOOD, 20)
	await _stand(Vector3(12, 0, 8))
	_builder.start(_data(&"generator"))
	await _frames(3)
	_check("đặt máy phát", _builder.try_place())
	await _stand(Vector3(16, 0, 8))
	_builder.start(_data(&"lamp"))
	await _frames(3)
	_check("đặt đèn", _builder.try_place())
	_builder.cancel()
	await _frames(40)
	var lamp: Node3D = _room.get_child(-1)
	var generator: PowerGenerator = _room.get_child(-2)
	var light: Light3D = lamp.get_node("Light")
	_check("chưa có điện thì đèn tắt", not light.visible)

	var button: Interactable = generator.get_node("Interactable")
	button.interact(_player)
	_check("không có xăng thì không chạy", not generator.is_running)
	_player.inventory.add(GAS, 1)
	var zombie: Zombie = ZOMBIE.instantiate()
	zombie.position = generator.position + Vector3(0, 0, 9)
	zombie.rotation.y = PI
	_room.add_child(zombie)
	button.interact(_player)
	await _frames(40)
	_check("đổ xăng thì chạy, đèn sáng", generator.is_running and light.visible and _player.inventory.total_of(GAS) == 0)
	_check("tiếng máy thu hút zombie", zombie.state != Zombie.State.WANDER)
	zombie.free()
	generator.fuel_seconds = 0.2
	await _frames(60)
	_check("hết xăng thì mất điện", not generator.is_running and not light.visible)


func _test_zombie_vs_fence() -> void:
	_player.inventory.add(WOOD, 20)
	await _stand(Vector3(12, 0, -14))
	_builder.start(_data(&"gate"))
	await _frames(3)
	_check("đặt cổng", _builder.try_place())
	_builder.cancel()
	var gate: Node3D = _room.get_child(-1)
	_player.position = gate.global_position + Vector3(0, 0, 1.4)
	_player.rotation.y = 0.0
	await _look_at((gate.get_node("Door/Panel") as Node3D).global_position)
	await _press_interact()
	_check("cổng mở được", gate.get_node("Door").is_open)

	# Zombie bị hàng rào chắn ngang đường thì phá nó.
	var fence: Node3D = (_data(&"fence").scene).instantiate()
	_room.add_child(fence)
	fence.global_position = Vector3(-10, 0, 2)
	_player.position = Vector3(-10, 0, 4)
	_player.stats.health = 100.0
	var zombie: Zombie = ZOMBIE.instantiate()
	zombie.position = Vector3(-10, 0, -1)
	zombie.rotation.y = PI
	_room.add_child(zombie)
	zombie.hear_noise(_player.position, 50.0)
	await _frames(200)
	var piece: BuildingPiece = fence.get_node("BuildingPiece")
	_check("hàng rào chặn zombie và bị đập", zombie.position.z < 2.0 and piece.health < 160.0)
	await _frames(700)
	_check("hàng rào bị phá sau một lúc", not is_instance_valid(fence))


func _stand(at: Vector3) -> void:
	_player.position = at
	_player.rotation.y = 0.0
	(_player.get_node("Camera") as Node3D).rotation.x = -0.6
	await _frames(5)


func _data(id: StringName) -> BuildingData:
	for data in _builder.catalog:
		if data.id == id:
			return data
	return null


func _built(prefix: String) -> Node3D:
	for child in _room.get_children():
		if child.name.begins_with(prefix):
			return child
	return null
