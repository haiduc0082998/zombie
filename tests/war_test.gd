extends "res://tests/test_case.gd"
## Đồ trong két, đồ ăn vặt, lựu đạn, bệ phóng, dao CO2, trực thăng địch và xe jeep. Cách chạy: xem README.md.

const ZOMBIE := preload("res://scenes/zombies/zombie.tscn")
const COMMANDO := preload("res://scenes/zombies/commando_zombie.tscn")
## Góc trống của phòng mẫu, trời ở trên đầu.
const SPOT := Vector3(-14, 0, 14)


func _run() -> void:
	_player.global_position = SPOT
	_player.rotation.y = 0.0
	(_player.get_node("Camera") as Camera3D).rotation.x = 0.0
	await _frames(10)
	_test_catalog()
	await _test_safe()
	await _test_food()
	await _test_grenades()
	_test_crates()
	await _test_launchers()
	await _test_gas_knife()
	await _test_helicopter()
	await _test_jeep()


func _item(id: String) -> ItemData:
	return (load("res://resources/items/%s.tres" % id) as ItemData).make_instance()


func _zombie(at: Vector3, scene := ZOMBIE) -> Zombie:
	var zombie: Zombie = scene.instantiate()
	zombie.position = at
	_room.add_child(zombie)
	return zombie


func _health(zombie: Zombie) -> float:
	return zombie._health if is_instance_valid(zombie) else 0.0


func _give_gun(id: String) -> WeaponData:
	_player.weapon.holster()
	var gun := _item(id) as WeaponData
	gun.set_found_rounds(gun.magazine_size)
	_player._set_equipped(_player.equipment.slot_for(gun), gun)
	_player.weapon.toggle(gun)
	_player.weapon._cooldown = 0.0
	return gun


# Dao CO2 chỉ có ở đặc công zombie; id phải trùng tên file để lưu game tìm lại được.
func _test_catalog() -> void:
	var bad: PackedStringArray = []
	for file in DirAccess.get_files_at("res://resources/items"):
		var item: ItemData = load("res://resources/items/" + file.trim_suffix(".remap"))
		if String(item.id) != file.get_basename().get_basename() or item.mesh == null:
			bad.append(file)
	_check("mọi vật phẩm có id trùng tên file và có hình [%s]" % " ".join(bad), bad.is_empty())
	var sources: PackedStringArray = []
	for file in DirAccess.get_files_at("res://resources/loot"):
		for entry in (load("res://resources/loot/" + file.trim_suffix(".remap")) as LootTable).entries:
			if entry.item.id == &"co2_knife" or entry.item.is_infinite:
				sources.append(file)
	_check("dao CO2 và đồ vô hạn không nằm trong bảng đồ nào", sources.is_empty())


func _test_safe() -> void:
	var safe: CodeSafe = load("res://scenes/buildings/code_safe.tscn").instantiate()
	_room.add_child(safe)
	safe.global_position = SPOT + Vector3(0, 0, 5)
	_check("mã sai không mở được", not safe.try_code("12345678"))
	_check("mã 05112012 mở được két", safe.try_code("05112012"))
	var ids: PackedStringArray = []
	var inside := AABB(Vector3(-0.36, 0.04, -0.22), Vector3(0.72, 1.38, 0.55))
	var stray: PackedStringArray = []
	var guns: Array[WeaponData] = []
	for pickup: Pickup in safe.find_children("*", "Pickup", true, false):
		ids.append(pickup.item.id)
		var mesh: MeshInstance3D = pickup.get_node("Mesh")
		var box: AABB = safe.global_transform.affine_inverse() * mesh.global_transform * mesh.mesh.get_aabb()
		if not inside.encloses(box):
			stray.append("%s %s" % [pickup.item.id, box])
		if pickup.item is WeaponData:
			guns.append(pickup.item)
	_check("trong két có hai khẩu súng, bánh mì, nước, băng gạc, nước ngọt, sô-cô-la",
			" ".join(ids) == "m4a1 akm infinite_bread infinite_water infinite_bandage soda chocolate")
	_check("mọi món nằm gọn trong két [%s]" % " ".join(stray), stray.is_empty())
	_check("cả hai vô hạn đạn, gắn đủ bốn phụ kiện", guns.all(func(gun: WeaponData) -> bool:
		return gun.infinite_ammo and gun.attachments.size() == 4 and gun.hides_flash()))
	var akm := guns[1]
	akm.age(500.0, 1.0, 1.0)
	for i in 500:
		akm.count_shot()
	_check("AKM dầm mưa, bắn mãi vẫn không gỉ, không kẹt", akm.rust == 0.0 and not akm.is_jammed)
	var copy: WeaponData = SaveGame.unpack_item(SaveGame.pack_item(akm))
	_check("lưu rồi tải AKM vẫn vô hạn đạn, đủ phụ kiện, có laser", copy.id == &"akm" and copy.infinite_ammo
			and copy.attachments.size() == 4 and copy.shows_laser() and not copy.can_rust)
	var old_safe: CodeSafe = load("res://scenes/buildings/code_safe.tscn").instantiate()
	_room.add_child(old_safe)
	old_safe.load_state({})
	_check("két đã mở từ bản lưu cũ vẫn cho AKM", old_safe.find_children("*", "Pickup", true, false).size() == 1)
	old_safe.free()
	var new_safe: CodeSafe = load("res://scenes/buildings/code_safe.tscn").instantiate()
	_room.add_child(new_safe)
	new_safe.load_state(safe.save_state())
	_check("tải lại không cho thêm khẩu nữa", new_safe.find_children("*", "Pickup", true, false).is_empty())
	new_safe.free()
	safe.free()
	await _frames(2)


func _test_food() -> void:
	var stats := _player.stats
	for id: String in ["infinite_bread", "infinite_water", "infinite_bandage"]:
		_player.inventory.add(_item(id))
	for time in 6:
		stats.hunger = 20.0
		stats.thirst = 20.0
		stats.health = 40.0
		for slot in 3:
			_player.use_slot(slot)
	_check("ăn, uống, băng sáu lần vẫn còn nguyên", _player.inventory.count_at(0) == 1 and _player.inventory.count_at(1) == 1 and _player.inventory.count_at(2) == 1)
	_check("ăn no, uống đủ, máu hồi", stats.hunger > 60.0 and stats.thirst > 60.0 and stats.health > 60.0)
	for slot in 3:
		_player.inventory.remove_at(slot)
	stats.stamina = 10.0
	stats.consume(_item("soda"))
	_check("nước có ga hồi thể lực và tăng lực", stats.stamina >= 70.0 and stats.is_energized())
	stats.energy_left = 0.0
	stats.stamina = 100.0
	stats.is_sprinting = true
	stats._advance_stamina(2.0)
	var plain := 100.0 - stats.stamina
	stats.stamina = 100.0
	stats.energy_left = 10.0
	stats._advance_stamina(2.0)
	_check("đang tăng lực thì chạy đỡ tốn sức", 100.0 - stats.stamina < plain * 0.6)
	stats.is_sprinting = false
	stats.energy_left = 0.0
	stats.health = 100.0
	await _frames(1)


func _throw(id: String, target: Vector3) -> void:
	_player.inventory.add(_item(id))
	_player.throwable = _item(id) as ThrowableData
	_player._throw_left = 0.0
	await _look_at(target)
	await _press_key(KEY_G)


func _test_grenades() -> void:
	# Độ xoáy ngẫu nhiên thỉnh thoảng làm lựu đạn nảy ra xa; cố định để lần chạy nào cũng như nhau.
	seed(7)
	var stats := _player.stats
	var ahead := SPOT + Vector3(0, 0, -7)
	var victim := _zombie(ahead)
	await _throw("grenade_frag", ahead + Vector3.UP)
	_check("ném xong thì hết lựu đạn trong túi", _player.throwables().is_empty())
	await _frames(200)
	_check("lựu đạn giết zombie", not is_instance_valid(victim) or victim.state == Zombie.State.DEAD)

	_player.global_position = SPOT
	stats.health = 100.0
	victim = _zombie(ahead)
	await _throw("molotov", ahead + Vector3.UP * 0.8)
	await _frames(150)
	_check("bom xăng thiêu zombie (%d máu)" % _health(victim), _health(victim) < 60.0)
	if is_instance_valid(victim):
		victim.free()
	for zone in _room.find_children("*", "HazardZone", true, false):
		zone.free()

	victim = _zombie(SPOT + Vector3(0, 0, -4))
	await _frames(20)
	var gas := HazardZone.create(_room, victim.global_position, HazardZone.Kind.GAS, _item("grenade_gas"), _player)
	await _frames(40)
	var health := stats.health
	_check("khói cay làm zombie lảo đảo", victim.is_dazed())
	_player.global_position = gas.global_position + Vector3(1, 0, 0)
	await _frames(60)
	_check("đứng trong khói không mặt nạ thì mất máu", stats.health < health)
	var hazard: HazardView = _player.get_node("HUD/HazardView")
	var splash: HurtFlashView = _player.get_node("HUD/HurtFlash")
	_check("khói che màn hình, không văng máu", hazard.gas_level > 0.5 and hazard.burn_level == 0.0 and not splash.visible)
	stats.health = 100.0
	_player._set_equipped(Equipment.Slot.MASK, _item("mask"))
	await _frames(60)
	_check("đeo mặt nạ phòng độc thì không sao (%.1f)" % stats.health, stats.health > 99.0)
	_player._set_equipped(Equipment.Slot.MASK, null)
	gas.free()
	victim.free()
	await _frames(60)
	_check("hết khói thì màn hình rõ lại", hazard.gas_level == 0.0)
	health = stats.health
	var fire := HazardZone.create(_room, _player.global_position, HazardZone.Kind.FIRE, _item("molotov"), _player)
	await _frames(60)
	_check("đứng trong lửa thì mất máu, lửa liếm màn hình, không văng máu",
			stats.health < health and hazard.burn_level > 0.5 and not splash.visible)
	fire.free()
	await _frames(90)
	_check("ra khỏi lửa thì màn hình rõ lại", hazard.burn_level == 0.0)
	stats.health = 100.0

	_player.global_position = SPOT
	victim = _zombie(SPOT + Vector3(0, 0, -6))
	await _throw("grenade_flash", victim.global_position)
	await _frames(125)
	_check("lựu đạn choáng làm zombie choáng", victim.is_dazed())
	_check("nhìn thẳng vào thì mình cũng lóa", (_player.get_node("HUD/WarView") as WarView).flash_alpha() > 0.05)
	victim.free()
	await _frames(5)


func _machine(at: Vector3) -> EnemyHelicopter:
	var machine := EnemyHelicopter.new()
	machine.position = at
	_room.add_child(machine)
	machine.set_physics_process(false)
	return machine


## Hòm nào cũng phải chứa hết đồ, kể cả với phần thưởng tốn chỗ nhất.
func _test_crates() -> void:
	var boss := EnemyHelicopter.new()
	boss.make_boss(Vector3.ZERO)
	var machines: Array[WarMachine] = [EnemyHelicopter.new(), boss, ArmoredBoss.new(ArmoredBoss.Model.T90), ArmoredBoss.new(ArmoredBoss.Model.BTR)]
	for machine in machines:
		var is_full := true
		for bonus: Array in TechCrate.BONUSES:
			var crate := TechCrate.drop(_room, machine.loot, SPOT + Vector3(4, 0, 0), Vector3.INF)
			crate._inventory.unpack([])
			for entry: Array in machine.loot + bonus:
				crate._put(entry[0], entry[1])
			for entry: Array in machine.loot + bonus:
				var total := 0
				for slot in crate._inventory.capacity:
					var item := crate._inventory.item_at(slot)
					total += crate._inventory.count_at(slot) if item and item.id == StringName(entry[0]) else 0
				is_full = is_full and total >= entry[1]
			crate.free()
		_check("hòm của %s chứa đủ đồ" % machine.display_name, is_full)
		machine.free()


func _test_launchers() -> void:
	var target := _machine(SPOT + Vector3(0, 6, -26))
	await _frames(3)
	target._on_damaged(50.0, _player)
	_check("đạn thường gần như không ăn thua với giáp", target.health == target.max_health - 50.0 * target.soft_ratio)
	target.health = target.max_health
	await _look_at(target.global_position + Vector3.UP * 1.4)
	_give_gun("at4")
	_check("bắn được AT-4", _player.weapon.try_fire())
	_check("bắn xong thì bỏ ống", _player.weapon.equipped == null and not _player.equipment.item_in(Equipment.Slot.PRIMARY_1))
	await _frames(60)
	_check("AT-4 trúng trực thăng (%d máu)" % target.health, target.health <= 0.0 and target.is_wrecked)
	target.free()

	target = _machine(SPOT + Vector3(0, 9, -60))
	await _frames(3)
	var gun := _give_gun("javelin")
	_check("Javelin chưa khóa thì không bắn", not _player.weapon.try_fire() and gun.rounds_loaded == 1)
	await _look_at(target.global_position + Vector3.UP * 1.2)
	Input.action_press("aim")
	await _frames(110)
	_check("giữ kính vào mục tiêu thì khóa được", _player.weapon.is_locked())
	_player.weapon._cooldown = 0.0
	_check("khóa rồi thì bắn được", _player.weapon.try_fire())
	Input.action_release("aim")
	target.position.x += 14.0
	await _frames(260)
	_check("tên lửa bám theo mục tiêu đã dời chỗ", target.is_wrecked)
	target.free()
	_player.weapon.holster()
	_player._set_equipped(Equipment.Slot.PRIMARY_1, null)


func _test_gas_knife() -> void:
	_player.global_position = SPOT
	var victim := _zombie(SPOT + Vector3(0, 0, -1.4))
	var other := _zombie(SPOT + Vector3(1.2, 0, -2.2))
	other.max_health = 1000.0
	await _look_at(victim.global_position + Vector3.UP * 1.1)
	_give_gun("co2_knife")
	_player.weapon.try_fire()
	await _frames(15)
	_check("dao CO2 đâm một nhát là hạ zombie thường", not is_instance_valid(victim) or victim.state == Zombie.State.DEAD)
	_check("con đứng cạnh bị khựng vì lạnh, bình cần nạp lại", other.is_dazed() and not _player.weapon.is_gas_ready())
	other.free()
	_player.weapon.holster()
	_player._set_equipped(Equipment.Slot.MELEE, null)

	var commando := _zombie(SPOT + Vector3(0, 0, -4), COMMANDO)
	commando.rare_chance = 1.0
	commando.set_physics_process(false)
	await _frames(2)
	Pickup.spawned.clear()
	commando.get_node("Damageable").apply_damage(9999.0, _player)
	await _frames(3)
	_check("đặc công zombie rơi dao CO2", Pickup.spawned.any(func(pickup: Pickup) -> bool: return pickup.item.id == &"co2_knife"))
	for pickup: Pickup in Pickup.spawned:
		pickup.queue_free()
	await _frames(2)


func _test_helicopter() -> void:
	_player.global_position = SPOT
	_player.stats.health = 100.0
	var helicopter := EnemyHelicopter.new()
	helicopter.position = SPOT + Vector3(0, 30, -90)
	_room.add_child(helicopter)
	var was_awake := false
	var lowest := INF
	var is_hurt := false
	for i in 900:
		await physics_frame
		was_awake = was_awake or helicopter.is_awake
		lowest = minf(lowest, helicopter.global_position.y)
		is_hurt = is_hurt or _player.stats.health < 99.0
		_player.stats.health = maxf(_player.stats.health, 60.0)
	_check("trực thăng bay tới và tấn công", was_awake and is_hurt)
	_check("bay không chạm đất (thấp nhất %.1f m)" % lowest, lowest > 12.0)
	helicopter.stay_seconds = 0.0
	for i in 1500:
		if not is_instance_valid(helicopter):
			break
		await physics_frame
	_check("hết giờ thì bỏ đi", not is_instance_valid(helicopter))
	_player.stats.health = 100.0


func _test_jeep() -> void:
	_player.global_position = Vector3(-14, 0.05, 16)
	var jeep := Jeep.new()
	jeep.position = Vector3(-16.5, 0.05, 16)
	_room.add_child(jeep)
	if _player.weapon.equipped == null or not _player.weapon.equipped.is_melee:
		_player.weapon.toggle(_item("knife") as WeaponData)
	await _frames(10)
	var had_knife := _player.weapon.equipped != null and _player.weapon.equipped.is_melee
	jeep.get_node("Interactable").interact(_player)
	await _frames(5)
	_check("lên xe được", _player.vehicle == jeep and jeep.driver == _player)
	_check("lái xe thì cất dao", had_knife and _player.weapon.equipped == null)
	var start := jeep.global_position
	var victim := _zombie(start + Vector3(0, 0, -12))
	victim.set_physics_process(false)
	await _hold("move_forward", 110)
	var gone := jeep.global_position.distance_to(start)
	_check("nhấn ga thì xe chạy (%.1f m), người đi theo" % gone, gone > 9.0 and _player.global_position.distance_to(jeep.global_position) < 1.5)
	_check("tông zombie thì nó chết hoặc bị thương nặng", _health(victim) < 40.0 or victim.state == Zombie.State.DEAD)
	await _press_key(KEY_V)
	_check("V đổi góc nhìn ra sau xe", root.get_camera_3d() != _player.get_node("Camera"))
	await _press_key(KEY_V)
	_check("V lần nữa về ghế lái", root.get_camera_3d() == _player.get_node("Camera"))
	var health := jeep.health
	_player.receive_hit(10.0)
	_check("ngồi trong xe thì xe đỡ đạn", jeep.health < health and _player.stats.health > 95.0)
	await _press_key(KEY_E)
	await _frames(10)
	_check("E để xuống xe, đứng cạnh xe", _player.vehicle == null and not jeep.driver
			and _player.global_position.distance_to(jeep.global_position) < 4.0 and _player.global_position.y < 0.5)
	jeep.fuel = 5.0
	_player.inventory.add(_item("gas_can"))
	jeep.get_node("Interactable").interact(_player)
	await _frames(3)
	_check("lên xe thì tự đổ can xăng trong túi", jeep.fuel > 50.0 and _player.inventory.total_of(_item("gas_can")) == 0)
	jeep.take_hit(9999.0)
	await _frames(5)
	_check("xe nổ thì người văng ra", jeep.is_wrecked and _player.vehicle == null)
