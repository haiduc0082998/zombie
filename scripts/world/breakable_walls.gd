class_name BreakableWalls
extends StaticBody3D
## Tường phá được của một công trình, chia thành mảng khoảng 1 x 1 m có máu riêng.
## Đoạn còn nguyên giữ một khối duy nhất cho nhẹ; chỉ đoạn bị đánh mới tách thành mảng.
## Cần node con `Mesh` và `Damageable`.

enum Kind { PARTITION, BRICK, SHEET }

const HEALTH: Dictionary[Kind, float] = {Kind.PARTITION: 150.0, Kind.BRICK: 600.0, Kind.SHEET: 250.0}
const PANEL := 1.0
## Mảng mất quá nửa máu thì sẫm màu.
const CRACKED_RATIO := 0.5
const PICK_DISTANCE := 0.6
const HIT_NOISE := 9.0
const HEAVY_NOISE := 15.0
const BREAK_NOISE := 22.0
const DROP_CHANCE := 0.35
const NOTICE_SECONDS := 4.0
const WOOD: ItemData = preload("res://resources/items/wood.tres")
const SCRAP: ItemData = preload("res://resources/items/scrap.tres")

@export var data: WallData

## Khóa là (đoạn, mảng).
var _damage: Dictionary[Vector2i, float] = {}
var _broken: Dictionary[Vector2i, bool] = {}
var _touched: Dictionary[int, bool] = {}
var _dirty: Dictionary[int, bool] = {}
## Shape owner của từng đoạn.
var _owners: Array[PackedInt32Array] = []
## Mảng đỉnh của mesh gốc, chỉ lấy ra khi tường bị đánh lần đầu.
var _arrays: Array = []
var _pieces: MeshInstance3D
var _notice_after := 0

@onready var _mesh: MeshInstance3D = $Mesh


func _ready() -> void:
	# Scene nhà nhúng một bản sao của mesh; lấy bản dùng chung để luôn khớp với `data`.
	_mesh.mesh = data.mesh
	for segment in data.centers.size():
		_owners.append(PackedInt32Array([_add_shape(data.centers[segment], data.sizes[segment])]))
	($Damageable as Damageable).struck.connect(_on_struck)


func save_state() -> Variant:
	return {"damage": Dictionary(_damage), "broken": _broken.keys()} if not _damage.is_empty() else null


func load_state(state: Dictionary) -> void:
	for key: Vector2i in state["damage"]:
		_damage[key] = state["damage"][key]
		_mark_dirty(key.x)
	for key: Vector2i in state["broken"]:
		_broken[key] = true
		get_tree().call_group(ChunkStreamer.GROUP, "rebake_at", to_global(_panel_box(key).get_center()))


func broken_count() -> int:
	return _broken.size()


## Chỗ kẻ đứng ở độ cao `floor_y` nên đập khi bị chắn tại `contact`: ngang ngực, rồi chân, rồi trên đầu.
func best_target(contact: Vector3, floor_y: float) -> Vector3:
	for height: float in [1.4, 0.5, 2.1]:
		var point := Vector3(contact.x, floor_y + height, contact.z)
		if _panel_near(to_local(point), 0.15) != Vector2i(-1, -1):
			return point
	return contact


func _on_struck(point: Vector3, amount: float, is_heavy: bool, by: Node3D) -> void:
	var key := _panel_near(to_local(point), PICK_DISTANCE)
	if key.x < 0:
		return
	var kind: Kind = data.kinds[key.x] as Kind
	_make_noise(point, HEAVY_NOISE if is_heavy else HIT_NOISE)
	if kind == Kind.BRICK and not is_heavy:
		_tell_too_hard(by)
		return
	var before: float = _damage.get(key, 0.0)
	var after := before + amount
	_damage[key] = after
	if after >= HEALTH[kind]:
		_break(key, kind, by)
	elif before < HEALTH[kind] * CRACKED_RATIO and after >= HEALTH[kind] * CRACKED_RATIO:
		_mark_dirty(key.x)


func _break(key: Vector2i, kind: Kind, by: Node3D) -> void:
	Sfx.play_at(self, "smash", to_global(_panel_box(key).get_center()))
	_broken[key] = true
	_mark_dirty(key.x)
	var center := to_global(_panel_box(key).get_center())
	_make_noise(center, BREAK_NOISE)
	_add_debris(center, data.colors[key.x])
	if by is Player and randf() < DROP_CHANCE:
		_drop.call_deferred(center, WOOD if kind == Kind.PARTITION else SCRAP, by)
	get_tree().call_group(ChunkStreamer.GROUP, "rebake_at", center)


# Gom mọi thay đổi trong khung hình rồi dựng lại một lần (súng săn trúng 8 viên cùng lúc).
func _mark_dirty(segment: int) -> void:
	if _dirty.is_empty():
		_refresh.call_deferred()
	_dirty[segment] = true


func _refresh() -> void:
	if _arrays.is_empty():
		_arrays = data.mesh.surface_get_arrays(0)
		_pieces = MeshInstance3D.new()
		add_child(_pieces)
	var vertices: PackedVector3Array = _arrays[Mesh.ARRAY_VERTEX]
	var is_base_changed := false
	for segment in _dirty:
		if not _touched.has(segment):
			_touched[segment] = true
			is_base_changed = true
			# Thu hộp gốc về một điểm; các mảng rời sẽ thế chỗ.
			for i in BoxMesher.VERTICES_PER_BOX:
				vertices[segment * BoxMesher.VERTICES_PER_BOX + i] = data.centers[segment]
		for id in _owners[segment]:
			remove_shape_owner(id)
		var ids := PackedInt32Array()
		for run in _runs(segment, false):
			ids.append(_add_shape(run[0].get_center(), run[0].size))
		_owners[segment] = ids
	_dirty.clear()
	var material := data.mesh.surface_get_material(0)
	if is_base_changed:
		_arrays[Mesh.ARRAY_VERTEX] = vertices
		_mesh.mesh = BoxMesher.from_arrays(_arrays, material)
	var mesher := BoxMesher.new()
	for segment in _touched:
		for run in _runs(segment, true):
			var color := data.colors[segment]
			mesher.add_box(run[0].size, run[0].get_center(), color.darkened(0.35) if run[1] else color)
	_pieces.mesh = mesher.commit(material)


## Các dải mảng liền nhau còn lại: [AABB, có nứt hay không].
func _runs(segment: int, split_cracked: bool) -> Array[Array]:
	var result: Array[Array] = []
	var grid := _grid(segment)
	for row in grid.y:
		var is_open := false
		for column in grid.x:
			var key := Vector2i(segment, row * grid.x + column)
			if _broken.has(key):
				is_open = false
				continue
			var is_cracked: bool = (split_cracked
					and _damage.get(key, 0.0) >= HEALTH[data.kinds[segment] as Kind] * CRACKED_RATIO)
			if is_open and result[-1][1] == is_cracked:
				result[-1][0] = (result[-1][0] as AABB).merge(_panel_box(key))
			else:
				result.append([_panel_box(key), is_cracked])
			is_open = true
	return result


## Số cột và số hàng của đoạn tường.
func _grid(segment: int) -> Vector2i:
	var size := data.sizes[segment]
	return Vector2i(maxi(roundi(maxf(size.x, size.z) / PANEL), 1), maxi(roundi(size.y / PANEL), 1))


func _panel_box(key: Vector2i) -> AABB:
	var grid := _grid(key.x)
	var size := data.sizes[key.x]
	var axis := 0 if size.x >= size.z else 2
	var panel := size
	panel[axis] /= grid.x
	panel.y /= grid.y
	var corner := data.centers[key.x] - size / 2.0
	corner[axis] += panel[axis] * (key.y % grid.x)
	corner.y += panel.y * (key.y / grid.x)
	return AABB(corner, panel)


## Mảng còn nguyên gần điểm (tọa độ cục bộ) nhất; (-1, -1) nếu không có trong tầm.
func _panel_near(point: Vector3, reach: float) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_distance := reach
	for segment in data.centers.size():
		var whole := AABB(data.centers[segment] - data.sizes[segment] / 2.0, data.sizes[segment])
		if _distance(whole, point) > best_distance:
			continue
		var grid := _grid(segment)
		for panel in grid.x * grid.y:
			var key := Vector2i(segment, panel)
			if _broken.has(key):
				continue
			var distance := _distance(_panel_box(key), point)
			if distance < best_distance:
				best = key
				best_distance = distance
	return best


func _distance(box: AABB, point: Vector3) -> float:
	return point.distance_to(point.clamp(box.position, box.end))


func _add_shape(center: Vector3, size: Vector3) -> int:
	var shape := BoxShape3D.new()
	shape.size = size
	var id := create_shape_owner(self)
	shape_owner_set_transform(id, Transform3D(Basis.IDENTITY, center))
	shape_owner_add_shape(id, shape)
	return id


func _make_noise(point: Vector3, radius: float) -> void:
	get_tree().call_group("zombies", "hear_noise", point, radius)


func _tell_too_hard(by: Node3D) -> void:
	var player := by as Player
	if (player == null or player.weapon.equipped == null or not player.weapon.equipped.is_melee
			or Time.get_ticks_msec() < _notice_after):
		return
	_notice_after = Time.get_ticks_msec() + int(NOTICE_SECONDS * 1000.0)
	player.notified.emit("Tường gạch cứng quá, cần rìu hoặc búa tạ")


func _add_debris(center: Vector3, color: Color) -> void:
	var chunk := BoxMesh.new()
	chunk.size = Vector3(0.16, 0.11, 0.13)
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	chunk.material = material
	var debris := CPUParticles3D.new()
	debris.mesh = chunk
	debris.amount = 14
	debris.one_shot = true
	debris.explosiveness = 1.0
	debris.lifetime = 0.9
	debris.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	debris.emission_box_extents = Vector3.ONE * 0.35
	debris.spread = 180.0
	debris.initial_velocity_min = 0.8
	debris.initial_velocity_max = 2.4
	debris.angular_velocity_max = 300.0
	add_child(debris)
	debris.global_position = center
	debris.create_tween().tween_callback(debris.queue_free).set_delay(1.2)


# Rơi xuống sàn ở phía người phá.
func _drop(center: Vector3, item: ItemData, by: Node3D) -> void:
	if not is_instance_valid(by) or not is_inside_tree():
		return
	var side := by.global_position - center
	side.y = 0.0
	var from := center + side.limit_length(0.6)
	var ground := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 6.0, 1))
	if ground:
		Pickup.spawn(get_parent(), item, 1, ground.position)
