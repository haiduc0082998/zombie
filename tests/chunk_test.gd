extends "res://tests/test_case.gd"
## Tải và cất ô thế giới, ghi nhớ thay đổi, tính lại đường đi khi thủng tường. Cách chạy: xem README.md.

const HOME := Vector2i(-1, 0)
const FAR_CORNER := Vector3(68, 0.05, -68)

var _chunks: ChunkStreamer


func _scene_path() -> String:
	return "res://scenes/city/city.tscn"


func _run() -> void:
	_chunks = _room.get_node("Chunks")
	_room.get_node("ZombieSpawner").free()
	_player.stats.set_physics_process(false)
	_check("ô ở xa chưa được tải", not _chunks.is_loaded(Vector2i(2, 0)) and _chunks.is_loaded(HOME))
	_check("ô chưa tải có hình nhìn từ xa", (_chunks.get_node("Far_2_0") as Node3D).visible
			and not (_chunks.get_node("Far_-1_0") as Node3D).visible)
	await _test_hole_in_navigation()
	await _test_memory()
	await _test_base_stays()


# Phá tường ngoài tầng trệt: zombie phải tìm được đường qua lỗ mới.
func _test_hole_in_navigation() -> void:
	var tower: Node3D = _chunks.chunk_at(HOME).get_node("HomeTower")
	# Tường bên trái, giữa hai cửa sổ, z = -0.5 nằm trong hành lang.
	var outside := tower.global_position + Vector3(-8.6, 0.05, 0.0)
	var inside := tower.global_position + Vector3(-6.2, 0.05, 0.0)
	await _until(func() -> bool: return _path_length(outside, inside) < INF, 300)
	var before := _path_length(outside, inside)
	var walls: BreakableWalls = tower.get_node("Walls")
	for z: float in [-0.5, 0.5]:
		for height: float in [0.5, 1.5]:
			(walls.get_node("Damageable") as Damageable).apply_damage_at(
					tower.global_position + Vector3(-7.5, height, z), 1000.0, _player, -1.0, true)
	_check("vỡ các mảng tường (%d)" % walls.broken_count(), walls.broken_count() >= 2)
	await _until(func() -> bool: return _path_length(outside, inside) < 4.0, 600)
	var after := _path_length(outside, inside)
	_check("đường đi qua lỗ mới (%.1f m, trước là %.1f m)" % [after, before], before > 6.0 and after < 4.0)


func _test_memory() -> void:
	var chunk := _chunks.chunk_at(HOME)
	var tower: Node3D = chunk.get_node("HomeTower")
	var broken: int = tower.get_node("Walls").broken_count()
	var fridge: Node3D = tower.get_node("Fridge")
	fridge.get_node("Interactable").interact(_player)
	_player._set_inventory_open(false)
	chunk.get_node("Backpack").free()
	var stock: Inventory = fridge.get_node("Inventory")
	stock.add(load("res://resources/items/wood.tres"), 3)
	var wood := stock.total_of(load("res://resources/items/wood.tres"))
	var start := _player.position

	_player.position = FAR_CORNER
	await _until(func() -> bool: return not _chunks.is_loaded(HOME) and _chunks.is_loaded(Vector2i(2, 0)), 900)
	_check("đi xa thì cất ô cũ, mở ô mới", not _chunks.is_loaded(HOME) and _chunks.is_loaded(Vector2i(2, 0)))
	_check("ô đã cất hiện hình nhìn từ xa", (_chunks.get_node("Far_-1_0") as Node3D).visible)
	_check("ô đã cất không còn chạy", not chunk.is_inside_tree() and get_nodes_in_group("doors").all(
			func(door: Node) -> bool: return not chunk.is_ancestor_of(door)))

	_player.position = start
	await _until(func() -> bool: return _chunks.is_loaded(HOME), 60)
	_check("quay lại đúng ô cũ", _chunks.chunk_at(HOME) == chunk)
	_check("lỗ tường, tủ đã lục và đồ đã nhặt vẫn y nguyên", tower.get_node("Walls").broken_count() == broken
			and fridge.is_searched and stock.total_of(load("res://resources/items/wood.tres")) == wood
			and not chunk.has_node("Backpack"))
	await _frames(10)
	var from := tower.global_position + Vector3(-8.6, 0.05, 0.0)
	_check("đường đi qua lỗ cũng còn", _path_length(from, from + Vector3(2.4, 0, 0)) < 4.0)


# Căn cứ và người đã gia nhập phải tiếp tục hoạt động khi người chơi đi xa.
func _test_base_stays() -> void:
	var bed: Node3D = load("res://scenes/buildings/bed.tscn").instantiate()
	_room.add_child(bed)
	bed.global_position = Vector3(-34, 0.05, 11)
	var survivor: Node3D = null
	for person: Node3D in get_nodes_in_group("survivors"):
		if _chunks.is_ancestor_of(person):
			survivor = person
			break
	survivor.set("bed", bed)
	survivor.add_to_group(Community.MEMBERS)
	survivor.global_position = Vector3(-34, 0.05, 13)
	_player.position = FAR_CORNER
	await _frames(400)
	_check("ô có căn cứ không bị cất", _chunks.is_loaded(HOME))
	_check("thành viên không bị cất theo ô cũ", survivor.is_inside_tree() and not _chunks.is_ancestor_of(survivor))
	bed.free()
	survivor.free()
	await _until(func() -> bool: return not _chunks.is_loaded(HOME), 300)
	_check("hết căn cứ thì ô được cất", not _chunks.is_loaded(HOME))


func _until(condition: Callable, limit: int) -> void:
	for i in limit:
		if condition.call():
			return
		await physics_frame


## INF nếu không có đường.
func _path_length(from: Vector3, to: Vector3) -> float:
	var path := NavigationServer3D.map_get_path(_player.get_world_3d().navigation_map, from, to, true)
	if path.is_empty() or path[-1].distance_to(to) > 0.8 or path[0].distance_to(from) > 0.8:
		return INF
	var length := 0.0
	for i in path.size() - 1:
		length += path[i].distance_to(path[i + 1])
	return length
