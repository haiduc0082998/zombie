class_name Climber
extends Node
## Leo tường, trèo lên mái và chui qua cửa sổ. Là con trực tiếp của Player.
## Dò bằng tia lúc nhấn Space nên không cần đánh dấu gì trên bản đồ.

const WORLD_MASK := 1
## Mép cao hơn chân trong khoảng này thì leo được. Nhảy lên trước thì với tới cao hơn.
const MIN_LEDGE := 0.5
const MAX_LEDGE := 2.4
const REACH := 0.95
const SCAN_STEP := 0.1
## Khe phải cao chừng này mới chui lọt.
const MIN_GAP := 0.8
const BODY_RADIUS := 0.35
const BODY_HEIGHT := 1.8
const HIGH_LEDGE := 1.3
const LOW_COST := 6.0
const HIGH_COST := 16.0
const HINT_INTERVAL := 0.15

## 0 = không leo, 1 = đang co người ở mép tường.
var crouch := 0.0
## Có chỗ leo ngay trước mặt, để HUD nhắc.
var can_climb := false

var _from: Vector3
var _over: Vector3
var _to: Vector3
var _time := 0.0
var _duration := 0.0
var _hint_left := 0.0

@onready var _player: Player = get_parent()


func is_active() -> bool:
	return _duration > 0.0


## Tiến độ 0-1 của lần leo hiện tại.
func progress() -> float:
	return clampf(_time / _duration, 0.0, 1.0) if is_active() else 0.0


func update_hint(delta: float) -> void:
	_hint_left -= delta
	if _hint_left <= 0.0:
		_hint_left = HINT_INTERVAL
		can_climb = not is_active() and not _find_route().is_empty()


## Trả về true nếu bắt đầu leo.
func try_climb() -> bool:
	if is_active():
		return false
	var route := _find_route()
	if route.is_empty():
		return false
	var height: float = route[0].y - _player.global_position.y
	if not _player.stats.spend_stamina(HIGH_COST if height > HIGH_LEDGE else LOW_COST):
		_player.notified.emit("Đuối sức, chưa leo được")
		return false
	_from = _player.global_position
	_over = route[0]
	_to = route[1]
	_time = 0.0
	_duration = 0.5 + maxf(height, 0.0) * 0.25
	can_climb = false
	return true


## Gọi mỗi khung vật lý khi đang leo, thay cho di chuyển thường.
func advance(delta: float) -> void:
	_time += delta
	var t := progress()
	# Nửa đầu kéo người lên mép, nửa sau đưa người qua.
	if t < 0.6:
		var up := t / 0.6
		var rise := ease(up, -1.6)
		_player.global_position = Vector3(
				lerpf(_from.x, _over.x, pow(up, 3.0)), lerpf(_from.y, _over.y, rise), lerpf(_from.z, _over.z, pow(up, 3.0)))
		crouch = smoothstep(0.35, 1.0, up)
	else:
		var through := (t - 0.6) / 0.4
		_player.global_position = _over.lerp(_to, through)
		crouch = 1.0 - smoothstep(0.35, 1.0, through)
	_player.velocity = Vector3.ZERO
	if t >= 1.0:
		_duration = 0.0
		crouch = 0.0


## [điểm trên mép tường, điểm đặt chân sau khi qua]; rỗng nếu không leo được.
func _find_route() -> Array[Vector3]:
	var feet := _player.global_position
	var forward := -_player.global_basis.z
	var space := _player.get_world_3d().direct_space_state
	# Dò từ thấp lên cao, tìm chỗ hết tường.
	var wall := {}
	var ledge := -1.0
	var height := MIN_LEDGE - SCAN_STEP
	while height <= MAX_LEDGE:
		var from := feet + Vector3.UP * height
		var hit := _ray(space, from, from + forward * REACH)
		if hit:
			wall = hit
		elif wall:
			ledge = height
			break
		height += SCAN_STEP
	if ledge < 0.0 or absf(wall.normal.y) > 0.3:
		return []
	var into := -Vector3(wall.normal.x, 0.0, wall.normal.z).normalized()
	# Phải đang nhìn gần thẳng vào tường.
	if into.dot(forward) < 0.6:
		return []
	var edge := Vector3(wall.position.x, feet.y + ledge, wall.position.z) + into * 0.08
	var top := _ray(space, edge + Vector3.UP * 0.02, edge + Vector3.DOWN * 0.3)
	if top.is_empty() or top.normal.y < 0.7 or top.position.y - feet.y < MIN_LEDGE:
		return []
	edge.y = top.position.y
	if _ray(space, edge + Vector3.UP * 0.03, edge + Vector3.UP * MIN_GAP):
		return []
	# Trên đầu không vướng trần khi kéo người lên.
	var head := feet + Vector3.UP * 1.6
	if _ray(space, head, Vector3(feet.x, maxf(edge.y + 0.7, head.y), feet.z)):
		return []

	# Mặt trên đủ rộng thì đứng lên đó.
	var stand := edge + into * (BODY_RADIUS + 0.1) + Vector3.UP * 0.03
	var support := _ray(space, stand + Vector3.UP * 0.1, stand + Vector3.DOWN * 0.3)
	if support and _is_free(space, stand):
		return [edge, stand]
	# Tường mỏng hoặc cửa sổ: qua hẳn bên kia, rồi đáp xuống sàn hoặc buông người rơi.
	for depth: float in [0.65, 0.85]:
		var beyond := edge + into * depth
		if _ray(space, edge + Vector3.UP * 0.3, beyond + Vector3.UP * 0.3):
			return []
		var ground := _ray(space, beyond + Vector3.UP * 0.2, beyond + Vector3.DOWN * 1.3)
		var landing := beyond
		landing.y = ground.position.y + 0.03 if ground else edge.y - 1.0
		if _is_free(space, landing):
			return [edge, landing]
	return []


func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, WORLD_MASK))


func _is_free(space: PhysicsDirectSpaceState3D, feet: Vector3) -> bool:
	var capsule := CapsuleShape3D.new()
	capsule.radius = BODY_RADIUS - 0.03
	capsule.height = BODY_HEIGHT - 0.06
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.transform.origin = feet + Vector3.UP * BODY_HEIGHT / 2.0
	query.collision_mask = WORLD_MASK
	return space.intersect_shape(query, 1).is_empty()
