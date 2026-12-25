class_name ChunkStreamer
extends Node3D
## Chia thế giới thành ô 34 x 34 m, chỉ giữ các ô quanh người chơi trong cây cảnh.
## Ô đi xa được cất nguyên trạng (không giải phóng), nên tủ đã lục, tường đã phá... vẫn y như cũ khi quay lại.
## Ô có công trình của người chơi hoặc thành viên cộng đồng luôn được giữ.
## Mọi tọa độ ô ở đây là chỗ trong thế giới đang chơi; WorldLayout cho biết ô dựng sẵn nào nằm ở đó.

## Ô vừa vào thế giới lần đầu.
signal chunk_created(chunk: Node3D)

const GROUP := "chunk_streamer"
const SIZE := 34.0
const SCENE_PATH := "res://scenes/city/chunks/chunk_%d_%d.tscn"
## Khoảng cách từ người chơi tới mép ô. Phải xa hơn tầm thả và thu zombie của ZombieSpawner.
const LOAD_DISTANCE := 64.0
const UNLOAD_DISTANCE := 80.0
## Gần chừng này mà chưa có thì tải ngay, chấp nhận khựng (chỉ xảy ra khi dịch chuyển tức thời).
const URGENT_DISTANCE := 12.0
const CHECK_INTERVAL := 0.2
const BAKE_DELAY := 0.4
const BAKE_GROUP := "nav_bake"
## Xe đỗ sát ranh giới của ô bên cạnh cũng phải tính khi nướng lại đường đi.
const BAKE_MARGIN := 5.0

@export var cells: Array[Vector2i] = []

## Bật để giữ toàn bộ thế giới, dùng cho test.
var keep_everything := false

var _layout: WorldLayout
var _loaded: Dictionary[Vector2i, Node3D] = {}
var _stored: Dictionary[Vector2i, Node3D] = {}
var _requested: Dictionary[Vector2i, bool] = {}
var _bake_after: Dictionary[Vector2i, float] = {}
var _is_baking := false
var _is_started := false
var _time := 0.0
var _check_left := 0.0


static func cell_of(point: Vector3) -> Vector2i:
	return Vector2i(roundi(point.x / SIZE), roundi(point.z / SIZE))


## Ô đang mở của một ô dựng sẵn; null nếu nó chưa ở trong thế giới lúc này.
func chunk_from(source: Vector2i) -> Node3D:
	return chunk_at(_layout.slot_of(source))


## Từ điểm tới mép ô, 0 nếu đang ở trong.
static func distance_to_cell(cell: Vector2i, point: Vector3) -> float:
	return maxf(maxf(absf(point.x - cell.x * SIZE), absf(point.z - cell.y * SIZE)) - SIZE / 2.0, 0.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for chunk: Node3D in _stored.values():
			chunk.free()


## Xếp hình nhìn từ xa theo bố cục, tải ngay các ô quanh người chơi rồi bắt đầu theo dõi.
func start(layout: WorldLayout) -> void:
	_layout = layout
	for cell in cells:
		var far := _far_of(cell)
		if far:
			far.transform = layout.transform_of(layout.source_of(cell))
	add_to_group(GROUP)
	_is_started = true
	var center := _center()
	for cell in cells:
		if not _loaded.has(cell) and distance_to_cell(cell, center) < LOAD_DISTANCE:
			_attach(cell)


## Mở và giữ mọi ô, hoặc chỉ các ô trong `area`. Dùng cho test.
func load_everything(area := Rect2i()) -> void:
	keep_everything = true
	for cell in cells:
		if (area.has_area() and not area.has_point(cell)):
			continue
		if not _loaded.has(cell):
			_attach(cell)


func is_loaded(cell: Vector2i) -> bool:
	return _loaded.has(cell)


## null nếu ô không ở trong thế giới lúc này.
func chunk_at(cell: Vector2i) -> Node3D:
	return _loaded.get(cell)


func is_baking() -> bool:
	return _is_baking or not _bake_after.is_empty()


## Tường ở điểm này vừa đổi: tính lại đường đi của ô, gom các lần phá gần nhau.
func rebake_at(point: Vector3) -> void:
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var cell := cell_of(point + Vector3(x, 0.0, z))
			if cells.has(cell):
				_bake_after[cell] = _time + BAKE_DELAY


func _physics_process(delta: float) -> void:
	if not _is_started:
		return
	_time += delta
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_INTERVAL
		_adopt_members()
		_stream()
	_start_next_bake()


func _center() -> Vector3:
	var player: Node3D = get_tree().get_first_node_in_group("player")
	return player.global_position if player else Vector3.ZERO


# Mỗi nhịp chỉ đưa vào hoặc cất đi một ô để không giật hình.
func _stream() -> void:
	var center := _center()
	var kept := _kept_cells()
	var next := Vector2i.ZERO
	var next_distance := INF
	for cell in cells:
		var distance := distance_to_cell(cell, center)
		if _loaded.has(cell) or not (distance < LOAD_DISTANCE or kept.has(cell)):
			continue
		if distance < URGENT_DISTANCE:
			_attach(cell)
		elif _is_ready(cell) and distance < next_distance:
			next = cell
			next_distance = distance
	if next_distance < INF:
		_attach(next)
		return
	if keep_everything:
		return
	for cell: Vector2i in _loaded.keys():
		if distance_to_cell(cell, center) > UNLOAD_DISTANCE and not kept.has(cell):
			_detach(cell)
			return


func _kept_cells() -> Dictionary[Vector2i, bool]:
	var result: Dictionary[Vector2i, bool] = {}
	for piece: Node in get_tree().get_nodes_in_group(BuildingPiece.GROUP):
		result[cell_of((piece.get_parent() as Node3D).global_position)] = true
	for member: Node3D in get_tree().get_nodes_in_group(Community.MEMBERS):
		result[cell_of(member.global_position)] = true
	return result


# Người đã gia nhập thì không thuộc về ô nào nữa, để không bị cất theo ô cũ.
func _adopt_members() -> void:
	for member: Node3D in get_tree().get_nodes_in_group(Community.MEMBERS):
		if is_ancestor_of(member):
			member.reparent(get_parent())


func _path(cell: Vector2i) -> String:
	var source := _layout.source_of(cell)
	return SCENE_PATH % [source.x, source.y]


# Đã cất sẵn hoặc đọc xong từ đĩa; nếu chưa thì bắt đầu đọc ngầm.
func _is_ready(cell: Vector2i) -> bool:
	if _stored.has(cell):
		return true
	if not _requested.has(cell):
		_requested[cell] = true
		ResourceLoader.load_threaded_request(_path(cell))
		return false
	return ResourceLoader.load_threaded_get_status(_path(cell)) != ResourceLoader.THREAD_LOAD_IN_PROGRESS


func _attach(cell: Vector2i) -> void:
	var chunk: Node3D = _stored.get(cell)
	var is_new := chunk == null
	if is_new:
		var scene: PackedScene = (ResourceLoader.load_threaded_get(_path(cell)) if _requested.has(cell)
				else load(_path(cell)))
		_requested.erase(cell)
		chunk = scene.instantiate()
		chunk.transform = _layout.transform_of(_layout.source_of(cell))
	_stored.erase(cell)
	_loaded[cell] = chunk
	add_child(chunk)
	_show_far(cell, false)
	if is_new:
		chunk_created.emit(chunk)


func _detach(cell: Vector2i) -> void:
	var chunk := _loaded[cell]
	# Ai đã đi lạc sang ô khác còn đang mở thì ở lại ô đó.
	for child in chunk.get_children():
		if child is CharacterBody3D:
			var other := chunk_at(cell_of(child.global_position))
			if other and other != chunk:
				child.reparent(other)
	_loaded.erase(cell)
	_stored[cell] = chunk
	remove_child(chunk)
	_show_far(cell, true)


# Khối đơn giản thế chỗ ô chưa tải để nhìn từ xa.
func _show_far(cell: Vector2i, is_shown: bool) -> void:
	var far := _far_of(cell)
	if far:
		far.visible = is_shown


func _far_of(cell: Vector2i) -> Node3D:
	var source := _layout.source_of(cell)
	return get_node_or_null("Far_%d_%d" % [source.x, source.y])


func _start_next_bake() -> void:
	if _is_baking:
		return
	for cell in _bake_after:
		if _bake_after[cell] <= _time and _loaded.has(cell):
			_bake_after.erase(cell)
			_bake(cell)
			return


# Gom hình khối ở luồng chính, nướng ở luồng phụ, xong thì thay navmesh của ô.
func _bake(cell: Vector2i) -> void:
	_is_baking = true
	var region: NavigationRegion3D = _loaded[cell].get_node("Navigation")
	var mesh: NavigationMesh = region.navigation_mesh.duplicate()
	mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_EXPLICIT
	mesh.geometry_source_group_name = BAKE_GROUP
	var bodies: Array[Node] = get_tree().get_nodes_in_group("nav_source").filter(func(body: Node3D) -> bool:
		return (not is_ancestor_of(body) or _loaded[cell].is_ancestor_of(body)
				or distance_to_cell(cell, body.global_position) < BAKE_MARGIN))
	for body in bodies:
		body.add_to_group(BAKE_GROUP)
	var source := NavigationMeshSourceGeometryData3D.new()
	# Navmesh của ô nằm trong hệ tọa độ của ô, ô thì có thể đã dời và xoay.
	NavigationServer3D.parse_source_geometry_data(mesh, source, _loaded[cell])
	for body in bodies:
		body.remove_from_group(BAKE_GROUP)
	NavigationServer3D.bake_from_source_geometry_data_async(mesh, source, _on_baked.bind(region, mesh))


func _on_baked(region: NavigationRegion3D, mesh: NavigationMesh) -> void:
	_is_baking = false
	if is_instance_valid(region):
		region.navigation_mesh = mesh
