class_name WarMachine
extends AnimatableBody3D
## Nền chung của trực thăng, xe bọc thép và xe tăng địch: giáp, máu, phát hiện người chơi, xác cháy và đồ rơi.
## Tự đặt vị trí mỗi bước, không dùng navmesh. Lớp con ghi đè _build(), _act() và _on_destroyed().

signal destroyed

const GROUP := "war_machines"
## Lớp enemy, cộng lớp riêng (5) để xe của người chơi không chạy xuyên qua.
const LAYER := 8 | 16
const WORLD_MASK := 1
const SENSE_INTERVAL := 0.25
const FLASH_SECONDS := 0.05
const SHARE_RADIUS := 130.0
## Tin nghe lại coi như đã cũ chừng này giây, nên không bắn mò theo nó.
const SHARED_AGE := 6.0
const BURNT := Color(0.13, 0.12, 0.12)

var display_name := "Xe địch"
var max_health := 1000.0
var health := 1000.0
## Đòn yếu hơn mức này chỉ còn `soft_ratio` tác dụng: súng trường không ăn thua với xe tăng.
var armor := 0.0
var soft_ratio := 1.0
## Bán kính thân, để vụ nổ tính khoảng cách từ vỏ chứ không từ tâm.
var girth := 2.0
var sight_range := 70.0
var is_boss := false
## Đã thấy người chơi và đang đánh.
var is_awake := false
var is_wrecked := false
## Chỗ thấy người chơi lần cuối, tự thấy hoặc được boss khác báo.
var last_seen := Vector3.ZERO
## Đồ trong hòm kỹ thuật rơi ra khi bị hạ: [id, số lượng], xem TechCrate.
var loot: Array[Array] = []
## Hộp va chạm: kích thước và tâm.
var hull_size := Vector3(3, 2, 6)
var hull_center := Vector3(0, 1, 0)

var _player: Player
var _sees := false
var _lost_seconds := INF
var _sense_left := 0.0
var _flash := OmniLight3D.new()
var _flash_left := 0.0
var _sound: AudioStreamPlayer3D


func _ready() -> void:
	add_to_group(GROUP)
	collision_layer = LAYER
	collision_mask = 0
	sync_to_physics = false
	health = max_health
	_player = get_tree().get_first_node_in_group("player")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = hull_size
	shape.shape = box
	shape.position = hull_center
	add_child(shape)
	var damageable := Damageable.new()
	damageable.name = "Damageable"
	damageable.damaged.connect(_on_damaged)
	add_child(damageable)
	_flash.light_color = Color(1.0, 0.75, 0.4)
	_flash.light_energy = 3.0
	_flash.omni_range = 9.0
	_flash.visible = false
	add_child(_flash)
	_build()


func _physics_process(delta: float) -> void:
	if is_wrecked or not is_instance_valid(_player):
		return
	_flash_left -= delta
	_flash.visible = _flash_left > 0.0
	_sense_left -= delta
	if _sense_left <= 0.0:
		_sense_left = SENSE_INTERVAL
		_sees = not _player.stats.is_dead and can_see_player()
		if _sees:
			last_seen = _player.global_position
			if is_boss:
				get_tree().call_group(GROUP, "hear_sighting", self, last_seen)
	_lost_seconds = 0.0 if _sees else _lost_seconds + delta
	_act(delta)


func _build() -> void:
	pass


func _act(_delta: float) -> void:
	pass


func _on_destroyed() -> void:
	become_wreck()


## Chỗ nhìn và bắn ra.
func eye() -> Vector3:
	return global_position + Vector3.UP * 2.0


func can_see_player() -> bool:
	var from := eye()
	var to := _player.eye_position()
	return from.distance_to(to) <= sight_range and _is_clear(from, to)


## Boss khác trong căn cứ thấy người chơi thì cũng vào trận.
func hear_sighting(from: WarMachine, at: Vector3) -> void:
	if from == self or not is_boss or is_wrecked or _sees or global_position.distance_to(at) > SHARE_RADIUS:
		return
	last_seen = at
	is_awake = true
	_lost_seconds = minf(_lost_seconds, SHARED_AGE)


func _is_clear(from: Vector3, to: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(from, to, WORLD_MASK)).is_empty()


## Một viên đạn máy: trúng theo xác suất, trượt thì cày xuống đất quanh người chơi.
func _fire_bullet(from: Vector3, damage: float, accuracy: float) -> void:
	_flash.global_position = from
	_flash_left = FLASH_SECONDS
	var goal := _player.eye_position() + Vector3.DOWN * 0.4
	var speed := _player.vehicle.velocity.length() if _player.vehicle else _player.velocity.length()
	var chance := accuracy * clampf(1.2 - from.distance_to(goal) / 90.0, 0.3, 1.0) * (0.5 if speed > 4.0 else 1.0)
	var is_hit := randf() < chance and _is_clear(from, goal)
	if not is_hit:
		goal += Vector3(randf_range(-1.6, 1.6), randf_range(-1.2, 0.6), randf_range(-1.6, 1.6))
	Effects.tracer(get_parent(), from, goal)
	if is_hit:
		_player.receive_hit(damage)


## Bắn mò vào một chỗ, không trúng ai.
func _fire_blind(from: Vector3, at: Vector3) -> void:
	_flash.global_position = from
	_flash_left = FLASH_SECONDS
	Effects.tracer(get_parent(), from, at + Vector3(randf_range(-1.2, 1.2), randf_range(0.2, 1.6), randf_range(-1.2, 1.2)))


func take_hit(amount: float) -> float:
	return amount * soft_ratio if amount < armor else amount


func _on_damaged(amount: float, by: Node3D) -> void:
	if is_wrecked:
		return
	health -= take_hit(amount)
	if by is Player:
		is_awake = true
		last_seen = by.global_position
		_lost_seconds = minf(_lost_seconds, SHARED_AGE)
	if health <= 0.0:
		health = 0.0
		is_wrecked = true
		is_awake = false
		_flash.hide()
		remove_from_group(GROUP)
		_on_destroyed()


## Nổ tung, để lại xác cháy và một hòm kỹ thuật.
func become_wreck() -> void:
	Blast.explode(get_parent(), global_position + hull_center, 6.0, 260.0, self, 300.0)
	settle_as_wreck()
	var spot := TechCrate.find_spot(get_world_3d(), global_position, hull_size.z * 0.5 + 2.0, _player.global_position if is_instance_valid(_player) else Vector3.INF)
	TechCrate.drop(get_parent(), loot, spot, global_position + hull_center)
	destroyed.emit()


## Chỉ còn cái xác: gọi khi bị hạ, hoặc khi tải lại game đã hạ nó từ trước.
func settle_as_wreck() -> void:
	is_wrecked = true
	is_awake = false
	remove_from_group(GROUP)
	collision_layer = 1
	if _sound:
		_sound.stop()
	var burnt := StandardMaterial3D.new()
	burnt.albedo_color = BURNT
	burnt.roughness = 1.0
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		part.material_override = burnt
	var smoke := Effects.plume(self, Color(0.12, 0.11, 0.1, 0.55), 0.6, 1.6, 5.0, 16, 1.2)
	smoke.position = hull_center + Vector3.UP


func _add_part(parent: Node3D, mesh_id: String, at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = at
	var mesh := MeshInstance3D.new()
	mesh.mesh = load("res://assets/war/%s.tres" % mesh_id)
	pivot.add_child(mesh)
	parent.add_child(pivot)
	return pivot


## Zombie cầm lái, thò nửa người ra khỏi thân xe.
func _add_zombie_crew(parent: Node3D, at: Vector3, yaw := 0.0) -> void:
	var model := ZombieBody.create("soldier_zombie")
	model.position = at
	model.rotation.y += yaw
	parent.add_child(model)
	model.set_aim(0.8)
	model.run_by_itself()


func pack() -> Dictionary:
	return {"wrecked": is_wrecked, "health": health, "transform": global_transform}


func unpack(state: Dictionary) -> void:
	if state["wrecked"]:
		global_transform = state["transform"]
		settle_as_wreck()
	else:
		health = state["health"]
