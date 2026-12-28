extends "res://tests/test_case.gd"
## Lưu rồi tải: thế giới phải y như lúc lưu. Dựng lại cả thành phố một lần nữa từ file. Cách chạy: xem README.md.


func _scene_path() -> String:
	return "res://scenes/city/city.tscn"


func _map_seed() -> int:
	return 777


func _item(id: String) -> ItemData:
	return (load("res://resources/items/%s.tres" % id) as ItemData).make_instance()


func _calm() -> void:
	(_room.get_node("ZombieSpawner") as ZombieSpawner).set_physics_process(false)
	_room.get_node("WorldClock").set_process(false)
	_room.get_node("Missions").set_physics_process(false)
	for group: String in [Zombie.GROUP, Raider.GROUP]:
		for body in get_nodes_in_group(group):
			body.set_physics_process(false)


func _find(kind: String) -> Node:
	for node in _room.get_node("Chunks").find_children("*", kind, true, false):
		if node.has_method("save_state"):
			return node
	return null


func _run() -> void:
	_calm()
	var save: SaveGame = get_first_node_in_group(SaveGame.GROUP)
	_check("chưa có bản lưu", not SaveGame.has_save())
	var chunks := _room.get_node("Chunks")

	# Người chơi.
	var gun := _item("m4a1") as WeaponData
	gun.attach(_item("red_dot"))
	gun.attach(_item("extended_mag"))
	gun.make_endless()
	_player.pick_up(gun, 1)
	_player.weapon.holster()
	_player.weapon.toggle(gun)
	_player._set_equipped(Equipment.Slot.BACKPACK, _item("backpack"))
	_player.inventory.add(_item("infinite_bread"))
	_player.inventory.add(_item("grenade_frag"), 3)
	var spare := _item("ak103") as WeaponData
	spare.rounds_loaded = 17
	_player.inventory.add(spare)
	_player.stats.hunger = 33.0
	_player.stats.energy_left = 50.0
	_player.rotation.y = 1.2
	var place := _player.global_position

	# Thế giới quanh người chơi.
	var paths := {}
	var door: Node3D
	for node: Node3D in get_nodes_in_group("doors"):
		if chunks.is_ancestor_of(node) and not node.is_jammed:
			door = node
			break
	door.get_node("Interactable").interact(_player)
	var box: Node
	for node in chunks.find_children("*", "StaticBody3D", true, false):
		if "is_searched" in node:
			box = node
			break
	box.is_searched = true
	box.get_node("Inventory").add(_item("soda"), 2)
	var walls: BreakableWalls = chunks.find_children("*", "BreakableWalls", true, false)[0]
	for time in 8:
		walls.get_node("Damageable").apply_damage_at(walls.to_global(walls.data.centers[0]), 0.0, _player, 900.0, true)
	var safe: CodeSafe = chunks.find_children("*", "CodeSafe", true, false)[0]
	safe.try_code("05112012")
	await _frames(100)
	var broken := walls.broken_count()
	for entry: Array in [["door", door], ["box", box], ["walls", walls], ["safe", safe]]:
		paths[entry[0]] = chunks.get_path_to(entry[1])
	var pickups := save._pack_pickups().size()

	# Công trình, cộng đồng, nhiệm vụ, giờ giấc, căn cứ.
	var bed: BuildingData = load("res://resources/buildings/bed.tres")
	var crate: BuildingData = load("res://resources/buildings/storage_crate.tres")
	for data: BuildingData in [bed, bed, crate]:
		var building: Node3D = data.scene.instantiate()
		building.get_node("BuildingPiece").data = data
		building.position = place + Vector3(3, 0, 0)
		_room.add_child(building)
		if data == crate:
			building.get_node("Inventory").add(_item("wood"), 7)
	var people: Array[Survivor] = []
	for title: String in ["An", "Bình"]:
		var person: Survivor = load("res://scenes/npcs/survivor.tscn").instantiate()
		person.display_name = title
		person.skill = Survivor.Job.SCRAP
		person.position = place + Vector3(0, 0, 1)
		_room.add_child(person)
		person.add_to_group(Community.MEMBERS)
		person.set_job(Survivor.Job.WOOD)
		person.morale = 71.0
		people.append(person)
	people[0].change_bond(people[1], 25.0)
	var missions: Missions = get_first_node_in_group(Missions.GROUP)
	missions.credit = 123
	missions._add_post(place + Vector3(8, 0, 0), 0.5)
	missions.start(Missions.Kind.FETCH)
	var stock := missions.post.stock.pack()
	var clock: WorldClock = get_first_node_in_group(WorldClock.GROUP)
	clock.day = 4
	clock.hour = 15.5
	clock.set_weather(WorldClock.Weather.RAIN)
	var base: MilitaryBase = get_first_node_in_group(MilitaryBase.GROUP)
	base.bosses[1].get_node("Damageable").apply_damage(9999.0, _player)
	base.bosses[0].health = 1500.0
	var tech: TechCrate = get_nodes_in_group(TechCrate.GROUP)[0]
	var tech_items := tech._inventory.pack()
	var tech_place := tech.global_position
	var opened := TechCrate.drop(_room, [["medkit", 1]], place + Vector3(-3, 0, 0), Vector3.INF)
	opened.is_searched = true
	opened._inventory.unpack([[0, "medkit", 1]])
	base.jeeps[0].global_position += Vector3(2, 0, 0)
	base.jeeps[0].fuel = 12.0
	base._open_bunker()
	base.is_player_inside = false
	base._show_bunker(false)
	base.commandos()[3].free()
	var jeep_place := base.jeeps[0].global_position
	pickups = save._pack_pickups().size()

	await _press_key(KEY_F5)
	_check("F5 lưu được", SaveGame.has_save())
	_check("lưu hai lần liền thì cùng nội dung", _strip(SaveGame.read(SaveGame.MANUAL)) == _strip(save.capture()))
	var size := FileAccess.get_file_as_bytes(SaveGame.path_of(SaveGame.MANUAL)).size()
	_check("file lưu gọn (%d KB)" % (size / 1024), size < 600000)

	# Dựng lại từ file như khi bấm Tải.
	var data := SaveGame.read_latest()
	_room.free()
	await process_frame
	SaveGame.pending = data
	_room = load(_scene_path()).instantiate()
	root.add_child(_room)
	_player = _room.get_node("Player")
	_calm()
	_player.grapple.immune_left = INF
	await _frames(40)
	chunks = _room.get_node("Chunks")
	base = get_first_node_in_group(MilitaryBase.GROUP)
	missions = get_first_node_in_group(Missions.GROUP)
	clock = get_first_node_in_group(WorldClock.GROUP)

	_check("đúng bản đồ", (_room as City).map_seed == 777)
	_check("đứng đúng chỗ, đúng hướng", _player.global_position.distance_to(place) < 0.3 and absf(angle_difference(_player.rotation.y, 1.2)) < 0.01)
	var held := _player.weapon.equipped
	_check("cầm lại M4A1 vô hạn đạn với hai phụ kiện", held != null and held.id == &"m4a1" and held.infinite_ammo and held.attachments.size() == 2 and held.display_name.count("vô hạn") == 1)
	var rifle: WeaponData
	for slot in _player.inventory.capacity:
		if _player.inventory.item_at(slot) is WeaponData:
			rifle = _player.inventory.item_at(slot)
	_check("túi đồ và số đạn trong súng dự phòng", _player.inventory.total_of(_item("grenade_frag")) == 3 and _player.inventory.total_of(_item("infinite_bread")) == 1
			and (rifle != null and rifle.rounds_loaded == 17 or _player.equipment.guns().any(func(one: WeaponData) -> bool: return one.rounds_loaded == 17)))
	_check("ba lô và chỉ số", _player.equipment.item_in(Equipment.Slot.BACKPACK) != null and absf(_player.stats.hunger - 33.0) < 2.0 and _player.stats.is_energized())
	_check("giờ, ngày, thời tiết", clock.day == 4 and absf(clock.hour - 15.5) < 0.1 and clock.weather == WorldClock.Weather.RAIN)
	_check("cửa đã mở vẫn mở", chunks.get_node(paths["door"]).is_open)
	box = chunks.get_node(paths["box"])
	_check("tủ đã lục vẫn còn hai lon nước ngọt", box.is_searched and box.get_node("Inventory").total_of(_item("soda")) == 2)
	_check("tường đã phá vẫn thủng (%d mảng)" % broken, broken > 0 and (chunks.get_node(paths["walls"]) as BreakableWalls).broken_count() == broken)
	safe = chunks.get_node(paths["safe"])
	_check("két vẫn mở, không sinh thêm súng", safe.is_open and safe.find_children("*", "Pickup", true, false).is_empty())
	save = get_first_node_in_group(SaveGame.GROUP)
	_check("đồ nằm ngoài đất còn đủ (%d món)" % pickups, pickups >= 6 and save._pack_pickups().size() == pickups)
	var pieces := get_nodes_in_group(BuildingPiece.GROUP).filter(func(piece: BuildingPiece) -> bool: return piece.data != null)
	_check("công trình còn, rương còn gỗ", pieces.size() == 3 and pieces.any(func(piece: BuildingPiece) -> bool:
		return piece.data.id == &"storage_crate" and piece.get_parent().get_node("Inventory").total_of(_item("wood")) >= 7))
	var members := Community.members(self)
	_check("hai thành viên, mỗi người một giường, vẫn quý nhau", members.size() == 2 and members[0].bed != null and members[1].bed != null and members[0].bed != members[1].bed
			and members[0].display_name == "An" and members[0].job == Survivor.Job.WOOD and members[0].bond_with(members[1]) > 20.0)
	_check("điểm đổi, nhiệm vụ, hàng của trạm buôn", missions.credit == 123 and missions.state == Missions.State.ACTIVE and missions.post != null and missions.post.stock.pack() == stock)
	_check("BTR vẫn là xác, T-90A còn 1500 máu", base.bosses[1].is_wrecked and not base.bosses[0].is_wrecked and base.bosses[0].health == 1500.0 and base.bosses_left() == 2)
	var crates := get_nodes_in_group(TechCrate.GROUP)
	_check("hai hòm kỹ thuật ở đúng chỗ, đúng đồ, đúng súng đã lắp phụ kiện", crates.size() == 2 and crates[0].global_position.distance_to(tech_place) < 0.1 and crates[0]._inventory.pack() == tech_items)
	_check("hòm chưa mở còn khói, hòm đã mở thì không", not crates[0].is_searched and crates[0]._smoke.emitting and crates[1].is_searched and not crates[1]._smoke.emitting and crates[1]._inventory.pack().size() == 1)
	_check("xe jeep ở chỗ đã đỗ, đúng xăng", base.jeeps[0].global_position.distance_to(jeep_place) < 0.5 and base.jeeps[0].fuel == 12.0)
	_check("đặc công đã hạ không sống lại", base.was_entered and base.commandos().size() == 8)

	await _test_menu()
	_test_broken_file()
	_clean()


# Giờ lưu thì khác, và người chơi vẫn đói, khát dần giữa hai lần.
func _strip(data: Dictionary) -> String:
	var copy := data.duplicate()
	for key: String in ["saved_at", "player", "members", "pickups"]:
		copy.erase(key)
	return var_to_str(copy)


func _test_menu() -> void:
	var menu: GameMenu = _player.get_node("HUD/GameMenu")
	await _press_key(KEY_ESCAPE)
	_check("Esc mở bảng tạm dừng, thế giới đứng yên", menu.visible and paused)
	menu._on_new_game()
	_check("chơi mới phải bấm hai lần", menu.visible and paused)
	await _press_key(KEY_ESCAPE)
	_check("Esc lần nữa chơi tiếp", not menu.visible and not paused)
	var save: SaveGame = get_first_node_in_group(SaveGame.GROUP)
	save.on_hour_passed(5, 6)
	_check("6 giờ sáng tự lưu", not SaveGame.read(SaveGame.AUTO).is_empty() and SaveGame.read_latest() == SaveGame.read(SaveGame.AUTO))


func _test_broken_file() -> void:
	var save: SaveGame = get_first_node_in_group(SaveGame.GROUP)
	save.write(SaveGame.MANUAL)
	var file := FileAccess.open(SaveGame.path_of(SaveGame.MANUAL), FileAccess.WRITE)
	file.store_string("hỏng rồi, không đọc được đâu")
	file.close()
	_check("file hỏng thì dùng bản dự phòng", not SaveGame.read(SaveGame.MANUAL).is_empty())


func _clean() -> void:
	for name in DirAccess.get_files_at(SaveGame.folder):
		DirAccess.remove_absolute(SaveGame.folder + "/" + name)
	DirAccess.remove_absolute(SaveGame.folder)
