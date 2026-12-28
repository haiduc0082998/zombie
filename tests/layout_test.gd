extends "res://tests/test_case.gd"
## Bản đồ xáo trộn mỗi lần chơi: xếp đúng, mọi nơi vẫn đi tới được, phá tường ở ô đã xoay vẫn mở đường.
## Chọn bản đồ để thử: thêm `-- 1234` vào cuối lệnh. Thử cả thế giới nên lâu; thêm tên phần để chia ra chạy song song:
## `-- 7 links`, `-- 7 loot`, `-- 7 spawns`. Không ghi phần nào thì chạy hết. Cách chạy: xem README.md.

const CORNER := Vector3(14.8, 0.05, 13.5)
const DEFAULT_SEED := 7

var _chunks: ChunkStreamer
var _map: RID
var _result := NavigationPathQueryResult3D.new()


func _scene_path() -> String:
	return "res://scenes/city/city.tscn"


func _map_seed() -> int:
	var wanted := OS.get_cmdline_user_args()
	return wanted[0].to_int() if not wanted.is_empty() else DEFAULT_SEED


func _run() -> void:
	_chunks = _room.get_node("Chunks")
	_map = _player.get_world_3d().navigation_map
	_player.stats.set_physics_process(false)
	_test_layouts()
	_test_start()
	# Dừng game để không ai rời chỗ; máy chủ đường đi vẫn chạy.
	paused = true
	# Nối đường đi ngay trong luồng chính, khỏi chờ và không hỏi đường lúc bản đồ đang đổi dở.
	# Các ô mở sẵn lúc vào game vẫn đang nối dở ở luồng phụ nên phải chờ chúng xong đã.
	for i in 100:
		await physics_frame
		OS.delay_msec(10)
	NavigationServer3D.map_set_use_async_iterations(_map, false)
	for region in NavigationServer3D.map_get_regions(_map):
		NavigationServer3D.region_set_use_async_iterations(region, false)
	_chunks.load_everything()
	for region in NavigationServer3D.map_get_regions(_map):
		NavigationServer3D.region_set_use_async_iterations(region, false)
	await _frames(5)
	var parts := OS.get_cmdline_user_args().slice(1)
	if parts.is_empty() or parts.has("links"):
		_test_links()
		await _test_hole()
	if parts.is_empty() or parts.has("loot"):
		_test_loot()
	if parts.is_empty() or parts.has("spawns"):
		_test_spawns()
	paused = false


func _test_layouts() -> void:
	var bad: PackedStringArray = []
	var seen: Dictionary[String, bool] = {}
	for number in 200:
		var layout := WorldLayout.new(number)
		var used: Dictionary[Vector2i, bool] = {}
		var key := ""
		for cell in _chunks.cells:
			var slot := layout.slot_of(cell)
			used[slot] = true
			key += str(slot)
			var center := layout.transform_of(cell) * (Vector3(cell.x, 0, cell.y) * 34.0)
			if not center.is_equal_approx(Vector3(slot.x, 0, slot.y) * 34.0) or layout.source_of(slot) != cell or not _chunks.cells.has(slot):
				bad.append("%d: ô %s" % [number, cell])
				break
		if used.size() != 225 or WorldLayout.new(number).slot_of(Vector2i(6, 1)) != layout.slot_of(Vector2i(6, 1)):
			bad.append("%d: thiếu ô hoặc không lặp lại được" % number)
		seen[key] = true
		for area in WorldLayout.DESERT + WorldLayout.PLAINS:
			var is_dry := Vector2(layout.area_slot(area)).dot(layout.desert_direction) > 0.0
			if is_dry != WorldLayout.DESERT.has(area):
				bad.append("%d: vùng %s sai nửa" % [number, area])
	_check("200 bản đồ: đủ 225 ô, nửa sa mạc nửa đồng bằng, cùng số thì cùng bản đồ %s" % " ".join(bad.slice(0, 4)), bad.is_empty())
	_check("không bản đồ nào giống nhau (%d)" % seen.size(), seen.size() == 200)
	_check("số 0 giữ nguyên như lúc dựng", _chunks.cells.all(func(cell: Vector2i) -> bool: return WorldLayout.new(0).slot_of(cell) == cell))


func _test_start() -> void:
	var tower := _chunks.chunk_from(Vector2i(-1, 0)).get_node("HomeTower") as Node3D
	var offset := _player.global_position - tower.global_position
	_check("người chơi vẫn bắt đầu trong căn hộ (%s)" % offset, absf(offset.x) < 7.0 and absf(offset.z) < 6.0 and offset.y > 9.0)
	var city := _room as City
	_check("bản đồ nhỏ vẽ đúng chỗ chung cư", city.footprints.any(func(rect: Rect2) -> bool:
		return rect.get_center().distance_to(Vector2(tower.global_position.x, tower.global_position.z)) < 1.5))


# Đi được giữa mọi cặp ô cạnh nhau, tức là khắp bản đồ.
func _test_links() -> void:
	var cut := _cut_links()
	_check("bản đồ %d: mọi ô nối với các ô bên cạnh %s" % [_map_seed(), " ".join(cut.slice(0, 6))], cut.is_empty())


func _cut_links() -> PackedStringArray:
	var cut: PackedStringArray = []
	for cell in _chunks.cells:
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			if _chunks.cells.has(cell + step) and not _reaches(_corner(cell + step), _corner(cell)):
				cut.append("%s-%s" % [cell, cell + step])
	return cut


func _test_loot() -> void:
	var stuck: PackedStringArray = []
	var count := 0
	for cell in _chunks.cells:
		for body: Node3D in _chunks.chunk_at(cell).find_children("*", "StaticBody3D", true, false):
			if "is_searched" in body:
				count += 1
				if not _can_search(body, _corner(cell)):
					stuck.append("%s %s/%s" % [cell, body.get_parent().name, body.name])
	_check("đi được tới cả %d chỗ lục đồ %s" % [count, " ".join(stuck.slice(0, 8))], stuck.is_empty())


func _test_spawns() -> void:
	var lost: Array[Vector3] = []
	var points := (_room.get_node("ZombieSpawner") as ZombieSpawner).points
	for point in points:
		var ground := NavigationServer3D.map_get_closest_point(_map, point)
		if ground.distance_to(point) > 2.5 or not _reaches(ground, _corner(ChunkStreamer.cell_of(point))):
			lost.append(point.round())
	_check("cả %d điểm zombie đều đi ra được %s" % [points.size(), lost.slice(0, 6)], points.size() > 1000 and lost.is_empty())


# Phá tường một căn nhà ở vùng đã xoay: navmesh nướng lại phải khớp chỗ mới.
func _test_hole() -> void:
	var layout := (_room as City).layout
	var suburb: Array = _chunks.cells.filter(func(cell: Vector2i) -> bool:
		return WorldLayout.area_of(layout.source_of(cell)) == Vector2i(1, 1))
	var house: Node3D = null
	for cell: Vector2i in suburb:
		for child in _chunks.chunk_at(cell).get_children():
			if house == null and child.scene_file_path.contains("house_"):
				house = child
	var walls: BreakableWalls = house.get_node("Walls")
	var region: NavigationRegion3D = house.get_parent().get_node("Navigation")
	var before := region.navigation_mesh
	var size := (house.get_node("Mesh") as MeshInstance3D).mesh.get_aabb().size
	for height: float in [0.5, 1.5]:
		(walls.get_node("Damageable") as Damageable).apply_damage_at(house.global_transform * Vector3(-size.x / 2.0 + 0.3, height, 0.0), 1000.0, _player, -1.0, true)
	_chunks.rebake_at(house.global_position)
	paused = false
	for i in 600:
		if region.navigation_mesh != before:
			break
		await physics_frame
		OS.delay_msec(4)
	paused = true
	var ratio := region.navigation_mesh.get_polygon_count() / float(before.get_polygon_count())
	_check("nướng lại ô đã xoay ra đúng chỗ (%.2f lần số mặt cũ)" % ratio, region.navigation_mesh != before and ratio > 0.8 and ratio < 1.3)


func _corner(slot: Vector2i) -> Vector3:
	var layout := (_room as City).layout
	var source := layout.source_of(slot)
	return layout.transform_of(source) * (Vector3(source.x, 0, source.y) * 34.0 + CORNER)


func _can_search(container: Node3D, hub: Vector3) -> bool:
	for offset: Vector3 in [Vector3(0, 0, 1.1), Vector3(0, 0, -1.1), Vector3(1.5, 0, 0), Vector3(-1.5, 0, 0), Vector3(2.3, 0, 0), Vector3(-2.3, 0, 0)]:
		if _reaches(container.global_transform * offset, hub, 0.7):
			return true
	return false


func _reaches(goal: Vector3, from: Vector3, reach := 0.8) -> bool:
	# Chỉ tìm quanh đây, không thì mỗi chỗ kẹt phải dò hết cả bản đồ.
	var query := NavigationPathQueryParameters3D.new()
	query.map = _map
	query.start_position = from
	query.target_position = goal
	query.path_search_max_distance = 150.0
	NavigationServer3D.query_path(query, _result)
	var path := _result.path
	return not path.is_empty() and path[-1].distance_to(goal) <= reach
