extends "res://tests/test_case.gd"
## Thành phố: khởi đầu, đồ lục được, đường đi và bộ thả zombie. Cách chạy: xem README.md.

const START := Vector3(7, 0, 8)
const CITY := Rect2i(-2, -2, 5, 5)

var _map: RID


func _scene_path() -> String:
	return "res://scenes/city/city.tscn"


func _run() -> void:
	# Các kiểm tra dưới đây xét cả thành phố nên mở hết các ô của nó.
	# chunk_test lo phần tải và cất ô, region_test lo các vùng ngoài thành phố.
	(_room.get_node("Chunks") as ChunkStreamer).load_everything(CITY)
	_map = _player.get_world_3d().navigation_map
	# Máy chủ đường đi nối các ô ở luồng phụ, theo giờ thật chứ không theo khung hình.
	var gate := Time.get_ticks_msec() + 20000
	# Dừng game trong lúc chờ để không ai rời chỗ.
	paused = true
	while not _is_connected() and Time.get_ticks_msec() < gate:
		await physics_frame
		OS.delay_msec(5)
	paused = false
	await _test_start()
	_test_jammed_doors()
	_test_places()
	_test_reachability()
	await _test_escape()
	await _test_loot()
	await _test_spawner()
	await _test_zombie_enters_house()


func _test_start() -> void:
	var gear := _player.equipment
	var carried := 0
	for slot: Equipment.Slot in Equipment.SLOT_KINDS:
		carried += 1 if gear.item_in(slot) else 0
	_check("chỉ có một con dao", carried == 1 and gear.item_in(Equipment.Slot.MELEE).id == &"knife"
			and _player.inventory.is_empty() and _player.weapon.equipped.is_melee)
	var pickups := _room.find_children("*", "Pickup", true, false)
	_check("chỉ có balo, áo và túi nằm sẵn, đều trong căn hộ", pickups.size() == 3
			and pickups.all(func(pickup: Node3D) -> bool: return pickup.global_position.distance_to(_player.global_position) < 4.0))

	var tower: Vector3 = _find("HomeTower").global_position
	var query := PhysicsRayQueryParameters3D.create(tower + Vector3(-7.0, 11.4, 3.2), tower + Vector3(7.0, 11.4, 3.2), 1)
	_check("căn hộ rộng suốt 14 m", _player.get_world_3d().direct_space_state.intersect_ray(query).is_empty())

	var start := _player.transform
	for id: String in ["Backpack", "LongSleeveShirt", "SlingBag"]:
		var pickup: Node3D = _find(id)
		_player.global_position = Vector3(pickup.global_position.x, tower.y + 9.65, tower.z + 2.7)
		await _look_at((pickup.get_node("Collision") as Node3D).global_position)
		await _press_key(KEY_E)
		_check("nhặt được " + id, not is_instance_valid(pickup))
	_check("mặc cả ba món, túi đeo chéo thêm 4 ô, balo 20 ô", gear.item_in(Equipment.Slot.SHIRT) != null
			and gear.extra_slots_in(Equipment.Slot.SLING) == 4 and gear.extra_slots_in(Equipment.Slot.BACKPACK) == 20
			and _player.inventory.capacity == 29)
	_check("áo dài tay giảm 5% sát thương", is_equal_approx(_player.stats.protection, 0.05))
	_check("bảng đồ hiện ô túi đeo chéo", _player.get_node("HUD/InventoryPanel").get_node("%SlingGrid").get_child_count() == 4)
	_player.transform = start
	await _frames(3)


func _test_places() -> void:
	var police: Node3D = _find("PoliceZombie")
	_check("bắt đầu trong căn hộ trên cao, cảnh sát zombie ở hành lang cùng tầng", _player.position.y > 9.0
			and absf(police.global_position.y - _player.global_position.y) < 0.3
			and police.global_position.distance_to(_player.global_position) < 8.0)
	var up := _path(START, _player.global_position)
	_check("có đường cầu thang từ phố lên tận căn hộ", not up.is_empty() and up[-1].distance_to(_player.global_position) < 0.8)
	var counts: Dictionary[String, int] = {}
	for child in _placed():
		var id := child.scene_file_path.get_file().get_basename().rstrip("_0123456789")
		counts[id] = counts.get(id, 0) + 1
	var missing: PackedStringArray = []
	for id: String in ["skyscraper", "bank", "gunshop", "grocery", "market", "police", "clinic", "school", "home_tower"]:
		if not counts.has(id):
			missing.append(id)
	_check("đủ các công trình, thiếu: [%s]" % " ".join(missing), missing.is_empty())
	_check("nhiều cao ốc (%d)" % counts["skyscraper"], counts["skyscraper"] >= 8)
	for id: String in ["tank", "bus"]:
		_check("có xác %s" % id, counts.get(id, 0) >= 2)
	_check("zombie lính canh xác xe tăng, máy bay và chốt quân sự (%d)" % counts.get("soldier_zombie", 0), counts.get("soldier_zombie", 0) >= 10)
	_check("mỗi ô đều có cỏ và đồ đường phố", (_room.get_node("Chunks") as ChunkStreamer).cells.filter(CITY.has_point).all(func(cell: Vector2i) -> bool:
		var chunk := (_room.get_node("Chunks") as ChunkStreamer).chunk_at(cell)
		return chunk.has_node("Grass") and chunk.has_node("Decor")))
	_check("phe cướp có mặt (%d người)" % get_nodes_in_group("raiders").size(), get_nodes_in_group("raiders").size() == 10)


# Trèo cửa sổ căn hộ ra ban công rồi buông xuống từng tầng tới đất.
func _test_escape() -> void:
	var tower: Node3D = _find("HomeTower")
	var start := _player.transform
	_player.global_position = tower.global_position + Vector3(4.4, 9.65, 5.75)
	_player.rotation.y = PI
	_player.stats.health = 100.0
	await _frames(10)
	Input.action_press("jump")
	await _frames(3)
	Input.action_release("jump")
	await _frames(80)
	var height := _player.position.y
	_check("trèo cửa sổ ra ban công tầng 4 (%.1f)" % height, absf(height - 9.6) < 0.2 and _player.position.z > tower.global_position.z + 6.6)
	var levels: Array[float] = [height]
	for angle: float in [PI / 2.0, -PI / 2.0, PI / 2.0]:
		_player.rotation.y = angle
		await _hold("move_forward", 60)
		await _frames(40)
		levels.append(_player.position.y)
	_check("buông xuống từng tầng: %s" % [levels.map(func(y: float) -> String: return "%.1f" % y)],
			absf(levels[1] - 6.4) < 0.2 and absf(levels[2] - 3.2) < 0.2 and levels[3] < 0.2)
	_check("xuống tới đất lành lặn", _player.stats.health > 99.0)
	_player.transform = start
	await _frames(5)


func _test_jammed_doors() -> void:
	var doors := get_nodes_in_group("doors")
	var jammed := doors.filter(func(door: Node) -> bool: return door.get("is_jammed")).size()
	_check("một vài cửa bị kẹt (%d trong %d)" % [jammed, doors.size()], jammed >= 3 and jammed < doors.size() / 2.0)


func _test_reachability() -> void:
	# Hầm trú ẩn và tầng thử nghiệm chỉ vào được bằng thang máy; đường đi trong đó do base_test và lab_test kiểm tra.
	var bunker := _room.find_child("Bunker", true, false)
	var lab := _room.find_child("TestLab", true, false)
	var containers := _containers().filter(func(body: Node3D) -> bool: return not bunker.is_ancestor_of(body) and not lab.is_ancestor_of(body))
	var stuck: PackedStringArray = []
	for container in containers:
		var best := INF
		for offset: Vector3 in [Vector3(0, 0, 1.1), Vector3(0, 0, -1.1), Vector3(1.5, 0, 0), Vector3(-1.5, 0, 0), Vector3(2.3, 0, 0), Vector3(-2.3, 0, 0)]:
			var goal: Vector3 = container.global_transform * offset
			var path := _path(START, goal)
			if not path.is_empty():
				best = minf(best, path[-1].distance_to(goal))
			if best <= 0.7:
				break
		if best > 0.7:
			stuck.append("%s/%s" % [container.get_parent().name, container.name])
	_check("đi được tới cả %d chỗ lục đồ %s" % [containers.size(), " ".join(stuck.slice(0, 12))], stuck.is_empty())

	var lost := 0
	for point in (_room.get_node("ZombieSpawner") as ZombieSpawner).points:
		if not CITY.has_point(ChunkStreamer.cell_of(point)):
			continue
		var path := _path(NavigationServer3D.map_get_closest_point(_map, point), START)
		if path.is_empty() or path[0].distance_to(point) > 2.0 or path[-1].distance_to(START) > 1.0:
			lost += 1
	_check("mọi điểm zombie đều tới được người chơi (%d lỗi)" % lost, lost == 0)


func _test_loot() -> void:
	var found: Dictionary[StringName, int] = {}
	var filled := 0
	var listed: Dictionary[StringName, bool] = {}
	for container in _containers():
		container.get_node("Interactable").interact(_player)
		var inventory: Inventory = container.get_node("Inventory")
		filled += 0 if inventory.is_empty() else 1
		for entry: LootEntry in (container.get("table") as LootTable).entries:
			listed[entry.item.id] = true
		for slot in inventory.capacity:
			if inventory.item_at(slot):
				var id := inventory.item_at(slot).id
				found[id] = found.get(id, 0) + inventory.count_at(slot)
	_player._set_inventory_open(false)
	_check("phần lớn tủ có đồ", filled > _containers().size() * 0.7)
	var missing: PackedStringArray = []
	for file in ResourceLoader.list_directory("res://resources/items"):
		if not listed.has(StringName(file.get_basename())):
			missing.append(file.get_basename())
	# Dao có sẵn lúc đầu; đồ vô hạn ở trong két; Javelin do xe tăng rơi ra; dao CO2 chỉ đặc công zombie có; nước thì tự múc.
	_check("mọi loại đồ khác đều tìm được ở đâu đó: [%s]" % " ".join(missing), missing == PackedStringArray([
			"akm", "ammo_javelin", "co2_knife", "infinite_bandage", "infinite_bread", "infinite_water", "javelin", "knife", "raw_water", "soil_sample"]))
	print("     ", found)

	var first: Node3D = _containers()[0]
	var before: int = first.get_node("Inventory").total_of(load("res://resources/items/water_bottle.tres"))
	first.get_node("Interactable").interact(_player)
	_player._set_inventory_open(false)
	_check("mở lại không sinh thêm đồ", first.get_node("Inventory").total_of(load("res://resources/items/water_bottle.tres")) == before)
	await _frames(2)


func _test_spawner() -> void:
	var spawner: ZombieSpawner = _room.get_node("ZombieSpawner")
	_player.stats.health = 100.0
	await _frames(900)
	_check("thả zombie quanh người chơi (%d con)" % spawner.alive_count(), spawner.alive_count() >= 5)
	_check("không vượt giới hạn", spawner.alive_count() <= spawner.max_alive)
	var victim: Zombie = spawner.get_child(0)
	_player.position = Vector3(-60, 0.05, 60)
	await _frames(60)
	_check("đi xa thì thu zombie lại", not is_instance_valid(victim) or victim.global_position.distance_to(_player.position) < 80.0)
	spawner.free()


func _test_zombie_enters_house() -> void:
	# Thả zombie ngoài đường, người chơi nấp trong nhà đóng cửa.
	var house: Node3D = null
	for child in _placed():
		if child.scene_file_path.contains("house_"):
			house = child
			break
	_player.position = house.global_transform * Vector3(-2.5, 0.05, 1.2)
	_player.stats.health = 100.0
	_player.stats.hunger = 100.0
	var zombie: Zombie = load("res://scenes/zombies/zombie.tscn").instantiate()
	zombie.position = house.global_transform * Vector3(-2.0, 0.05, 7.0)
	_room.add_child(zombie)
	await _frames(3)
	zombie.hear_noise(_player.position, 60.0)
	await _frames(1000)
	_check("zombie phá cửa vào nhà", house.get_node("Door").is_broken and _player.stats.health < 100.0)


## Mọi ô đều đi tới được từ chỗ bắt đầu.
func _is_connected() -> bool:
	for cell in (_room.get_node("Chunks") as ChunkStreamer).cells:
		if not CITY.has_point(cell):
			continue
		var corner := Vector3(cell.x * 34 + 14.8, 0.05, cell.y * 34 + 13.5)
		var path := _path(START, corner)
		if path.is_empty() or path[-1].distance_to(corner) > 0.8:
			return false
	return true


func _find(node_name: String) -> Node3D:
	return _room.find_child(node_name, true, false)


## Mọi thứ được đặt trong các ô.
func _placed() -> Array[Node]:
	var result: Array[Node] = []
	for chunk in _room.get_node("Chunks").get_children():
		result.append_array(chunk.get_children())
	return result


func _containers() -> Array[Node3D]:
	var result: Array[Node3D] = []
	for body: Node3D in _room.find_children("*", "StaticBody3D", true, false):
		if "is_searched" in body:
			result.append(body)
	return result


func _path(from: Vector3, to: Vector3) -> PackedVector3Array:
	return NavigationServer3D.map_get_path(_map, from, to, true)
