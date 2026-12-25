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
const COLOR_OK := Color(0.3, 0.9, 0.4, 0.5)
const COLOR_BAD := Color(0.95, 0.25, 0.2, 0.5)

@export var catalog: Array[BuildingData] = []

var current: BuildingData
var can_place := false

var _player: Player
var _angle := 0.0
var _material := StandardMaterial3D.new()

@onready var _ghost: MeshInstance3D = $Ghost


func _ready() -> void:
	_player = get_parent()
	_ghost.top_level = true
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost.material_override = _material


func _physics_process(_delta: float) -> void:
	if current:
		_update_ghost()


func start(data: BuildingData) -> void:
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


func _update_ghost() -> void:
	var point := _find_ground_point()
	if point == Vector3.INF:
		can_place = false
		_ghost.hide()
		return
	point.x = snappedf(point.x, GRID)
	point.z = snappedf(point.z, GRID)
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
			var corner := _ghost.global_transform * Vector3(current.size.x * x, 0.0, current.size.z * z)
			var hit := _ray(corner + Vector3.UP * MAX_GROUND_STEP, corner + Vector3.DOWN * MAX_GROUND_STEP)
			if hit.is_empty():
				return false
	return true


func _is_space_free() -> bool:
	var box := BoxShape3D.new()
	box.size = (current.size - Vector3(OVERLAP_MARGIN, 0.2, OVERLAP_MARGIN)).max(Vector3.ONE * 0.02)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.transform = _ghost.global_transform.translated_local(Vector3.UP * (current.size.y / 2.0 + 0.05))
	query.collision_mask = BLOCKING_MASK
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(from, to, WORLD_MASK))
