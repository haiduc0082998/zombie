extends "res://tests/test_case.gd"
## Căn cứ quân sự: hầm trú ẩn, đặc công zombie, ba boss và xe jeep trong thành phố thật, trên một bản đồ đã xáo.
## Cách chạy: xem README.md.

var _base: MilitaryBase
var _chunks: ChunkStreamer


func _scene_path() -> String:
	return "res://scenes/city/city.tscn"


func _map_seed() -> int:
	return 4242


func _run() -> void:
	(_room.get_node("ZombieSpawner") as ZombieSpawner).set_physics_process(false)
	_base = get_first_node_in_group(MilitaryBase.GROUP)
	_chunks = _room.get_node("Chunks")
	_player.global_position = -_base._frame.origin.limit_length(150.0) + Vector3.UP * 0.1
	await _frames(40)
	_check("ở xa thì ba boss được tắt", _base.bosses.size() == 3 and _base.bosses.all(func(boss: WarMachine) -> bool: return not boss.can_process()))
	_test_roads()
	await _go(_base.entrance.global_transform * Vector3(0, 0.1, 5.5))
	await _test_surroundings()
	await _test_bunker()
	await _test_bosses()


func _go(to: Vector3) -> void:
	_player.global_position = to
	_player.velocity = Vector3.ZERO
	for i in 400:
		await physics_frame
		if i > 60 and not _chunks.is_baking() and _chunks._loaded.size() >= 9:
			break


func _overlaps(shape: Shape3D, at: Transform3D, excluded: Array[RID]) -> Array:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = at
	query.collision_mask = 1
	query.exclude = excluded
	return _room.get_world_3d().direct_space_state.intersect_shape(query, 4)


func _test_roads() -> void:
	var reached: Array[Vector2i] = [Vector2i(1, 1)]
	for cell in reached:
		for next in ArmoredBoss.exits_of(cell):
			if not reached.has(next):
				reached.append(next)
	_check("đường tuần tra nối liền nhau (%d ngã)" % reached.size(), reached.size() == 12)


# Cửa hầm, xe jeep không đè lên thứ gì có sẵn; đường của xe tăng không bị vật cản lớn chắn.
func _test_surroundings() -> void:
	for boss in _base.bosses:
		boss.set_physics_process(false)
	var entrance := _base.entrance
	var body := CapsuleShape3D.new()
	body.radius = 0.35
	body.height = 1.6
	var arrival: Transform3D = (entrance.get_node("Arrival") as Node3D).global_transform
	_check("chỗ đứng trước cửa hầm trống", _overlaps(body, arrival.translated(Vector3.UP), []).is_empty())
	var hut := BoxShape3D.new()
	hut.size = Vector3(4.0, 2.4, 3.0)
	var own: Array[RID] = [entrance.get_node("Body").get_rid(), entrance.get_node("Lift").get_rid()]
	_check("cửa hầm không đè lên đồ có sẵn", _overlaps(hut, entrance.global_transform.translated_local(Vector3(0, 1.4, 0)), own).is_empty())
	var hull := BoxShape3D.new()
	hull.size = Vector3(1.9, 1.2, 4.2)
	for jeep in _base.jeeps:
		await _go(jeep.global_position + jeep.global_basis.x * 4.0 + Vector3.UP * 0.1)
		var hits := _overlaps(hull, jeep.global_transform.translated_local(Vector3(0, 0.85, 0)), [jeep.get_rid()])
		_check("xe jeep đỗ chỗ trống, lên xuống được [%s]" % [hits.map(func(hit: Dictionary) -> String: return str(hit.collider.get_path()))], hits.is_empty() and jeep.exit_point().is_finite())
	for boss: WarMachine in [_base.bosses[0], _base.bosses[1]]:
		await _go(_base._frame * Vector3(0, 0.1, -40 if boss == _base.bosses[0] else 30))
		hull.size = Vector3(boss.hull_size.x - 0.3, 1.0, boss.hull_size.z - 0.3)
		var hits := _overlaps(hull, boss.global_transform.translated_local(Vector3(0, 1.2, 0)), [boss.get_rid()])
		_check("%s đứng ở chỗ trống [%s]" % [boss.display_name, hits.map(func(hit: Dictionary) -> String: return str(hit.collider.get_path()))], hits.is_empty())
	for boss in _base.bosses:
		boss.set_physics_process(true)


func _test_bunker() -> void:
	await _go(_base.entrance.global_transform * Vector3(0, 0.1, 3.4))
	_base.entrance.get_node("Lift/Interactable").interact(_player)
	await _frames(90)
	_check("thang máy đưa xuống hầm", _base.is_player_inside and absf(_player.global_position.y + MilitaryBase.DEPTH) < 0.3 and _player.is_on_floor())
	var team := _base.commandos()
	_check("có 9 đặc công zombie, một đội trưởng chắc chắn rơi dao CO2", team.size() == 9
			and team.filter(func(one: Zombie) -> bool: return one.rare_chance == 1.0).size() == 1)
	for one in team:
		one.set_physics_process(false)
	await _frames(20)
	var map := _room.get_world_3d().navigation_map
	var from := _player.global_position
	var unreachable: PackedStringArray = []
	for one in team:
		var path := NavigationServer3D.map_get_path(map, one.global_position, from, true)
		if path.is_empty() or path[-1].distance_to(from) > 0.8:
			unreachable.append(str(one.position))
	_check("từ mọi phòng đi được tới thang máy [%s]" % " ".join(unreachable), unreachable.is_empty())
	var containers := _base.bunker.find_children("*", "StaticBody3D", true, true).filter(func(body: Node) -> bool: return body.has_method("save_state"))
	var blocked: PackedStringArray = []
	for body: Node3D in containers:
		var front := NavigationServer3D.map_get_closest_point(map, body.global_transform * Vector3(0, 0, 0.9))
		var path := NavigationServer3D.map_get_path(map, from, front, true)
		if front.distance_to(body.global_position) > 1.9 or path.is_empty() or path[-1].distance_to(front) > 0.6:
			blocked.append("%s %s" % [body.name, body.position])
	_check("%d chỗ lục đồ đều tới được [%s]" % [containers.size(), " ".join(blocked)], containers.size() == 19 and blocked.is_empty())
	var hunter := team[1]
	hunter.set_physics_process(true)
	hunter.hear_noise(_player.global_position, 100.0)
	var before := hunter.global_position.distance_to(_player.global_position)
	await _frames(150)
	_check("đặc công nghe tiếng thì mò tới, không rên", hunter.global_position.distance_to(_player.global_position) < before - 2.0 and hunter.is_silent)
	hunter.set_physics_process(false)
	_player.stats.health = 100.0
	_base.bunker.get_node("Lift/Interactable").interact(_player)
	await _frames(100)
	_check("thang máy đưa về mặt đất, hầm tắt đi", not _base.is_player_inside and _player.global_position.y > -0.3 and not _base.bunker.visible)


## Mỗi chiếc bị hạ có đúng một hòm nằm ngoài trời, và hòm nào cũng có khẩu súng quý của nó.
func _check_crates(guns: Array[String]) -> void:
	var crates := get_nodes_in_group(TechCrate.GROUP)
	_check("rơi ra %d hòm kỹ thuật" % guns.size(), crates.size() == guns.size())
	for id in guns:
		_check("có hòm chứa %s" % id, crates.any(func(crate: TechCrate) -> bool:
			return range(crate._inventory.capacity).any(func(slot: int) -> bool:
				var gun := crate._inventory.item_at(slot) as WeaponData
				return gun != null and gun.id == StringName(id) and gun.rounds_loaded == gun.capacity())))
	for crate: TechCrate in crates:
		_check("hòm nằm trên mặt đất, ngoài xác xe, chạm vào được", absf(crate.global_position.y) < 0.6 and not crate.get_node("Shape").disabled
				and _base.bosses.all(func(boss: WarMachine) -> bool: return not boss.is_wrecked or boss.global_position.distance_to(crate.global_position) > 3.0))


func _test_bosses() -> void:
	var tank := _base.bosses[0] as ArmoredBoss
	var carrier := _base.bosses[1] as ArmoredBoss
	var helicopter := _base.bosses[2] as EnemyHelicopter
	_check("lại gần thì boss hoạt động", tank.can_process() and carrier.can_process() and helicopter.can_process())
	for other: WarMachine in [carrier, helicopter]:
		other.set_physics_process(false)
	var start := tank.global_position
	await _frames(240)
	_check("xe tăng tuần tra trên đường (%.1f m)" % start.distance_to(tank.global_position), start.distance_to(tank.global_position) > 2.0)
	var local := _base._frame.affine_inverse() * tank.global_position
	_check("và không rời khỏi mặt đường", ArmoredBoss.ROADS_X.any(func(x: float) -> bool: return absf(local.x - x) < 1.0)
			or ArmoredBoss.ROADS_Z.any(func(z: float) -> bool: return absf(local.z - z) < 1.0))
	# Người chơi đứng ngay trên đường trước mặt xe.
	for boss: ArmoredBoss in [tank, carrier]:
		for other: ArmoredBoss in [tank, carrier]:
			other.set_physics_process(other == boss)
		var spot := boss.global_position - boss.global_basis.z * 24.0
		_player.stats.health = 100.0
		_player.global_position = Vector3(spot.x, 0.1, spot.z)
		_player.velocity = Vector3.ZERO
		var is_hurt := false
		for i in 720:
			await physics_frame
			is_hurt = is_hurt or _player.stats.health < 99.0
			_player.stats.health = maxf(_player.stats.health, 70.0)
			if is_hurt:
				break
		_check("%s thấy người chơi và bắn" % boss.display_name, boss.is_awake and is_hurt)
		_check("người chơi còn sống sau phát đầu", not _player.stats.is_dead)
		boss._on_damaged(38.0, _player)
		_check("đạn súng trường gần như vô hại", boss.health > boss.max_health - 5.0)
		var shots := 0
		while not boss.is_wrecked and shots < 12:
			boss.get_node("Damageable").apply_damage(650.0, _player)
			shots += 1
		_check("%d phát RPG thì hạ" % shots, boss.is_wrecked and shots in [4, 5, 6])
		await _frames(10)
	_check("còn một boss", _base.bosses_left() == 1)
	await _frames(70)
	_check_crates(["javelin", "rpg7"])
	_player.stats.health = 100.0
	helicopter.set_physics_process(true)
	helicopter.get_node("Damageable").apply_damage(9999.0, _player)
	await _frames(200)
	_check("trực thăng chiến đấu rơi xuống đất", helicopter.is_wrecked and helicopter.global_position.y < 14.0 and _base.bosses_left() == 0)
	await _frames(70)
	_check_crates(["javelin", "rpg7", "m82"])
	var crate: TechCrate = get_nodes_in_group(TechCrate.GROUP)[0]
	_player.global_position = crate.global_position + Vector3(0, 0.1, 1.2)
	_check("chưa mở thì còn khói báo chỗ", crate._smoke.emitting)
	crate.get_node("Interactable").interact(_player)
	_check("mở hòm rồi thì tắt khói, đồ vẫn trong hòm", crate.is_searched and not crate._smoke.emitting and not crate._inventory.is_empty())
	await _frames(40)
	var event := (get_first_node_in_group(WorldEvents.GROUP) as WorldEvents)
	var visitor := event.send_helicopter()
	_check("sự kiện: một chiếc trực thăng địch bay tới, không gọi thêm chiếc thứ hai", visitor != null and event.send_helicopter() == null)
