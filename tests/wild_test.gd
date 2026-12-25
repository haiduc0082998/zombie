extends "res://tests/test_case.gd"
## Rừng và nông trại: vách đá kín, tải ô khi đi tới, chòi canh leo được, zombie có mặt. Cách chạy: xem README.md.
## Đường đi tới mọi chỗ lục đồ do city_test kiểm tra.

const Builder := preload("res://tools/build_city.gd")
const HOME := Vector2i(-1, 0)
const TRAIL := Vector3(16, 0.05, -150)
const FARM_ROAD := Vector3(170, 0.05, 17)
const TOWER := Vector3(34, 0, -136)

var _chunks: ChunkStreamer


func _scene_path() -> String:
	return "res://scenes/city/city.tscn"


func _run() -> void:
	_chunks = _room.get_node("Chunks")
	_player.stats.set_physics_process(false)
	_test_layout()
	_test_cliffs()
	await _test_visit("rừng", TRAIL)
	await _test_watchtower()
	await _test_visit("nông trại", FARM_ROAD)
	_test_farm()


func _test_layout() -> void:
	_check("thế giới có đủ 75 ô", _chunks.cells.size() == 75)
	for area: Rect2i in [Builder.FOREST_CELLS, Builder.FARM_CELLS]:
		var center := area.get_center()
		_check("vùng %s có trong thế giới, chưa tải lúc bắt đầu, có hình nhìn từ xa" % center, _chunks.cells.has(center)
				and not _chunks.is_loaded(center) and _chunks.has_node("Far_%d_%d" % [center.x, center.y]))


# Mọi cạnh không giáp ô khác đều phải có vách chặn.
func _test_cliffs() -> void:
	var space := _player.get_world_3d().direct_space_state
	var gaps: PackedStringArray = []
	var edges := 0
	for cell in _chunks.cells:
		for step: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if _chunks.cells.has(cell + step):
				continue
			var out := Vector3(step.x, 0, step.y)
			for along: float in [-16.5, -8.0, 0.0, 8.0, 16.5]:
				edges += 1
				var from := Vector3(cell.x, 0, cell.y) * 34.0 + out * 20.0 + out.cross(Vector3.UP) * along + Vector3.UP * 2.0
				var query := PhysicsRayQueryParameters3D.create(from, from + out * 12.0, 1)
				query.hit_from_inside = true
				if space.intersect_ray(query).is_empty():
					gaps.append("%s" % from)
	_check("vách đá kín cả %d điểm quanh bản đồ %s" % [edges, " ".join(gaps.slice(0, 6))], edges > 0 and gaps.is_empty())


func _test_visit(what: String, spot: Vector3) -> void:
	_player.position = spot
	_player.stats.health = 100.0
	var cell := ChunkStreamer.cell_of(spot)
	await _until(func() -> bool: return _chunks.is_loaded(cell) and not _chunks.is_loaded(HOME), 900)
	_check("tới %s thì mở ô ở đó và cất ô nhà" % what, _chunks.is_loaded(cell) and not _chunks.is_loaded(HOME))
	var spawner: ZombieSpawner = _room.get_node("ZombieSpawner")
	# Con còn sót ở vùng trước bị thu dần, nên chỉ đếm con ở gần.
	var near := func() -> int:
		return spawner.get_children().filter(func(zombie: Node3D) -> bool:
			return zombie.global_position.distance_to(_player.global_position) < 70.0 and absf(zombie.global_position.y) < 0.6).size()
	await _until(func() -> bool: return near.call() >= 4, 1200)
	_check("%s có zombie, đứng trên mặt đất (%d con)" % [what, near.call()], near.call() >= 4)


# Đi bộ thật lên hai vế thang của chòi canh.
func _test_watchtower() -> void:
	_room.get_node("ZombieSpawner").process_mode = Node.PROCESS_MODE_DISABLED
	for zombie in get_nodes_in_group("zombies"):
		zombie.process_mode = Node.PROCESS_MODE_DISABLED
	_player.position = TOWER + Vector3(4.95, 0.05, 3.2)
	_player.rotation.y = 0.0
	await _frames(20)
	await _hold("move_forward", 170)
	_check("lên chiếu nghỉ chòi canh (%.1f m)" % _player.position.y, absf(_player.position.y - 3.2) < 0.2)
	_player.rotation.y = PI / 2.0
	await _until(func() -> bool:
		Input.action_press("move_forward")
		return _player.position.x < TOWER.x + 3.35, 90)
	Input.action_release("move_forward")
	_player.rotation.y = PI
	await _hold("move_forward", 170)
	_check("lên tới đỉnh chòi canh (%.1f m)" % _player.position.y, absf(_player.position.y - 6.4) < 0.2)
	var racks := _chunks.chunk_at(ChunkStreamer.cell_of(TOWER)).get_children().filter(func(child: Node) -> bool:
		return child.scene_file_path.ends_with("gun_rack.tscn"))
	_check("giá súng nằm trên đỉnh chòi", racks.size() == 1 and absf(racks[0].global_position.y - 6.4) < 0.1)
	_room.get_node("ZombieSpawner").process_mode = Node.PROCESS_MODE_INHERIT


func _test_farm() -> void:
	var names: PackedStringArray = []
	for chunk in _chunks.get_children():
		for child in chunk.get_children():
			names.append(child.scene_file_path.get_file().get_basename())
	for id: String in ["farmhouse", "barn", "tractor"]:
		_check("nông trại có " + id, names.has(id))


# Máy chủ đường đi nối ô mới ở luồng phụ theo giờ thật, nên mỗi khung hình phải nhường một chút.
func _until(condition: Callable, limit: int) -> void:
	for i in limit:
		if condition.call():
			return
		await physics_frame
		OS.delay_msec(4)
