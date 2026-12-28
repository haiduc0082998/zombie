extends "res://tests/test_case.gd"
## Tầng thử nghiệm: thang máy, mặt nạ, khí độc, boss, đường đi, lưu và tải.
## Cách chạy: xem README.md.

var _base: MilitaryBase
var _lab: TestLab


func _scene_path() -> String:
	return "res://scenes/city/city.tscn"


func _map_seed() -> int:
	return 4242


func _run() -> void:
	(_room.get_node("ZombieSpawner") as ZombieSpawner).set_physics_process(false)
	_base = get_first_node_in_group(MilitaryBase.GROUP)
	_lab = _base.lab
	for boss in _base.bosses:
		boss.set_physics_process(false)
	_base._open_bunker()
	for one in _base.commandos():
		one.set_physics_process(false)
	_player.global_transform = (_base.bunker.get_node("LabArrival") as Node3D).global_transform
	await _frames(20)
	_base.bunker.get_node("LabLift/Interactable").interact(_player)
	await _frames(90)
	_check("thang máy đưa xuống tầng thử nghiệm, hầm trên tắt đi", _lab.is_player_inside and _base.is_player_inside and not _base.bunker.visible
			and absf(_player.global_position.y + MilitaryBase.LAB_DEPTH) < 0.3 and _player.is_on_floor())
	for one in _lab.zombies():
		one.set_physics_process(false)
	_check("có một boss và bốn zombie", _lab.zombies().size() == 5 and _lab.boss() != null)
	await _test_paths()
	await _test_gas()
	await _test_boss()
	_test_save()
	_lab.get_node("Lift/Interactable").interact(_player)
	await _frames(100)
	_check("thang máy đưa về hầm trú ẩn", not _lab.is_player_inside and not _lab.visible and _base.bunker.visible
			and absf(_player.global_position.y + MilitaryBase.DEPTH) < 0.3)


func _test_paths() -> void:
	var map := _room.get_world_3d().navigation_map
	var from := _player.global_position
	# Đường đi được nối ở luồng phụ theo giờ thật.
	for i in 1500:
		if NavigationServer3D.map_get_closest_point(map, from).distance_to(from) < 1.0:
			break
		await physics_frame
	var blocked: PackedStringArray = []
	var goals: Array[Vector3] = [_lab.boss().global_position]
	for group: String in ["Spawns", "Minions"]:
		for marker: Node3D in _lab.get_node(group).get_children():
			goals.append(marker.global_position)
	var containers := _lab.find_children("*", "StaticBody3D", true, true).filter(func(body: Node) -> bool: return body.has_method("save_state") and not body is Pickup)
	for body: Node3D in containers + [_lab.get_node("CraftingTable")]:
		var front := NavigationServer3D.map_get_closest_point(map, body.global_transform * Vector3(0, 0, 1.0))
		if front.distance_to(body.global_position) > 2.0:
			blocked.append("%s %s" % [body.name, body.position])
		goals.append(front)
	for goal in goals:
		var path := NavigationServer3D.map_get_path(map, from, goal, true)
		if path.is_empty() or path[-1].distance_to(goal) > 0.8:
			blocked.append(str(_lab.to_local(goal)))
	_check("boss, zombie, %d chỗ lục đồ và bàn chế tạo đều tới được [%s]" % [containers.size(), " ".join(blocked)], containers.size() == 11 and blocked.is_empty())


func _stand(at: Vector3) -> void:
	_player.global_position = _lab.to_global(at)
	_player.velocity = Vector3.ZERO


func _test_gas() -> void:
	var view: HazardView = _player.get_node("HUD/HazardView")
	_player.stats.health = 100.0
	await _frames(60)
	_check("phòng khử độc không có khí", view.gas_level == 0.0 and _player.stats.health > 99.0)
	_stand(Vector3(-4, 0.05, 8.5))
	await _frames(90)
	var hurt := _player.stats.health
	_check("vào vùng khí không mặt nạ thì mất máu (%.0f), khói che màn hình" % hurt, hurt < 95.0 and view.gas_level > 0.9)
	var pickups := _lab.get_children().filter(func(node: Node) -> bool: return node is Pickup)
	_check("có sẵn mặt nạ, gỗ, sắt, băng gạc", pickups.size() == 4)
	var mask: Pickup = pickups.filter(func(one: Pickup) -> bool: return one.item.id == &"mask")[0]
	_stand(Vector3(-10.4, 0.05, 4.7))
	await _look_at(mask.global_position + Vector3.UP * 0.08)
	await _press_interact()
	_check("nhặt mặt nạ trên bàn là đeo luôn", _player.has_gas_mask())
	await _frames(120)
	_player.stats.health = 100.0
	_stand(Vector3(-4, 0.05, 8.5))
	await _frames(120)
	_check("đeo mặt nạ thì khí độc không làm gì được", _player.stats.health > 99.0 and view.gas_level == 0.0)


## Chạy tới khi điều kiện đúng hoặc quá số khung hình; giữ người chơi đứng yên và sống.
func _until(done: Callable, frames: int) -> bool:
	for i in frames:
		await physics_frame
		_player.stats.health = maxf(_player.stats.health, 60.0)
		if done.call():
			return true
	return false


func _test_boss() -> void:
	var boss := _lab.boss()
	_player.stats.health = 100.0
	_stand(Vector3(0, 0.05, -5.5))
	boss.set_physics_process(true)
	_check("boss cao hơn 3,5 m, có hai mắt sáng", boss.get_node("Collision").shape.height > 3.5 and boss._halos.size() == 2 and boss._eyes.visible)
	_check("boss thấy người chơi", await _until(func() -> bool: return boss.is_awake, 200))
	var acts := {}
	var start := boss.global_position
	var seen := await _until(func() -> bool:
		acts[boss.act] = true
		# Người chơi lùi ra khi nó tới gần, như lúc đánh thật.
		if boss.act == LabMutant.Act.NONE and boss.global_position.distance_to(_player.global_position) < 3.5:
			var side := -1.0 if _lab.to_local(_player.global_position).x > 0.0 else 1.0
			_stand(Vector3(12.0 * side, 0.05, -5.5))
		return acts.has(LabMutant.Act.CHARGE) and not _lab.find_children("*", "HazardZone", true, false).is_empty(), 1200)
	_check("boss khạc khí độc và húc (đi %.1f m)" % start.distance_to(boss.global_position), seen)
	var bar: Control = _player.get_node("HUD/WarView")._boss
	_check("hiện thanh máu boss", bar.visible)
	_check("bị đánh trúng thì đau", await _until(func() -> bool: return _player.stats.health < 90.0, 900))
	boss.set_physics_process(false)
	_check("lựu đạn choáng, hơi cay không làm nó lảo đảo", not boss.is_dazed())

	# Húc trượt thì đâm vào tường đông và choáng.
	boss.global_position = _lab.to_global(Vector3(9.5, 0.05, -4.5))
	boss.global_rotation = _lab.global_rotation + Vector3(0, -PI / 2.0, 0)
	_stand(Vector3(0, 0.05, -11.5))
	await _frames(3)
	boss._begin(LabMutant.Act.CHARGE)
	boss.set_physics_process(true)
	_check("húc vào tường thì choáng", await _until(func() -> bool: return boss.act == LabMutant.Act.STUNNED, 120))
	var before := boss.health_left()
	boss.get_node("Damageable").apply_damage(100.0, _player)
	_check("mô hình mới diễn đúng động tác choáng", boss._animator.current_animation == "Stagger")
	_check("lúc choáng ăn đòn nặng hơn", is_equal_approx(before - boss.health_left(), 180.0))
	var others := _lab.zombies().size()
	boss.get_node("Damageable").apply_damage(boss.max_health / 2.0 / 1.8, _player)
	await _frames(5)
	_check("còn nửa máu thì nổi điên, gọi thêm %d con" % LabMutant.MINIONS, boss.is_raging and _lab.zombies().size() == others + LabMutant.MINIONS)


func _test_save() -> void:
	var boss := _lab.boss()
	var state := _lab.pack()
	var copy: TestLab = (load("res://scenes/city/test_lab.tscn") as PackedScene).instantiate()
	_base.add_child(copy)
	copy.position = Vector3(0, -60, 0)
	copy.unpack(state)
	_check("lưu rồi tải: vẫn ở trong hầm, đủ zombie, boss còn đúng máu", copy.is_player_inside and copy.zombies().size() == _lab.zombies().size()
			and is_equal_approx(copy.boss().health_left(), boss.health_left()) and copy.boss().is_raging)
	copy.free()
	var crates := get_nodes_in_group(TechCrate.GROUP).size()
	boss.get_node("Damageable").apply_damage(9999.0, _player)
	_check("hạ boss thì rơi hòm kỹ thuật", _lab.boss() == null and get_nodes_in_group(TechCrate.GROUP).size() == crates + 1)
	_check("ngã xuống bằng động tác chết", boss._animator.current_animation == "Death_Front")
	_check("chết thì mắt tắt", not boss._eyes.visible)
	state = _lab.pack()
	_check("boss đã hạ thì không nằm trong bản lưu", state["zombies"].all(func(entry: Dictionary) -> bool: return entry["scene"] != TestLab.BOSS))
