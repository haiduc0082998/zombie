extends "res://tests/test_case.gd"
## Từng vùng ngoài thành phố: đi được từ thành phố tới, mọi chỗ lục đồ và điểm zombie đều tới được, đủ công trình.
## Chạy hết các vùng, hoặc chỉ vài vùng: thêm `-- forest farm` vào cuối lệnh. Cách chạy: xem README.md.

const Builder := preload("res://tools/build_city.gd")
const START := Vector3(7, 0, 8)
## Vùng: [các ô, vùng đi qua để tới, công trình phải có].
const REGIONS: Dictionary[String, Array] = {
	"forest": [Builder.FOREST_CELLS, "", ["cabin", "wood_pile", "gun_rack"]],
	"farm": [Builder.FARM_CELLS, "", ["farmhouse", "barn", "tractor"]],
	"airport": [Builder.AIRPORT_CELLS, "", ["hangar", "terminal", "cargo"]],
	"industry": [Builder.INDUSTRY_CELLS, "", ["factory", "warehouse", "truck", "cargo"]],
	"quarry": [Builder.QUARRY_CELLS, "forest", ["site_office", "truck", "raider"]],
	"swamp": [Builder.SWAMP_CELLS, "forest", ["hut", "safe"]],
	"military": [Builder.MILITARY_CELLS, "airport", ["armory", "barracks", "lab", "tank", "soldier_zombie"]],
	"suburb": [Builder.SUBURB_CELLS, "industry", ["house_0", "house_1", "house_2", "church", "school", "market", "clinic", "grocery"]],
}

var _map: RID
var _chunks: ChunkStreamer


func _scene_path() -> String:
	return "res://scenes/city/city.tscn"


func _run() -> void:
	_chunks = _room.get_node("Chunks")
	_map = _player.get_world_3d().navigation_map
	# Dừng game để không ai rời chỗ; máy chủ đường đi vẫn chạy.
	paused = true
	_chunks.load_everything(Builder.CITY_CELLS)
	var wanted := OS.get_cmdline_user_args()
	for id in REGIONS:
		if wanted.is_empty() or id in wanted:
			await _test_region(id)
	paused = false


func _test_region(id: String) -> void:
	var area: Rect2i = REGIONS[id][0]
	var via: String = REGIONS[id][1]
	# Tìm đường một lần quá xa thì máy chủ bỏ cuộc, nên đi từng chặng qua giữa mỗi vùng.
	var stops: Array[Vector3] = [START]
	if via:
		_chunks.load_everything(REGIONS[via][0])
		stops.append(_hub(REGIONS[via][0]))
	stops.append(_hub(area))
	_chunks.load_everything(area)
	var hub := stops[-1]
	var corners: Array[Vector3] = []
	for cell in _chunks.cells:
		if area.has_point(cell):
			corners.append(_corner(cell))
	var gate := Time.get_ticks_msec() + 45000
	while Time.get_ticks_msec() < gate and not (_is_linked(stops) and corners.all(_reaches.bind(hub))):
		for i in 10:
			await physics_frame
			OS.delay_msec(5)
	_check("%s: đi được từ thành phố tới" % id, _is_linked(stops))
	var cut := corners.filter(func(corner: Vector3) -> bool: return not _reaches(corner, hub))
	_check("%s: mọi ô nối với nhau %s" % [id, cut], cut.is_empty())

	var stuck: PackedStringArray = []
	var count := 0
	var names: Dictionary[String, bool] = {}
	for cell in _chunks.cells:
		if not area.has_point(cell):
			continue
		var chunk := _chunks.chunk_at(cell)
		for child in chunk.get_children():
			names[child.scene_file_path.get_file().get_basename()] = true
		for body: Node3D in chunk.find_children("*", "StaticBody3D", true, false):
			if "is_searched" in body:
				count += 1
				if not _can_search(body, hub):
					stuck.append("%s/%s" % [body.get_parent().name, body.name])
	_check("%s: đi được tới cả %d chỗ lục đồ %s" % [id, count, " ".join(stuck.slice(0, 12))], count >= 15 and stuck.is_empty())
	var missing: Array = REGIONS[id][2].filter(func(needed: String) -> bool: return not names.has(needed))
	_check("%s: đủ công trình, thiếu %s" % [id, missing], missing.is_empty())

	var lost: Array[Vector3] = []
	var points := 0
	for point in (_room.get_node("ZombieSpawner") as ZombieSpawner).points:
		if area.has_point(ChunkStreamer.cell_of(point)):
			points += 1
			var ground := NavigationServer3D.map_get_closest_point(_map, point)
			if ground.distance_to(point) > 2.5 or not _reaches(ground, hub):
				lost.append(point.round())
	_check("%s: cả %d điểm zombie đều đi ra được %s" % [id, points, lost.slice(0, 8)], points >= 25 and lost.is_empty())


func _corner(cell: Vector2i) -> Vector3:
	return Vector3(cell.x * 34 + 14.8, 0.05, cell.y * 34 + 13.5)


func _hub(area: Rect2i) -> Vector3:
	return _corner(area.get_center())


func _is_linked(stops: Array[Vector3]) -> bool:
	for i in stops.size() - 1:
		if not _reaches(stops[i + 1], stops[i]):
			return false
	return true


func _can_search(container: Node3D, hub: Vector3) -> bool:
	for offset: Vector3 in [Vector3(0, 0, 1.1), Vector3(0, 0, -1.1), Vector3(1.5, 0, 0), Vector3(-1.5, 0, 0), Vector3(2.3, 0, 0), Vector3(-2.3, 0, 0)]:
		if _reaches(container.global_transform * offset, hub, 0.7):
			return true
	return false


func _reaches(goal: Vector3, from: Vector3, reach := 0.8) -> bool:
	var path := NavigationServer3D.map_get_path(_map, from, goal, true)
	return not path.is_empty() and path[-1].distance_to(goal) <= reach
