extends "res://tests/test_case.gd"
## AI đi săn: bầy zombie vây và lùng, kẻ cướp nấp và vòng sườn, xe boss chọn chỗ đứng. Cách chạy: xem README.md.
## Khoảng sân trống trước nhà của test_room, x 4..12, z -16..-3.

const ZOMBIE := "res://scenes/zombies/zombie.tscn"
const RAIDER := "res://scenes/raiders/raider.tscn"


func _run() -> void:
	_player.stats.health = 100.0
	await _test_pack()
	await _test_surround()
	await _test_intercept()
	await _test_search()
	await _test_cover()
	await _test_flank()
	await _test_lost_player()
	await _test_vehicles()


func _test_pack() -> void:
	_player.position = Vector3(6, 0.05, -4)
	var friend := await _zombie(Vector3(8, 0, -13), 0.0)
	var stranger := await _zombie(Vector3(-14, 0, -12), 0.0)
	# Thả sau cùng, vì nó có thể thấy người chơi ngay lập tức.
	var watcher := await _zombie(Vector3(6, 0, -10), PI)
	for i in 40:
		await physics_frame
		if watcher.state == Zombie.State.CHASE:
			break
	_check("một con thấy thì con đứng gần cũng đi tìm", watcher.state == Zombie.State.CHASE and friend.state != Zombie.State.WANDER)
	_check("con ở xa thì không biết", stranger.state == Zombie.State.WANDER)
	for zombie: Zombie in [watcher, friend, stranger]:
		zombie.free()


## Năm con xuất phát chụm một chỗ phải tỏa ra, không nối đuôi thành một hàng.
func _test_surround() -> void:
	_player.position = Vector3(6, 0.05, -3)
	var pack: Array[Zombie] = []
	for i in 5:
		pack.append(await _zombie(Vector3(5.0 + i * 0.6, 0, -15), PI))
	var widest := 0.0
	var closest := INF
	for i in 420:
		await physics_frame
		_player.stats.health = 100.0
		_player.position = Vector3(6, 0.05, -3)
		var angles: Array[float] = []
		for zombie in pack:
			var to := zombie.global_position - _player.global_position
			if to.length() < 6.0:
				angles.append(Vector2(0, -1).angle_to(Vector2(to.x, to.z)))
			for other in pack:
				if other != zombie and i > 60:
					closest = minf(closest, zombie.global_position.distance_to(other.global_position))
		if angles.size() == pack.size():
			widest = maxf(widest, angles.max() - angles.min())
	_check("cả bầy vây nhiều phía (rộng nhất %.0f độ)" % rad_to_deg(widest), widest > 1.0)
	_check("không chồng lên nhau (gần nhất %.2f m)" % closest, closest > 0.4)
	var lanes := pack.map(func(zombie: Zombie) -> float: return snappedf(zombie._lane, 0.01))
	_check("mỗi con một hướng %s" % str(lanes), lanes.max() > 0.3 and lanes.min() < -0.3)
	for zombie in pack:
		zombie.free()


func _test_intercept() -> void:
	_player.position = Vector3(6, 0.05, -5)
	var zombie := await _zombie(Vector3(6, 0, -13), PI)
	zombie.set_physics_process(false)
	zombie._target = _player
	zombie.state = Zombie.State.CHASE
	zombie._prey_velocity = Vector3(5, 0, 0)
	_check("chặn trước mặt con mồi đang chạy", zombie._chase_point().x > _player.position.x + 2.0)
	zombie._prey_velocity = Vector3.ZERO
	_check("con mồi đứng yên thì đi thẳng tới", zombie._chase_point().is_equal_approx(_player.global_position))
	# Tường nhà nằm ở x -4..4, z -3.
	var stop := zombie._open_point(Vector3(0, 0, -5), Vector3(0, 0, 3))
	_check("không đoán xuyên qua tường (%.1f)" % stop.z, stop.z < -2.8)
	zombie.free()


func _test_search() -> void:
	_player.position = Vector3(0, 0.05, 18)
	var zombie := await _zombie(Vector3(6, 0, -14), PI)
	zombie.hear_noise(Vector3(7, 0, -10), 30.0)
	var farthest := 0.0
	var facings: Dictionary[int, bool] = {}
	for i in 700:
		await physics_frame
		if zombie.state == Zombie.State.WANDER:
			break
		if zombie._has_arrived:
			farthest = maxf(farthest, zombie.global_position.distance_to(Vector3(7, 0, -10)))
			facings[roundi(zombie.rotation.y / (PI / 4.0))] = true
	_check("mất dấu thì lùng quanh (xa %.1f m, %d hướng nhìn)" % [farthest, facings.size()], farthest > 0.8 and facings.size() >= 3)
	_check("lùng không thấy thì bỏ cuộc", zombie.state == Zombie.State.WANDER)
	zombie.free()


func _test_cover() -> void:
	_player.position = Vector3(6, 0.05, -4)
	var block := _wall(Vector3(9, 1, -13), Vector3(3, 2, 0.4))
	await _frames(3)
	var raider := await _raider("rifle", Vector3(6, 0, -13), PI)
	raider.accuracy = 0.0
	for i in 60:
		await physics_frame
		if raider.state == Raider.State.COMBAT:
			break
	raider._health = raider.max_health * 0.3
	_check("bị thương thì tìm được chỗ nấp", raider.take_cover() and raider.tactic == Raider.Tactic.COVER)
	var was_hidden := false
	for i in 330:
		await physics_frame
		was_hidden = was_hidden or (raider.state == Raider.State.COMBAT and not raider._sees_target)
	_check("nấp khuất người chơi", was_hidden)
	_check("băng bó trong lúc nấp (%.0f máu)" % raider._health, raider._health > raider.max_health * 0.3 + 30.0 and not raider._has_bandage)
	_check("vừa nấp xong thì phải đánh tiếp", not raider.take_cover())
	raider.free()
	block.free()


func _test_flank() -> void:
	_player.position = Vector3(6, 0.05, -5)
	var first := await _raider("rifle", Vector3(6, 0, -14), PI)
	first.accuracy = 0.0
	for i in 60:
		await physics_frame
		if first.state == Raider.State.COMBAT:
			break
	var second := await _raider("rifle", Vector3(8, 0, -14), PI)
	second.accuracy = 0.0
	var has_flanked := false
	for i in 90:
		await physics_frame
		has_flanked = has_flanked or second.tactic == Raider.Tactic.FLANK
	_check("tên thứ nhất cầm chân, tên thứ hai vòng sườn", first.tactic != Raider.Tactic.FLANK and has_flanked)
	first.free()
	second.free()


func _test_lost_player() -> void:
	_player.stats.health = 100.0
	_player.position = Vector3(6, 0.05, -4)
	var raider := await _raider("rifle", Vector3(6, 0, -14), PI)
	raider.accuracy = 0.0
	raider.has_grenade = true
	for i in 60:
		await physics_frame
		if raider.state == Raider.State.COMBAT:
			break
	raider.tactic = Raider.Tactic.FIGHT
	var rounds := raider._rounds
	_player.position = Vector3(0, 0.05, 18)
	var grenade: ThrownGrenade = null
	var landing := Vector3.ZERO
	for i in 420:
		await physics_frame
		if grenade == null:
			for child in _room.get_children():
				if child is ThrownGrenade:
					grenade = child
		elif is_instance_valid(grenade):
			landing = grenade.global_position
	_check("bắn áp chế vào chỗ vừa khuất", raider._rounds < rounds)
	_check("ném lựu đạn vào chỗ nấp (rơi cách %.1f m)" % landing.distance_to(Vector3(6, 0, -4)), not raider.has_grenade and landing.distance_to(Vector3(6, 0, -4)) < 5.0)
	_check("không trúng người chơi đã chạy xa", _player.stats.health >= 99.0)
	raider.free()


func _test_vehicles() -> void:
	const FAR := Vector3(400, 0, 400)
	_player.global_position = FAR + Vector3(17, 0.05, 40)
	var tank := ArmoredBoss.new(ArmoredBoss.Model.T90)
	var carrier := ArmoredBoss.new(ArmoredBoss.Model.BTR)
	for boss: ArmoredBoss in [tank, carrier]:
		boss.base = Transform3D(Basis.IDENTITY, FAR)
		boss.node = Vector2i(1, 1) if boss == tank else Vector2i(2, 2)
		_room.add_child(boss)
		boss.set_physics_process(false)
	tank.last_seen = _player.global_position
	tank.hear_sighting(tank, Vector3.ZERO)
	_check("không nghe tin của chính mình", not tank.is_awake)
	carrier.hear_sighting(tank, _player.global_position)
	_check("một xe thấy thì xe kia cũng vào trận", carrier.is_awake and carrier.last_seen == _player.global_position)
	tank.is_awake = true
	var step := tank._step_from(tank.node)
	_check("chọn được ngã rẽ hợp lệ", step == tank.node or step in ArmoredBoss.exits_of(tank.node))
	var alone := tank._cost_of(Vector2i(2, 2))
	carrier.is_awake = false
	_check("tránh đứng cùng hướng với xe kia", alone > tank._cost_of(Vector2i(2, 2)))
	# Che chỗ đứng: phải bị trừ điểm vì không bắn được.
	var open := tank._cost_of(Vector2i(2, 2))
	var block := _wall(_player.global_position.lerp(tank.point_of(Vector2i(2, 2)), 0.5) + Vector3.UP * 3.0, Vector3(6, 8, 6))
	await _frames(3)
	_check("chê chỗ không bắn được", tank._cost_of(Vector2i(2, 2)) > open + 10.0)
	block.free()
	tank.get_node("Damageable").apply_damage(tank.max_health * 0.55, _player)
	_check("còn nửa máu thì thả khói rút lui, chỉ một lần", tank._retreat_left > 0.0 and not tank._has_smoke and not tank.is_wrecked)

	# Đứng ngay trước mũi BTR.
	carrier.is_awake = true
	carrier._sees = true
	_player.global_position = carrier.global_position - carrier.global_basis.z * 12.0
	_check("BTR húc khi người chơi đứng trước mũi", carrier._can_ram(0.0))
	_player.global_position = carrier.global_position - carrier.global_basis.z * 12.0 + carrier.global_basis.x * 5.0
	_check("đứng lệch sang bên thì không", not carrier._can_ram(0.0))

	var helicopter := EnemyHelicopter.new()
	helicopter.position = FAR + Vector3(0, 24, 0)
	_room.add_child(helicopter)
	helicopter.set_physics_process(false)
	var side := helicopter._side
	helicopter.get_node("Damageable").apply_damage(120.0, _player)
	_check("trực thăng trúng đạn nặng thì đổi hướng, tăng tốc", helicopter._side == -side and helicopter._evade_left > 0.0)
	for machine: WarMachine in [tank, carrier, helicopter]:
		machine.free()


func _zombie(at: Vector3, angle: float) -> Zombie:
	var zombie: Zombie = load(ZOMBIE).instantiate()
	zombie.position = at
	zombie.rotation.y = angle
	_room.add_child(zombie)
	await _frames(2)
	return zombie


func _raider(weapon: String, at: Vector3, angle: float) -> Raider:
	var raider: Raider = load(RAIDER).instantiate()
	raider.weapon = load("res://resources/items/%s.tres" % weapon)
	raider.grenade_chance = 0.0
	raider.position = at
	raider.rotation.y = angle
	_room.add_child(raider)
	await _frames(2)
	return raider


func _wall(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = size
	body.add_child(shape)
	body.position = at
	_room.add_child(body)
	return body
