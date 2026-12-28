class_name Builder
extends Node3D
## Chế độ xây: hiện hình xem trước, kiểm tra chỗ đặt, đặt và tháo dỡ công trình.

## data = null khi thoát chế độ xây.
signal mode_changed(data: BuildingData)
signal notified(text: String)

const REACH := 5.0
const GRID := 0.25
const ROTATION_STEP := PI / 4.0
## Cho phép chồng lấn chút ít để ghép góc hàng rào.
const OVERLAP_MARGIN := 0.12
const MAX_GROUND_STEP := 0.15
const WORLD_MASK := 1
## world, player, item và enemy.
const BLOCKING_MASK := 1 | 2 | 4 | 8
const REFUND_RATIO := 0.5
## Đồ có sẵn đã rời khỏi ô gốc; SaveGame lưu riêng những món này.
const MOVED := "moved_furniture"
## Dài hơn thế này thì không nhấc nổi (xe hỏng, thùng hàng).
const MAX_CARRY_LENGTH := 2.5
## Đặt đồ có sẵn sát tường được hơn công trình.
const CARRY_GRID := 0.05
const CARRY_DISTANCE := 40.0
const ITEM_MASK := 4
const COLOR_OK := Color(0.3, 0.9, 0.4, 0.5)
const COLOR_BAD := Color(0.95, 0.25, 0.2, 0.5)

@export var catalog: Array[BuildingData] = []

var current: BuildingData
var can_place := false
## Món đang bê đi chỗ khác; null nếu đang xây mới.
var carried: Node3D

var _player: Player
var _angle := 0.0
## Tâm chỗ chiếm so với gốc của món đồ.
var _center := Vector3.ZERO
var _layers: Dictionary[CollisionObject3D, int] = {}
var _material := StandardMaterial3D.new()

@onready var _ghost: MeshInstance3D = $Ghost


func _ready() -> void:
	_player = get_parent()
	_ghost.top_level = true
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost.material_override = _material


func _physics_process(_delta: float) -> void:
	if carried and not _can_keep_carrying():
		cancel()
	if current:
		_update_ghost()


func start(data: BuildingData) -> void:
	_put_back()
	_center = Vector3.ZERO
	_show_ghost(data)


func _show_ghost(data: BuildingData) -> void:
	current = data
	_ghost.mesh = data.mesh
	# Mặt trước công trình quay về phía người chơi.
	_angle = snappedf(_player.rotation.y, ROTATION_STEP)
	_update_ghost()
	mode_changed.emit(data)


func cancel() -> void:
	if current == null:
		return
	current = null
	_put_back()
	_ghost.hide()
	mode_changed.emit(null)


func rotate_ghost() -> void:
	_angle = wrapf(_angle + ROTATION_STEP, -PI, PI)


## Đặt công trình tại chỗ đang xem trước. Trả về true nếu đặt được.
func try_place() -> bool:
	if current == null:
		return false
	_update_ghost()
	if not BaseResources.can_afford(_player, current):
		notified.emit("Không đủ vật liệu")
		return false
	if not can_place:
		notified.emit("Không đặt được ở đây")
		return false
	if carried:
		_set_down()
		return true
	BaseResources.spend(_player, current)
	var building: Node3D = current.scene.instantiate()
	(building.get_node("BuildingPiece") as BuildingPiece).data = current
	_player.get_parent().add_child(building)
	building.global_transform = _ghost.global_transform
	return true


func demolish(piece: BuildingPiece) -> void:
	if piece.data == null or piece.is_queued_for_deletion():
		return
	var building: Node3D = piece.get_parent()
	var storage := building.get_node_or_null("Inventory") as Inventory
	if storage and not storage.is_empty():
		notified.emit("Dọn hết đồ trong rương trước khi tháo")
		return
	building.queue_free()
	piece.queue_free()
	for item in piece.data.cost:
		var refund := floori(piece.data.cost[item] * REFUND_RATIO)
		var left := _player.inventory.add(item, refund)
		if left > 0:
			Pickup.spawn(_player.get_parent(), item, left, _player.global_position)


# --- Dời đồ ---

## Món đồ dời được chứa body này; null nếu không có.
static func movable_from(body: Node) -> Node3D:
	while body:
		if _is_movable(body):
			return body as Node3D
		body = body.get_parent()
	return null


## Tên để hiện trong lời nhắc.
static func name_of(body: Node3D) -> String:
	var piece := body.get_node_or_null("BuildingPiece") as BuildingPiece
	var title: String = piece.data.display_name if piece else (body.get("display_name") if "display_name" in body else "két sắt")
	return title[0].to_lower() + title.substr(1)


static func _is_movable(body: Node) -> bool:
	var piece := body.get_node_or_null("BuildingPiece") as BuildingPiece
	if piece:
		return piece.data != null
	if not (body is Furniture or body is CodeSafe or "is_searched" in body):
		return false
	var size := _bounds_of(body as Node3D).size
	return maxf(size.x, size.z) <= MAX_CARRY_LENGTH and (body is TechCrate or body.is_in_group(MOVED) or _is_in_chunk(body))


static func _is_in_chunk(body: Node) -> bool:
	var streamer := body.get_tree().get_first_node_in_group(ChunkStreamer.GROUP)
	return streamer != null and streamer.is_ancestor_of(body)


## Hộp bao các khối va chạm, trong tọa độ của món đồ.
static func _bounds_of(body: Node3D) -> AABB:
	var result := AABB()
	for node in body.get_children():
		var shape := node as CollisionShape3D
		var box := shape.shape as BoxShape3D if shape and not shape.disabled else null
		if box:
			var part := shape.transform * AABB(-box.size / 2.0, box.size)
			result = result.merge(part) if result.has_volume() else part
	return result


## Nhấc món đồ lên để đặt chỗ khác, đồ bên trong đi theo. Trả về false nếu chưa nhấc được.
func lift(body: Node3D) -> bool:
	if current or not _is_movable(body):
		return false
	var bounds := _bounds_of(body)
	if _has_items_on(body, bounds):
		notified.emit("Lấy hết đồ bên trên và bên trong ra trước đã")
		return false
	carried = body
	for node: Node in [body] + body.find_children("*", "CollisionObject3D", true, false):
		var solid := node as CollisionObject3D
		_layers[solid] = solid.collision_layer
		solid.collision_layer = 0
	body.hide()
	var data := BuildingData.new()
	data.display_name = name_of(body)
	data.size = Vector3(bounds.size.x, bounds.end.y, bounds.size.z)
	data.mesh = _mesh_of(body)
	_center = Vector3(bounds.get_center().x, 0.0, bounds.get_center().z)
	_show_ghost(data)
	return true


func _has_items_on(body: Node3D, bounds: AABB) -> bool:
	if not body.find_children("*", "Pickup", true, false).is_empty():
		return true
	var box := BoxShape3D.new()
	box.size = Vector3(bounds.size.x, 0.3, bounds.size.z)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.transform = body.global_transform * Transform3D(Basis.IDENTITY, Vector3(bounds.get_center().x, bounds.end.y + 0.15, bounds.get_center().z))
	query.collision_mask = ITEM_MASK
	return get_world_3d().direct_space_state.intersect_shape(query, 8).any(
			func(hit: Dictionary) -> bool: return hit.collider is Pickup)


# Gộp mọi phần nhìn thấy (cánh tủ đang mở, cửa két...) thành một hình xem trước.
static func _mesh_of(body: Node3D) -> Mesh:
	var merger := MeshMerger.new()
	var inverse := body.global_transform.affine_inverse()
	for part: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		if part.mesh:
			merger.add(part.mesh, inverse * part.global_transform)
	return merger.commit()


func _can_keep_carrying() -> bool:
	return (is_instance_valid(carried) and carried.is_inside_tree() and not carried.is_queued_for_deletion()
			and not _player.stats.is_dead and _player.vehicle == null
			and carried.global_position.distance_to(_player.global_position) < CARRY_DISTANCE)


# Thôi không dời nữa: món đồ hiện lại ở chỗ nó đang đứng.
func _put_back() -> void:
	if is_instance_valid(carried):
		carried.show()
		for solid in _layers:
			if is_instance_valid(solid):
				solid.collision_layer = _layers[solid]
	carried = null
	_layers.clear()


func _set_down() -> void:
	var body := carried
	var old_place := body.global_position
	# Ô gốc có thể bị cất đi khi người chơi đi xa, nên món đã dời thuộc về cả thành phố như công trình.
	if _is_in_chunk(body):
		body.owner = null
		body.reparent(_player.get_parent())
		body.add_to_group(MOVED)
	body.global_transform = _ghost.global_transform
	cancel()
	Sfx.play_at(body, "container", body.global_position + Vector3.UP * 0.5)
	for point: Vector3 in [old_place, body.global_position]:
		get_tree().call_group(ChunkStreamer.GROUP, "rebake_at", point)


func _update_ghost() -> void:
	var point := _find_ground_point()
	if point == Vector3.INF:
		can_place = false
		_ghost.hide()
		return
	var grid := CARRY_GRID if carried else GRID
	point.x = snappedf(point.x, grid)
	point.z = snappedf(point.z, grid)
	_ghost.global_transform = Transform3D(Basis(Vector3.UP, _angle), point)
	can_place = _is_ground_flat() and _is_space_free()
	_material.albedo_color = COLOR_OK if can_place and BaseResources.can_afford(_player, current) else COLOR_BAD
	_ghost.show()


## Điểm mặt đất người chơi đang nhìn tới; Vector3.INF nếu không có.
func _find_ground_point() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	var from := camera.global_position
	var forward := -camera.global_basis.z
	var hit := _ray(from, from + forward * REACH)
	if hit and hit.normal.y > 0.7:
		return hit.position
	var above: Vector3 = hit.position + hit.normal * 0.3 if hit else from + forward * REACH * 0.7
	var ground := _ray(above, above + Vector3.DOWN * 5.0)
	return ground.position if ground and ground.normal.y > 0.7 else Vector3.INF


func _is_ground_flat() -> bool:
	for x: float in [-0.45, 0.45]:
		for z: float in [-0.45, 0.45]:
			var corner := _ghost.global_transform * (_center + Vector3(current.size.x * x, 0.0, current.size.z * z))
			var hit := _ray(corner + Vector3.UP * MAX_GROUND_STEP, corner + Vector3.DOWN * MAX_GROUND_STEP)
			if hit.is_empty():
				return false
	return true


func _is_space_free() -> bool:
	var box := BoxShape3D.new()
	box.size = (current.size - Vector3(OVERLAP_MARGIN, 0.2, OVERLAP_MARGIN)).max(Vector3.ONE * 0.02)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.transform = _ghost.global_transform.translated_local(_center + Vector3.UP * (current.size.y / 2.0 + 0.05))
	query.collision_mask = BLOCKING_MASK
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(from, to, WORLD_MASK))
