extends "res://tests/test_case.gd"
## Bảng trang bị: vũ khí, đồ mặc, số ô túi và giáp. Cách chạy: xem README.md.

const WATER: ItemData = preload("res://resources/items/water_bottle.tres")


func _run() -> void:
	var bag := _player.inventory
	var gear := _player.equipment
	var weapon := _player.weapon
	var panel: InventoryPanel = _player.get_node("HUD/InventoryPanel")
	var view: EquipmentView = panel.get_node("%EquipmentView")
	_check("tay không chỉ có 5 ô túi quần", bag.capacity == 5)

	# Nhìn và nhặt từng món trên bàn trang bị.
	for entry: Array in [
		["Rifle", Vector3(2.3, 0, -1.3)], ["RifleAmmo", Vector3(2.0, 0, -1.3)], ["Knife", Vector3(2.4, 0, -1.3)],
		["Helmet", Vector3(2.9, 0, -1.3)], ["Armor", Vector3(3.3, 0, -1.3)], ["Rig", Vector3(1.4, 0, -1.4)],
		["Backpack", Vector3(2.5, 0, -0.6)],
	]:
		_player.position = entry[1]
		var item_node: Node3D = _room.get_node(entry[0] as String)
		await _look_at((item_node.get_node("Collision") as Node3D).global_position)
		await _press_key(KEY_E)
		_check("nhặt " + entry[0], not is_instance_valid(item_node))
	_check("mặc đủ đồ", gear.item_in(Equipment.Slot.HELMET) and gear.item_in(Equipment.Slot.ARMOR)
			and gear.item_in(Equipment.Slot.RIG) and gear.item_in(Equipment.Slot.BACKPACK))
	_check("áo chiến thuật và balo thêm ô", bag.capacity == 35)
	_check("cầm súng trường ngay khi nhặt", weapon.equipped == gear.item_in(Equipment.Slot.PRIMARY_1))

	_player.stats.health = 100.0
	_player.stats.take_damage(20.0)
	_check("mũ và giáp chặn 50% sát thương", absf(_player.stats.health - 90.0) < 0.5)

	await _test_weapons()
	_test_catalog()

	# Tháo và mặc lại qua giao diện.
	await _press_key(KEY_TAB)
	_check("đủ ba phần túi", panel.get_node("%Grid").get_child_count() == 5
			and panel.get_node("%RigGrid").get_child_count() == 10
			and panel.get_node("%BackpackGrid").get_child_count() == 20)
	await _click(view.slot_view(Equipment.Slot.HELMET), MOUSE_BUTTON_LEFT)
	_check("chuột trái tháo mũ vào túi", gear.item_in(Equipment.Slot.HELMET) == null and is_equal_approx(_player.stats.protection, 0.35))
	await _click(panel.get_node("%Grid").get_child(1), MOUSE_BUTTON_LEFT)
	_check("chuột trái đội lại mũ", gear.item_in(Equipment.Slot.HELMET) != null and bag.item_at(1) == null)

	await _click(view.slot_view(Equipment.Slot.BACKPACK), MOUSE_BUTTON_LEFT)
	_check("tháo balo thì mất ô", bag.capacity == 15 and gear.item_in(Equipment.Slot.BACKPACK) == null)
	await _click(panel.get_node("%Grid").get_child(1), MOUSE_BUTTON_LEFT)
	_check("đeo lại balo", bag.capacity == 35)

	bag.add(WATER, 3 * 30)
	await _click(view.slot_view(Equipment.Slot.BACKPACK), MOUSE_BUTTON_RIGHT)
	_check("balo đầy thì không tháo được", bag.capacity == 35 and bag.total_of(WATER) == 90)
	bag.take(WATER, 60)
	await _click(view.slot_view(Equipment.Slot.BACKPACK), MOUSE_BUTTON_RIGHT)
	_check("chuột phải bỏ balo ra sàn, đồ dồn lại", bag.capacity == 15 and bag.total_of(WATER) == 30
			and (_room.get_child(-1) as Pickup).item.kind == ItemData.Kind.BACKPACK)

	await _click(view.slot_view(Equipment.Slot.PRIMARY_1), MOUSE_BUTTON_RIGHT)
	_check("bỏ súng đang cầm thì rời tay", weapon.equipped == null)


# Mọi món mặc và cầm được: đủ thông tin, có chỉ số, và mỗi ô trang bị có từ hai lựa chọn trở lên.
func _test_catalog() -> void:
	var broken: PackedStringArray = []
	var choices: Dictionary[ItemData.Kind, int] = {}
	for file in ResourceLoader.list_directory("res://resources/items"):
		var item: ItemData = load("res://resources/items/" + file)
		if item.kind == ItemData.Kind.NORMAL:
			continue
		choices[item.kind] = choices.get(item.kind, 0) + 1
		var is_useful := item is WeaponData and ((item as WeaponData).is_melee or (item as WeaponData).ammo != null)
		if item is GearData:
			var piece := item as GearData
			is_useful = piece.protection > 0.0 or piece.extra_slots > 0 or piece.speed_bonus > 0.0 or piece.reload_bonus > 0.0
			# Chỉ món nằm trong CONTAINER_SLOTS mới thêm ô được.
			if piece.extra_slots > 0 and not Equipment.CONTAINER_SLOTS.any(func(slot: Equipment.Slot) -> bool: return Equipment.SLOT_KINDS[slot] == piece.kind):
				is_useful = false
		if not is_useful or item.mesh == null or item.id != StringName(file.get_basename()) or item.display_name.is_empty() or item.description.is_empty() or item.max_stack != 1:
			broken.append(file)
	_check("mọi trang bị đều đủ thông tin và có tác dụng [%s]" % " ".join(broken), broken.is_empty())
	_check("ô nào cũng có ít nhất hai lựa chọn %s" % [choices], choices.size() == 14 and choices.values().all(func(count: int) -> bool: return count >= 2))

	var outfit := Equipment.new()
	outfit.put(Equipment.Slot.ARMOR, load("res://resources/items/heavy_armor.tres"))
	outfit.put(Equipment.Slot.BACKPACK, load("res://resources/items/military_pack.tres"))
	_check("giáp nặng và balo lớn thì đi chậm lại", is_equal_approx(outfit.speed_bonus(), -0.18) and outfit.extra_slots() == 35)
	outfit.free()


func _test_weapons() -> void:
	var weapon := _player.weapon
	await _press_key(KEY_R)
	await _frames(150)
	_check("nạp 30 viên 7.62", weapon.equipped.rounds_loaded == 30)
	# Headless không khóa được chuột nên gọi thẳng phần bắn liên thanh.
	for i in 30:
		weapon.try_fire()
		await physics_frame
	_check("bắn liên thanh", weapon.equipped.rounds_loaded in [25, 26])

	await _press_key(KEY_2)
	_check("phím 2: ô trống thì giữ súng cũ", weapon.equipped != null)
	await _press_key(KEY_4)
	_check("phím 4 rút dao", weapon.equipped.is_melee)
	var target: Node3D = _room.get_node("TargetNear")
	_player.position = Vector3(0, 0, -6.5)
	await _look_at(target.global_position + Vector3.UP * 1.2)
	weapon.try_fire()
	await _frames(40)
	weapon.try_fire()
	_check("dao không với tới ở xa", not target.is_down)
	_player.position = Vector3(0, 0, -7.8)
	for i in 2:
		await _frames(40)
		await _look_at(target.global_position + Vector3.UP * 1.2)
		weapon.try_fire()
	_check("dao đâm ngã bia ở gần", target.is_down)
	await _press_key(KEY_1)
	_check("phím 1 về súng trường", weapon.equipped.automatic)
