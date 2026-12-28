class_name ArmoredBoss
extends WarMachine
## BTR và T90A do zombie lái, chạy theo đường nội bộ của căn cứ quân sự. Tháp pháo quay theo người chơi;
## ra khỏi tầm nhìn đủ lâu thì chúng quay lại tuần tra. Hai xe chọn hai hướng bắn khác nhau, bắn vào chỗ người chơi vừa nấp;
## BTR húc khi người chơi đứng ngay trước mũi, còn nửa máu thì thả khói rút lui một lần.
## Tọa độ đường là so với tâm vùng, xem MilitaryBase.

enum Model { BTR, T90 }

const LINES_X: Array[float] = [-73.0, -17.0, 51.0, 73.0]
const LINES_Z: Array[float] = [-73.0, -51.0, 17.0, 73.0]
## Các đường nhựa: x hoặc z bằng một trong những số này.
const ROADS_X: Array[float] = [-17.0, 51.0]
const ROADS_Z: Array[float] = [-51.0, 17.0]
const FORGET_SECONDS := 14.0
const AIM_DEGREES := 4.0
## Ngắm xong còn chờ một nhịp, để người chơi kịp nấp.
const CANNON_WARNING := 1.1
const CRUSH_INTERVAL := 0.4
const THINK_INTERVAL := 0.6
## Điểm phạt khi chọn chỗ đứng: mỗi đoạn đường phải đi, chỗ không bắn được, chỗ trùng hướng với xe kia.
const HOP_COST := 3.0
const BLIND_COST := 16.0
const SAME_SIDE_COST := 9.0
const SAME_SIDE_ANGLE := 0.8
const RETREAT_SECONDS := 10.0
const SMOKE_SECONDS := 6.0
## Còn bắn vào chỗ vừa mất dấu trong chừng này giây.
const BLIND_SECONDS := 5.0
const RAM_RANGE := 17.0
const RAM_SECONDS := 2.5
const RAM_REST := 9.0
const RAM_SPEED := 1.8

var model := Model.T90
## Tâm và hướng của vùng quân sự trong bản đồ này.
var base := Transform3D.IDENTITY
var node := Vector2i(1, 1)

var _next := Vector2i(1, 1)
var _previous := Vector2i(-1, -1)
var _speed := 0.0
var _top_speed := 4.0
var _turn_speed := 0.7
var _turret_speed := 0.8
var _preferred_distance := 26.0
var _think_left := 0.0
var _retreat_left := 0.0
var _has_smoke := true
var _has_blind_shell := false
var _ram_left := 0.0
var _ram_rest := 0.0
var _cannon_left := 4.0
var _warning_left := 0.0
var _gun_left := 2.0
var _shots_left := 0
var _crush_left := 0.0
var _turret: Node3D
var _gun: Node3D
var _muzzle := 5.0


func _init(new_model := Model.T90) -> void:
	model = new_model
	is_boss = true
	sight_range = 58.0
	if model == Model.T90:
		display_name = "Xe tăng T-90A (zombie lái)"
		max_health = 3600.0
		armor = 200.0
		soft_ratio = 0.03
		girth = 2.6
		hull_size = Vector3(3.5, 2.3, 6.8)
		hull_center = Vector3(0, 1.2, 0)
		loot = [["javelin", 1], ["ammo_javelin", 4], ["pkm", 1], ["ammo_762", 180], ["heavy_armor", 1], ["riot_helmet", 1], ["grenade_frag", 4], ["medkit", 2]]
	else:
		display_name = "Xe bọc thép BTR (zombie lái)"
		max_health = 2200.0
		armor = 90.0
		soft_ratio = 0.08
		girth = 2.4
		hull_size = Vector3(2.9, 2.4, 7.4)
		hull_center = Vector3(0, 1.3, 0)
		_top_speed = 6.5
		_turn_speed = 0.9
		_turret_speed = 1.4
		_preferred_distance = 20.0
		loot = [["rpg7", 1], ["ammo_rpg", 6], ["ak103", 1], ["ammo_762", 120], ["spas12", 1], ["ammo_12g", 40], ["grenade_gas", 4], ["molotov", 4], ["medkit", 2], ["military_pack", 1]]


func _build() -> void:
	var id := "t90" if model == Model.T90 else "btr"
	_add_part(self, id + "_hull", Vector3.ZERO)
	_turret = _add_part(self, id + "_turret", Vector3(0, 1.55, 0.1) if model == Model.T90 else Vector3(0, 2.2, -0.6))
	_gun = _add_part(_turret, id + "_gun", Vector3(0, 0.38, -1.4) if model == Model.T90 else Vector3(0, 0.25, -0.5))
	_muzzle = 4.7 if model == Model.T90 else 2.3
	_add_zombie_crew(_turret, Vector3(0.55, -0.35, 0.5) if model == Model.T90 else Vector3(0, -0.52, 0.35))
	_sound = Sfx.loop_on(self, "tank_engine", 3.0, 90.0)
	_sound.unit_size = 9.0
	_sound.play()
	_next = node
	global_position = point_of(node)
	rotation.y = base.basis.get_euler().y


func eye() -> Vector3:
	return _turret.global_position + Vector3.UP * 0.7


static func is_road(cell: Vector2i) -> bool:
	if cell.x < 0 or cell.y < 0 or cell.x >= LINES_X.size() or cell.y >= LINES_Z.size():
		return false
	return ROADS_X.has(LINES_X[cell.x]) or ROADS_Z.has(LINES_Z[cell.y])


## Các ngã rẽ đi thẳng tới được từ một điểm.
static func exits_of(cell: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var is_along_road := ROADS_Z.has(LINES_Z[cell.y]) if step.y == 0 else ROADS_X.has(LINES_X[cell.x])
		if is_along_road and is_road(cell + step):
			result.append(cell + step)
	return result


func point_of(cell: Vector2i) -> Vector3:
	return base * Vector3(LINES_X[cell.x], 0.0, LINES_Z[cell.y])


func _act(delta: float) -> void:
	if _sees:
		is_awake = true
		_has_blind_shell = true
	elif is_awake and _lost_seconds > FORGET_SECONDS:
		is_awake = false
	_think_left -= delta
	_retreat_left -= delta
	_ram_rest -= delta
	_ram_left -= delta
	_drive(delta)
	_aim(delta)
	_crush(delta)
	_sound.pitch_scale = 0.85 + _speed / _top_speed * 0.4


func _drive(delta: float) -> void:
	var goal := point_of(_next)
	var to := goal - global_position
	to.y = 0.0
	if is_awake and _think_left <= 0.0 and _next != node:
		_think_left = THINK_INTERVAL * 2.0
		if _step_from(_next) == node:
			# Tình thế đổi giữa đường: lùi lại ngã rẽ vừa qua.
			var back := node
			node = _next
			_next = back
			return
	if to.length() < 0.6:
		if _next == node and is_awake and _think_left > 0.0:
			_speed = move_toward(_speed, 0.0, 4.0 * delta)
			return
		_previous = node
		node = _next
		_next = _choose_next()
		_speed = move_toward(_speed, 0.0, 4.0 * delta) if _next == node else _speed
		return
	# Đứng nguyên một chỗ bắn khi khoảng cách đang vừa ý.
	var wants_stop := is_awake and _sees and _retreat_left <= 0.0 and _ram_left <= 0.0 and absf(global_position.distance_to(_player.global_position) - _preferred_distance) < 6.0
	var angle := angle_difference(rotation.y, atan2(-to.x, -to.z))
	# Đang đánh mà đường ở sau lưng thì chạy lùi, giữ mũi xe về phía địch.
	var is_reversing := is_awake and absf(angle) > PI * 0.6
	if is_reversing:
		angle = angle_difference(rotation.y, atan2(to.x, to.z))
	elif model == Model.BTR and _can_ram(angle):
		_ram_left = RAM_SECONDS
		_ram_rest = RAM_REST
		_player.notified.emit("BTR lao tới húc, tránh sang bên!")
	rotation.y += clampf(angle, -_turn_speed * delta, _turn_speed * delta)
	var wanted := 0.0 if wants_stop or absf(angle) > 0.25 else _top_speed * (0.6 if is_reversing else 1.0 if is_awake else 0.5) * (RAM_SPEED if _ram_left > 0.0 else 1.0)
	wanted = minf(wanted, to.length() * 1.5 + 0.5)
	_speed = move_toward(_speed, wanted, (7.0 if _ram_left > 0.0 else 3.0) * delta)
	global_position += to.normalized() * minf(_speed * delta, to.length()) if absf(angle) < 0.6 else Vector3.ZERO


func _choose_next() -> Vector2i:
	var exits := exits_of(node)
	if is_awake:
		_think_left = THINK_INTERVAL
		return _step_from(node)
	# Tuần tra: không quay đầu trừ khi vào ngõ cụt.
	if exits.size() > 1:
		exits.erase(_previous)
	return exits.pick_random()


## Ngã rẽ kế tiếp trên đường ngắn nhất tới chỗ đứng tốt nhất; chính `start` nếu đang ở đó rồi.
func _step_from(start: Vector2i) -> Vector2i:
	var hops: Dictionary[Vector2i, int] = {start: 0}
	var first: Dictionary[Vector2i, Vector2i] = {start: start}
	var queue: Array[Vector2i] = [start]
	var best := start
	var best_cost := INF
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		var cost := _cost_of(cell) + hops[cell] * HOP_COST
		if cost < best_cost:
			best = cell
			best_cost = cost
		for next in exits_of(cell):
			if not hops.has(next):
				hops[next] = hops[cell] + 1
				first[next] = next if cell == start else first[cell]
				queue.append(next)
	return first[best]


## Chỗ đứng càng thấp điểm càng tốt: vừa tầm, bắn được, khác hướng với xe kia. Lúc rút lui thì ngược lại.
func _cost_of(cell: Vector2i) -> float:
	var point := point_of(cell)
	var distance := point.distance_to(last_seen)
	var is_open := _is_clear(point + Vector3.UP * 2.4, last_seen + Vector3.UP * 1.4)
	if _retreat_left > 0.0:
		return (BLIND_COST * 2.0 if is_open else 0.0) - minf(distance, 60.0) * 0.3
	var cost := absf(distance - _preferred_distance) + (0.0 if is_open else BLIND_COST)
	for other: Node in get_tree().get_nodes_in_group(GROUP):
		if other is ArmoredBoss and other != self and (other as ArmoredBoss).is_awake:
			var theirs := (other as ArmoredBoss).global_position - last_seen
			var mine := point - last_seen
			if absf(Vector2(theirs.x, theirs.z).angle_to(Vector2(mine.x, mine.z))) < SAME_SIDE_ANGLE:
				cost += SAME_SIDE_COST
	return cost


func _can_ram(angle: float) -> bool:
	if not is_awake or not _sees or _ram_rest > 0.0 or _retreat_left > 0.0 or absf(angle) > 0.2:
		return false
	var local := global_transform.affine_inverse() * _player.global_position
	return absf(local.x) < 1.8 and local.z < -5.0 and local.z > -RAM_RANGE


func _on_damaged(amount: float, by: Node3D) -> void:
	super(amount, by)
	if is_wrecked or not _has_smoke or health > max_health * 0.5:
		return
	_has_smoke = false
	_retreat_left = RETREAT_SECONDS
	_think_left = 0.0
	var smoke := Effects.plume(get_parent(), Color(0.7, 0.7, 0.68, 0.85), 3.0, 3.2, 3.5, 40, 0.3)
	smoke.global_position = global_position + Vector3.UP * 1.5
	Sfx.play_at(self, "gas_burst", global_position, 4.0, 0.05, 80.0)
	var tween := smoke.create_tween()
	tween.tween_callback(func() -> void: smoke.emitting = false).set_delay(SMOKE_SECONDS)
	tween.tween_callback(smoke.queue_free).set_delay(4.0)


func _aim(delta: float) -> void:
	var goal_yaw := 0.0
	var goal_pitch := 0.0
	if is_awake:
		var local := global_transform.affine_inverse() * ((_player.global_position if _sees else last_seen) + Vector3.UP * 0.9) - _turret.position - _gun.position
		goal_yaw = atan2(-local.x, -local.z)
		goal_pitch = clampf(atan2(local.y, Vector2(local.x, local.z).length()), -0.18, 0.6)
	var turn := angle_difference(_turret.rotation.y, goal_yaw)
	_turret.rotation.y += clampf(turn, -_turret_speed * delta, _turret_speed * delta)
	_gun.rotation.x = move_toward(_gun.rotation.x, goal_pitch, 0.7 * delta)
	_cannon_left -= delta
	_gun_left -= delta
	# Mới mất dấu thì vẫn bắn vào chỗ vừa thấy: một phát pháo, vài loạt đạn ghìm đầu.
	if not is_awake or not (_sees or _lost_seconds < BLIND_SECONDS) or absf(turn) > deg_to_rad(AIM_DEGREES):
		_warning_left = 0.0
		_shots_left = 0
		return
	if model == Model.T90 and (_sees or _has_blind_shell):
		_work_cannon(delta)
	_work_gun(0.3 if model == Model.BTR else 0.22)


func _work_cannon(delta: float) -> void:
	if _cannon_left > 0.0:
		return
	if _warning_left <= 0.0:
		_warning_left = CANNON_WARNING
		Sfx.play_at(self, "lock_on", eye(), 4.0, 0.0, 90.0)
		return
	_warning_left -= delta
	if _warning_left > 0.0:
		return
	_cannon_left = randf_range(5.5, 7.5)
	var from := _gun.global_transform * Vector3(0, 0, -_muzzle)
	if not _sees:
		_has_blind_shell = false
	var goal := (_player.global_position if _sees else last_seen) + Vector3(randf_range(-0.8, 0.8), 0.6, randf_range(-0.8, 0.8))
	Sfx.play_at(self, "cannon", from, 10.0, 0.05, 220.0)
	Effects.puff(get_parent(), from, Color(1.0, 0.75, 0.4, 0.9), 1.4)
	var shell := Rocket.launch(get_parent(), from, goal - from, self)
	shell.speed = 85.0
	shell.radius = 4.0
	shell.damage = 260.0
	shell.wall_damage = 900.0


# Súng máy: BTR bắn đạn 30 mm từng loạt ngắn, T90 bắn súng đồng trục.
func _work_gun(accuracy: float) -> void:
	if _gun_left > 0.0:
		return
	if _shots_left <= 0:
		_shots_left = 7 if model == Model.BTR else 10
	_shots_left -= 1
	_gun_left = 0.16 if model == Model.BTR else 0.1
	if _shots_left <= 0:
		_gun_left = randf_range(2.0, 3.2)
	var from := _gun.global_transform * Vector3(0, 0, -(_muzzle if model == Model.BTR else 0.6))
	Sfx.play_at(self, "shot_sniper" if model == Model.BTR else "shot_rifle", from, 3.0, 0.05, 130.0)
	if _sees:
		_fire_bullet(from, 11.0 if model == Model.BTR else 5.0, accuracy)
	else:
		_fire_blind(from, last_seen)


# Cán lên những gì ở trước mũi xe.
func _crush(delta: float) -> void:
	_crush_left -= delta
	if _crush_left > 0.0 or _speed < 0.8:
		return
	_crush_left = CRUSH_INTERVAL
	var half := hull_size / 2.0 + Vector3(0.5, 0.0, 0.6)
	for zombie: Node3D in get_tree().get_nodes_in_group(Zombie.GROUP):
		if _is_under(zombie.global_position, half):
			Damageable.find_on(zombie).apply_damage(400.0, self)
	if _is_under(_player.global_position, half):
		_player.receive_hit(22.0)


func _is_under(point: Vector3, half: Vector3) -> bool:
	var local := global_transform.affine_inverse() * point
	return absf(local.x) < half.x and absf(local.z) < half.z and absf(local.y) < 2.0
