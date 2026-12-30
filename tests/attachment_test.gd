extends "res://tests/test_case.gd"
## Phụ kiện súng, súng có tên riêng và đạn riêng, súng vô hạn đạn. Cách chạy: xem README.md.

## Mỗi khẩu dùng một loại đạn không khẩu nào khác dùng.
const NAMED_GUNS: Dictionary[String, String] = {"m4a1": "ammo_556", "awm": "ammo_338", "m700": "ammo_308", "m82": "ammo_50bmg", "p90": "ammo_57"}


func _run() -> void:
	_test_ammo()
	await _test_attach_from_bag()
	await _test_scope()
	await _test_magazine()
	await _test_named_guns()
	await _test_infinite()
	await _test_laser()


func _test_ammo() -> void:
	var users: Dictionary[StringName, PackedStringArray] = {}
	for file in ResourceLoader.list_directory("res://resources/items"):
		var gun := load("res://resources/items/" + file) as WeaponData
		if gun and gun.ammo:
			if not users.has(gun.ammo.id):
				users[gun.ammo.id] = PackedStringArray()
			users[gun.ammo.id].append(gun.id)
	_check("mỗi súng có tên dùng đạn riêng", NAMED_GUNS.keys().all(func(id: String) -> bool:
		return users.get(StringName(NAMED_GUNS[id]), PackedStringArray()) == PackedStringArray([id])))


func _test_attach_from_bag() -> void:
	var bag := _player.inventory
	_player.pick_up(_item("red_dot"), 1)
	_player.use_slot(0)
	_check("chưa có súng thì phụ kiện vẫn ở trong túi", bag.total_of(_item("red_dot")) == 1)
	bag.take(_item("red_dot"), 1)

	_player.pick_up(_item("m4a1"), 1)
	var gun := _player.weapon.equipped
	var bare := gun.mesh
	var recoil := gun.recoil()
	for id: String in ["scope_4x", "suppressor", "vertical_grip", "extended_mag"]:
		_player.pick_up(_item(id), 1)
		_player.use_slot(0)
	_check("M4A1 gắn đủ bốn món", gun.attachments.size() == 4 and bag.is_empty())
	_check("hình súng đổi theo và chỉ tốn một lượt vẽ", gun.mesh != bare and gun.mesh.get_surface_count() == 1
			and gun.mesh.get_aabb().size.z > bare.get_aabb().size.z and _player.weapon.get_node("Hold/Model").mesh == gun.mesh)
	_check("giật ít hơn, tiếng nhỏ hơn, băng 45 viên", gun.recoil() < recoil and gun.noise() < 15.0 and gun.capacity() == 45)
	_check("khẩu khác cùng loại không bị ảnh hưởng", (load("res://resources/items/m4a1.tres") as WeaponData).attachments.is_empty())
	var copy: WeaponData = gun.make_instance()
	copy.detach(AttachmentData.Slot.MUZZLE)
	_check("bản sao có bộ phụ kiện riêng", gun.attachments.size() == 4 and copy.attachments.size() == 3)

	_player.pick_up(_item("red_dot"), 1)
	_player.use_slot(0)
	_check("gắn món mới thì món cũ về túi", gun.attachments[AttachmentData.Slot.OPTIC].id == &"red_dot" and bag.total_of(_item("scope_4x")) == 1)
	_player.use_slot(0)
	_check("đổi lại ống ngắm 4x", gun.attachments[AttachmentData.Slot.OPTIC].id == &"scope_4x" and bag.total_of(_item("red_dot")) == 1)
	bag.take(_item("red_dot"), 1)

	await _press_key(KEY_TAB)
	var view: AttachmentView = _player.get_node("HUD/InventoryPanel").get_node("%AttachmentView")
	await _frames(3)
	await _click(view.slot_view(AttachmentData.Slot.MUZZLE), MOUSE_BUTTON_LEFT)
	_check("bấm ô phụ kiện thì tháo về túi", not gun.attachments.has(AttachmentData.Slot.MUZZLE) and bag.total_of(_item("suppressor")) == 1)
	var panel: Control = _player.get_node("HUD/InventoryPanel/Center/Panel")
	_check("bảng đồ vẫn nằm gọn trong màn hình", root.get_visible_rect().encloses(panel.get_global_rect()))
	await _press_key(KEY_TAB)
	bag.take(_item("suppressor"), 1)


func _test_scope() -> void:
	var weapon := _player.weapon
	var camera: Camera3D = _player.get_node("Camera")
	Input.action_press("aim")
	await _frames(60)
	_check("ngắm qua ống 4x: phóng to, hiện vòng kính, giấu súng", weapon.is_scoped and absf(camera.fov - 21.0) < 1.0
			and _player.get_node("HUD/Scope").visible and not weapon.get_node("Hold").visible)
	Input.action_release("aim")
	await _frames(40)
	_check("thả ra thì trở lại bình thường", not weapon.is_scoped and not _player.get_node("HUD/Scope").visible and camera.fov > 70.0
			and _player.get_node("HUD/Crosshair").visible)


func _test_magazine() -> void:
	var gun := _player.weapon.equipped
	_player.inventory.add(gun.ammo, 50)
	_player.weapon.start_reload()
	await _frames(150)
	_check("nạp đầy băng mở rộng", gun.rounds_loaded == 45 and _player.inventory.total_of(gun.ammo) == 5)
	_player.detach(gun, AttachmentData.Slot.MAGAZINE)
	_check("tháo băng mở rộng thì đạn thừa về túi", gun.rounds_loaded == 30 and _player.inventory.total_of(gun.ammo) == 20)
	_player.inventory.take(gun.ammo, 99)
	_player.inventory.take(_item("extended_mag"), 1)


func _test_named_guns() -> void:
	var broken: PackedStringArray = []
	for id in NAMED_GUNS:
		var gun := _item(id) as WeaponData
		_player.weapon.holster()
		_player.equipment.put(Equipment.Slot.PRIMARY_1, gun)
		_player.weapon.toggle(gun)
		_player.inventory.add(gun.ammo, 3)
		_player.weapon.start_reload()
		await _frames(ceili(gun.reload_time * 60.0) + 5)
		if gun.rounds_loaded != 3 or not _player.weapon.try_fire() or not gun.can_attach(_item("scope_4x")):
			broken.append(id)
		_player.inventory.take(gun.ammo, 99)
	_check("M4A1, AWM, M700, M82, P90 đều bắn được và gắn được ống ngắm [%s]" % " ".join(broken), broken.is_empty())
	_check("dao không gắn được gì", (_item("knife") as WeaponData).accepts == 0)


func _test_infinite() -> void:
	var gun := _item("m4a1") as WeaponData
	gun.infinite_ammo = true
	_player.weapon.holster()
	_player.equipment.put(Equipment.Slot.PRIMARY_1, gun)
	_player.weapon.toggle(gun)
	var shots := 0
	for i in 600:
		shots += 1 if _player.weapon.try_fire() else 0
		await physics_frame
	_check("súng vô hạn bắn %d phát không cần nạp" % shots, shots > 80 and gun.rounds_loaded == 0)
	_check("HUD hiện dấu vô hạn", _player.get_node("HUD/Ammo").text == "∞" and ThemeDB.fallback_font.has_char("∞".unicode_at(0)))


func _test_laser() -> void:
	var beam: LaserBeam = _player.weapon._laser
	_player.weapon.holster()
	await _frames(3)
	_check("cất súng thì không có tia laser", not beam.visible)
	var gun := _item("akm") as WeaponData
	gun.make_endless()
	_player.equipment.put(Equipment.Slot.PRIMARY_1, gun)
	_player.weapon.toggle(gun)
	await _look_at(_player.global_position + Vector3(0.0, 0.0, -2.0))
	var camera: Camera3D = _player.get_node("Camera")
	var to_dot := beam._dot.global_position - camera.global_position
	_check("cầm AKM thì tia chiếu đúng giữa màn hình", beam.visible and beam._dot.visible
			and (-camera.global_basis.z).angle_to(to_dot) < 0.01)
	var other := _item("m4a1") as WeaponData
	_check("M4A1 trần không có laser", not other.shows_laser())
	other.attach(_item("laser_sight"))
	_check("gắn đèn laser rời thì cũng có tia", other.shows_laser())


func _item(id: String) -> ItemData:
	return (load("res://resources/items/%s.tres" % id) as ItemData).make_instance()
