extends "res://tests/test_case.gd"
## Giai đoạn 5: tuyển người, giao việc, nhu cầu, tinh thần. Cách chạy: xem README.md.

const WOOD: ItemData = preload("res://resources/items/wood.tres")
const CANNED: ItemData = preload("res://resources/items/canned_food.tres")

var _storage: Inventory


func _run() -> void:
	_storage = _room.get_node("StorageCrate/Inventory")
	for slot in _storage.capacity:
		_storage.remove_at(slot, 999)
	await _test_recruiting()
	await _test_jobs()
	await _test_needs()
	await _test_guard()
	await _test_bonds()
	await _test_zombie_attack()


func _test_recruiting() -> void:
	var friendly := await _spawn("An", Survivor.Personality.FRIENDLY, Vector3(5, 0, -8))
	_player.position = friendly.position + Vector3(0, 0, 1.6)
	await _look_at(friendly.global_position + Vector3.UP)
	_check("HUD nhắc nói chuyện", _player.get_node("HUD/Prompt").text == "[E] Nói chuyện với An")
	await _press_key(KEY_E)
	_check("không có giường thì không theo", not friendly.is_member())
	var bed := _build("bed", Vector3(-2, 0, 0.5))
	await _press_key(KEY_E)
	_check("có giường thì gia nhập", friendly.is_member() and friendly.bed == bed)
	await _frames(700)
	_check("tự đi bộ về giường", friendly.global_position.distance_to(bed.global_position) < 4.0)

	var hungry := await _spawn("Bình", Survivor.Personality.HUNGRY, Vector3(6, 0, 2))
	hungry.try_recruit(_player)
	_check("hết giường thì từ chối", not hungry.is_member())
	_build("bed", Vector3(-0.5, 0, 0.5))
	hungry.try_recruit(_player)
	_check("người đói đòi đồ ăn", not hungry.is_member())
	_player.inventory.add(CANNED, 3)
	hungry.try_recruit(_player)
	_check("cho ăn thì theo, trừ 2 món", hungry.is_member() and _player.inventory.total_of(CANNED) == 1)

	var wary := await _spawn("Chi", Survivor.Personality.WARY, Vector3(6, 0, 4))
	_build("bed", Vector3(1, 0, 0.5))
	wary.try_recruit(_player)
	_check("người đa nghi đòi hàng rào", not wary.is_member())
	for i in 4:
		_build("fence", Vector3(-8 + i * 2, 0, 8))
	wary.try_recruit(_player)
	_check("đủ hàng rào thì theo", wary.is_member() and Community.members(self).size() == 3)
	wary.free()
	hungry.free()


func _test_jobs() -> void:
	var worker := Community.members(self)[0]
	await _press_key(KEY_N)
	var panel: CommunityPanel = _player.get_node("HUD/CommunityPanel")
	_check("N mở bảng cộng đồng", panel.visible and panel.get_node("%Members").get_child_count() == 1)
	await _click(panel.get_node("%Members").get_child(0).get_child(1), MOUSE_BUTTON_LEFT)
	_check("bấm nút để giao việc", worker.job == Survivor.Job.WOOD)
	await _press_key(KEY_N)
	_check("N đóng bảng", not panel.visible)
	worker.work_seconds = 1.0
	worker.set_job(Survivor.Job.WOOD)
	await _frames(200)
	_check("giỏi việc thì mang về gấp đôi", _storage.total_of(WOOD) >= 6 and _storage.total_of(WOOD) % 6 == 0)


func _test_needs() -> void:
	var worker := Community.members(self)[0]
	worker.set_job(Survivor.Job.REST)
	_storage.add(CANNED, 2)
	worker.hunger = 40.0
	await _frames(80)
	_check("đói thì tự lấy đồ ăn trong rương", worker.hunger > 70.0 and _storage.total_of(CANNED) == 1)
	_storage.take(CANNED, 1)
	worker.hunger = 0.0
	worker.morale = 0.3
	await _frames(160)
	_check("đói và chán nản thì bỏ đi", not is_instance_valid(worker) and Community.members(self).is_empty())


func _test_guard() -> void:
	var guard := await _spawn("Dũng", Survivor.Personality.FRIENDLY, Vector3(12, 0, 8))
	_build("bed", Vector3(13, 0, 10))
	guard.try_recruit(_player)
	guard.set_job(Survivor.Job.GUARD)
	_player.position = Vector3(-15, 0, -15)
	var zombie: Zombie = load("res://scenes/zombies/zombie.tscn").instantiate()
	zombie.position = Vector3(12, 0, 16)
	_room.add_child(zombie)
	await _frames(400)
	_check("người canh gác hạ zombie", not is_instance_valid(zombie) or zombie.state == Zombie.State.DEAD)


func _test_bonds() -> void:
	_clear_members()
	var first := await _join("Em", Vector3(12, 0, 8))
	var second := await _join("Giang", Vector3(14, 0, 8))
	first.set_job(Survivor.Job.WOOD)
	second.set_job(Survivor.Job.WOOD)
	await _frames(200)
	_check("làm chung thì thân dần", first.bond_with(second) > 0.2 and second.bond_with(first) > 0.2)
	var before := first.bond_with(second)
	first.hunger = 5.0
	await _frames(200)
	_check("đói thì cáu với người khác", first.bond_with(second) < before)

	first.hunger = 100.0
	first.change_bond(second, 80.0)
	second.change_bond(first, -80.0)
	await _press_key(KEY_N)
	var rows := _player.get_node("HUD/CommunityPanel/%Members")
	_check("bảng hiện người thân, người ghét", rows.get_child(0).get_child(0).text.contains("Thân với: Giang")
			and rows.get_child(1).get_child(0).text.contains("Ghét: Em"))
	await _press_key(KEY_N)

	first.morale = 80.0
	second.take_damage(999.0)
	_check("chết thì rời cộng đồng, trả giường", not second.is_member() and Community.free_bed(self) != null)
	_check("bạn thân chết thì suy sụp", first.morale < 45.0)


func _test_zombie_attack() -> void:
	_clear_members()
	_player.position = Vector3(-15, 0, -15)
	var stranger := await _spawn("Hà", Survivor.Personality.FRIENDLY, Vector3(12, 0, 8))
	var zombie := await _spawn_zombie(Vector3(12, 0, 13))
	# Đừng để nó tự đi lang thang chỗ khác trước khi thấy ai.
	zombie._wait_left = INF
	await _frames(60)
	_check("zombie bỏ qua người chưa gia nhập", zombie.prey() == null and stranger.health == 100.0)
	stranger.free()

	var worker := await _join("Hải", Vector3(12, 0, 8))
	await _frames(70)
	_check("zombie đuổi thành viên", zombie.prey() == worker)
	_check("bị đuổi thì bỏ chạy", worker.is_fleeing())
	worker.run_speed = 0.0
	worker.walk_speed = 0.0
	await _frames(400)
	_check("bị zombie đánh mất máu", worker.health < 100.0)
	worker.take_damage(worker.health - 1.0)
	await _frames(200)
	_check("zombie giết được thành viên", worker.is_dead and Community.members(self).is_empty())
	_check("giết xong thì thôi đuổi", zombie.prey() == null)
	zombie.free()

	var victim := await _join("Khoa", Vector3(12, 0, 8))
	var guard := await _join("Lan", Vector3(9, 0, 8))
	guard.set_job(Survivor.Job.GUARD)
	zombie = await _spawn_zombie(Vector3(14, 0, 13))
	await _frames(500)
	_check("người canh gác cứu được đồng đội", not victim.is_dead and zombie.state == Zombie.State.DEAD)
	_check("được cứu thì quý người cứu", victim.bond_with(guard) >= Survivor.RESCUE_BOND)
	victim.health = 50.0
	await _frames(120)
	_check("hết nguy hiểm thì hồi máu dần", victim.health > 50.5)


func _clear_members() -> void:
	for member in Community.members(self):
		member.free()


# Thêm thẳng vào cộng đồng, kèm một chiếc giường ngay bên cạnh.
func _join(person: String, at: Vector3) -> Survivor:
	var survivor := await _spawn(person, Survivor.Personality.FRIENDLY, at)
	_build("bed", at + Vector3(0, 0, -3))
	survivor.try_recruit(_player)
	return survivor


func _spawn_zombie(at: Vector3) -> Zombie:
	var zombie: Zombie = load("res://scenes/zombies/zombie.tscn").instantiate()
	zombie.position = at
	_room.add_child(zombie)
	await _frames(3)
	return zombie


func _spawn(person: String, personality: Survivor.Personality, at: Vector3) -> Survivor:
	var survivor: Survivor = load("res://scenes/npcs/survivor.tscn").instantiate()
	survivor.display_name = person
	survivor.personality = personality
	survivor.position = at
	survivor.illness.is_scratch_safe = true
	_room.add_child(survivor)
	await _frames(5)
	return survivor


func _build(id: String, at: Vector3) -> Node3D:
	var data: BuildingData = load("res://resources/buildings/%s.tres" % id)
	var building: Node3D = data.scene.instantiate()
	(building.get_node("BuildingPiece") as BuildingPiece).data = data
	building.position = at
	_room.add_child(building)
	return building
