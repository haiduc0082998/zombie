extends "res://tests/test_case.gd"
## Súng lục, bia tập bắn và rương kho. Cách chạy: xem README.md.

const AMMO: ItemData = preload("res://resources/items/ammo_9mm.tres")
const WATER: ItemData = preload("res://resources/items/water_bottle.tres")
const PISTOL: WeaponData = preload("res://resources/items/pistol.tres")


func _run() -> void:
	var weapon := _player.weapon
	var bag := _player.inventory

	_player.position = Vector3(-2.6, 0.05, -0.6)
	for item_name: String in ["PistolOnTable", "AmmoOnTable"]:
		await _look_at(_room.get_node(item_name).global_position + Vector3.UP * 0.01)
		await _press_interact()
	_check("nhặt đạn vào túi", bag.total_of(AMMO) == 24)
	_check("nhặt súng thì cầm luôn", weapon.equipped != null
			and weapon.equipped == _player.equipment.item_in(Equipment.Slot.SIDEARM))
	await _press_key(KEY_3)
	_check("phím 3 cất súng lục", weapon.equipped == null)
	await _press_key(KEY_3)
	_check("phím 3 rút súng lục", weapon.equipped != null)
	_check("súng trống không bắn được", not weapon.try_fire())
	await _press_key(KEY_R)
	_check("đang nạp thì không bắn được", weapon.is_reloading and not weapon.try_fire())
	await _frames(100)
	_check("nạp 12 viên từ túi", weapon.equipped.rounds_loaded == 12 and bag.total_of(AMMO) == 12)
	_check("HUD hiện số đạn", _player.get_node("HUD/Ammo").text == "12 / 12")
	_check("khẩu khác không dùng chung băng đạn", PISTOL.rounds_loaded == 0)

	# Ngắm bắn bia gần qua khoảng trống bên ngoài cửa.
	var target: Node3D = _room.get_node("TargetNear")
	_player.position = Vector3(0.0, 0.0, -5.0)
	Input.action_press("aim")
	await _look_at(target.global_position + Vector3.UP * 1.25)
	_check("giữ chuột phải để ngắm", weapon.is_aiming)
	var pitch: float = _player.get_node("Camera").rotation.x
	_check("bắn một phát", weapon.try_fire() and weapon.equipped.rounds_loaded == 11)
	_check("súng giật lên", _player.get_node("Camera").rotation.x > pitch)
	_check("có giãn cách giữa hai phát", not weapon.try_fire())
	_check("một phát chưa hạ bia", not target.is_down)
	await _frames(15)
	await _look_at(target.global_position + Vector3.UP * 1.25)
	weapon.try_fire()
	_check("hai phát hạ bia", target.is_down)
	Input.action_release("aim")
	await _frames(260)
	_check("bia tự dựng lại", not target.is_down and absf(target.rotation.x) < 0.01)

	# Tường chặn đạn.
	_player.position = Vector3(3.0, 0.0, 0.0)
	await _look_at(target.global_position + Vector3.UP * 1.25)
	for i in 3:
		weapon.try_fire()
		await _frames(15)
		await _look_at(target.global_position + Vector3.UP * 1.25)
	_check("tường chặn đạn", not target.is_down and weapon.equipped.rounds_loaded == 7)

	await _test_storage()


func _test_storage() -> void:
	var weapon := _player.weapon
	var bag := _player.inventory
	var panel: InventoryPanel = _player.get_node("HUD/InventoryPanel")
	var crate: Node3D = _room.get_node("StorageCrate")
	var storage: Inventory = crate.get_node("Inventory")
	_player.position = Vector3(-2.2, 0.0, 2.2)
	await _look_at(crate.global_position + Vector3.UP * 0.5)
	await _press_interact()
	var grid: InventoryGrid = panel.get_node("%StorageGrid")
	_check("mở rương hiện lưới kho", panel.visible and grid.is_visible_in_tree() and grid.get_child_count() == 108)

	var stored := storage.total_of(AMMO)
	await _click(grid.get_child(0), MOUSE_BUTTON_LEFT)
	_check("chuột trái lấy cả chồng", bag.total_of(AMMO) == 42 and storage.total_of(AMMO) == stored - 30)
	await _click(grid.get_child(2), MOUSE_BUTTON_RIGHT)
	_check("chuột phải lấy một món", bag.total_of(WATER) == 1 and storage.total_of(WATER) == 2)

	var gun := weapon.equipped
	await _click((panel.get_node("%EquipmentView") as EquipmentView).slot_view(Equipment.Slot.SIDEARM), MOUSE_BUTTON_LEFT)
	_check("cất súng vào kho thì rời tay", weapon.equipped == null and storage.total_of(gun) == 1)
	await _click(grid.get_child(0), MOUSE_BUTTON_LEFT)
	_check("lấy lại súng còn nguyên đạn trong băng", bag.total_of(gun) == 1 and gun.rounds_loaded == 7)

	bag.add(WATER, 99)
	storage.add(AMMO, 5)
	var before := storage.total_of(WATER)
	await _click(grid.get_child(2), MOUSE_BUTTON_LEFT)
	_check("túi đầy thì đồ ở lại kho", storage.total_of(WATER) == before)
	await _press_key(KEY_TAB)
	await _press_key(KEY_TAB)
	_check("Tab chỉ mở túi", panel.visible and not grid.is_visible_in_tree())
