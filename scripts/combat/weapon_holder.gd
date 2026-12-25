class_name WeaponHolder
extends Node3D
## Khẩu súng đang cầm: bắn, ngắm, nạp đạn và hình trên tay. Là con của camera, bắn theo hướng -Z.

## Súng, số đạn hoặc trạng thái nạp thay đổi.
signal changed
signal fired(recoil_degrees: float)
signal hit_target
## Bắt đầu vung vũ khí cận chiến. `side`: -1 = vung sang trái, 1 = sang phải, 0 = thẳng tới.
signal swung(delay: float, side: float)
signal notified(text: String)

const HIP_POSITION := Vector3(0.17, -0.15, -0.38)
const AIM_DISTANCE := 0.32
const RELOAD_OFFSET := Vector3(0.0, -0.14, 0.0)
const KICK_DISTANCE := 0.05
const STRIKE_SECONDS := 0.08
## Mỗi động tác: vị trí và góc lúc lấy đà, rồi vị trí và góc lúc đánh trúng, rồi hướng vung.
const KNIFE_SWINGS: Array[Array] = [
	[Vector3(0.12, 0.06, 0.04), Vector3(0.25, -0.9, -0.5), Vector3(-0.3, -0.02, -0.16), Vector3(-0.1, 0.95, -0.4), -1.0],
	[Vector3(-0.3, 0.05, 0.02), Vector3(0.2, 1.0, 0.6), Vector3(0.1, 0.0, -0.18), Vector3(-0.1, -0.7, 0.5), 1.0],
	[Vector3(0.03, -0.01, 0.13), Vector3(0.1, 0.0, 0.0), Vector3(-0.13, 0.07, -0.3), Vector3(0.05, 0.12, 0.0), 0.0],
]
const AXE_SWING: Array = [
	Vector3(-0.08, 0.2, 0.08), Vector3(1.25, 0.0, -0.25), Vector3(-0.14, 0.03, -0.2), Vector3(-0.22, 0.1, 0.12), 0.0]
const FLASH_SECONDS := 0.04
const BULLET_HOLE_SECONDS := 10.0
## Lớp world và enemy.
const HIT_MASK := 1 | 8

var equipped: WeaponData
var is_aiming := false
var is_reloading := false
## Mắt đã áp vào kính: HUD vẽ vòng kính, khẩu súng tạm ẩn.
var is_scoped := false
## Do ViewMotion đặt mỗi khung hình.
var sway_position := Vector3.ZERO
var sway_rotation := Vector3.ZERO
## Mức chạy (0-1) và nhịp vung tay (-1 tới 1) để tay không cầm gì đánh theo bước.
var run_amount := 0.0
var run_swing := 0.0
## Tiến độ leo tường (0-1): cất vũ khí, hai tay bám mép rồi kéo xuống.
var climb_progress := 0.0

var _inventory: Inventory
var _equipment: Equipment
var _shooter: Node3D
var _cooldown := 0.0
var _reload_left := 0.0
var _flash_left := 0.0
var _kick := 0.0
var _strike_left := 0.0
var _swing_index := 0
var _swing_position := Vector3.ZERO
var _swing_rotation := Vector3.ZERO
var _swing_tween: Tween

@onready var _hold: Node3D = $Hold
@onready var _model: MeshInstance3D = $Hold/Model
@onready var _arm_left: Node3D = $Hold/ArmLeft
@onready var _arm_right: Node3D = $Hold/ArmRight
@onready var _flash: Node3D = $Flash
@onready var _free_left: Node3D = $FreeArmLeft
@onready var _free_right: Node3D = $FreeArmRight


func bind(shooter: Node3D, inventory: Inventory, equipment: Equipment) -> void:
	_shooter = shooter
	_inventory = inventory
	_equipment = equipment
	inventory.changed.connect(changed.emit)
	equipment.changed.connect(_on_equipment_changed)


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _strike_left > 0.0:
		_strike_left -= delta
		if _strike_left <= 0.0:
			_shoot_ray()
	if is_reloading:
		_reload_left -= delta
		if _reload_left <= 0.0:
			_finish_reload()


func _process(delta: float) -> void:
	# Xét trước khi trừ để chớp lửa luôn hiện ít nhất một khung hình, kể cả khi FPS thấp.
	_flash.visible = _flash_left > 0.0
	_flash_left -= delta
	_kick = move_toward(_kick, 0.0, 0.4 * delta)
	var target := HIP_POSITION
	if is_aiming:
		target = Vector3(0.0, -equipped.sight(), -AIM_DISTANCE)
	if is_reloading:
		target = HIP_POSITION + RELOAD_OFFSET
	position = position.lerp(target, 1.0 - exp(-14.0 * delta))
	is_scoped = is_aiming and equipped.looks_through_lens() and position.distance_to(target) < 0.03
	_hold.position = sway_position + _swing_position + Vector3(0.0, 0.0, _kick)
	_hold.rotation = sway_rotation + _swing_rotation
	_hold.visible = climb_progress <= 0.0 and not is_scoped
	if climb_progress > 0.0:
		_pose_climbing_arm(_free_left, -1.0)
		_pose_climbing_arm(_free_right, 1.0)
		return
	_pose_free_arm(_free_left, -1.0, equipped == null or equipped.support_position == Vector3.ZERO)
	_pose_free_arm(_free_right, 1.0, equipped == null)


# Tay không cầm gì: ẩn khi đứng yên, đưa lên đánh nhịp khi chạy. Hai tay ngược nhịp nhau.
func _pose_free_arm(arm: Node3D, side: float, is_free: bool) -> void:
	arm.visible = is_free and run_amount > 0.03
	var swing := run_swing * side * run_amount
	# Trừ HIP_POSITION để hai tay đối xứng qua giữa màn hình.
	arm.position = (Vector3(side * 0.25, lerpf(-0.5, -0.2, run_amount) + swing * 0.09, -0.42 - swing * 0.12)
			- HIP_POSITION)
	arm.rotation = Vector3(swing * 0.5, -side * 0.15, 0.0)


func _pose_climbing_arm(arm: Node3D, side: float) -> void:
	arm.visible = true
	var pull := smoothstep(0.15, 0.7, climb_progress)
	arm.position = Vector3(side * 0.24, lerpf(0.12, -0.42, pull), lerpf(-0.5, -0.3, pull)) - position
	arm.rotation = Vector3(lerpf(0.5, -0.1, pull), 0.0, 0.0)


func _start_swing() -> void:
	var swing: Array = AXE_SWING if equipped.is_overhead else KNIFE_SWINGS[_swing_index % KNIFE_SWINGS.size()]
	_swing_index += 1
	_strike_left = equipped.strike_delay
	var windup := maxf(equipped.strike_delay - STRIKE_SECONDS * 0.5, 0.03)
	var recovery := maxf(equipped.fire_interval - windup - STRIKE_SECONDS - 0.05, 0.1)
	_stop_swing()
	_swing_tween = create_tween()
	_swing_tween.tween_property(self, "_swing_position", swing[0], windup).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_swing_tween.parallel().tween_property(self, "_swing_rotation", swing[1], windup).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_swing_tween.tween_property(self, "_swing_position", swing[2], STRIKE_SECONDS)
	_swing_tween.parallel().tween_property(self, "_swing_rotation", swing[3], STRIKE_SECONDS)
	_swing_tween.tween_interval(0.05)
	_swing_tween.tween_property(self, "_swing_position", Vector3.ZERO, recovery).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	_swing_tween.parallel().tween_property(self, "_swing_rotation", Vector3.ZERO, recovery).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	swung.emit(equipped.strike_delay, swing[4])


func _stop_swing() -> void:
	if _swing_tween:
		_swing_tween.kill()


## Đang bắn, ngắm hoặc nạp đạn.
func is_busy() -> bool:
	return is_aiming or is_reloading or _cooldown > 0.0 or _kick != 0.0


## Cầm súng lên, hoặc cất đi nếu đang cầm đúng khẩu đó.
func toggle(weapon: WeaponData) -> void:
	equipped = null if weapon == equipped else weapon
	is_reloading = false
	is_aiming = false
	_strike_left = 0.0
	_stop_swing()
	_swing_position = Vector3.ZERO
	_swing_rotation = Vector3.ZERO
	refresh_model()
	if equipped:
		_arm_right.position = equipped.grip_position
		_arm_left.position = equipped.support_position
	_arm_right.visible = equipped != null
	_arm_left.visible = equipped != null and equipped.support_position != Vector3.ZERO
	position = HIP_POSITION + RELOAD_OFFSET
	changed.emit()


## Gọi sau khi gắn hoặc tháo phụ kiện của khẩu đang cầm.
func refresh_model() -> void:
	_model.mesh = equipped.mesh if equipped else null
	if equipped:
		_flash.position = equipped.muzzle_position
	changed.emit()


func holster() -> void:
	if equipped:
		toggle(equipped)


## Trả về true nếu đã bắn một phát.
func try_fire() -> bool:
	if equipped == null or is_reloading or _cooldown > 0.0:
		return false
	if equipped.is_melee:
		_cooldown = equipped.fire_interval
		_start_swing()
		Sfx.play(self, "swing", 0.0, 0.1)
		return true
	if not equipped.infinite_ammo and equipped.rounds_loaded <= 0:
		Sfx.play(self, "dry_fire")
		notified.emit("Băng đạn trống, nhấn R để nạp" if reserve_rounds() > 0 else "Hết đạn")
		return false
	if not equipped.infinite_ammo:
		equipped.rounds_loaded -= 1
	_cooldown = equipped.fire_interval
	_flash_left = 0.0 if equipped.hides_flash() else FLASH_SECONDS
	_kick = KICK_DISTANCE
	Sfx.play(self, Sfx.shot_id(equipped), -4.0, 0.05)
	for i in equipped.pellets:
		_shoot_ray()
	fired.emit(equipped.recoil())
	changed.emit()
	return true


func start_reload() -> void:
	if equipped == null or is_reloading or equipped.is_melee:
		return
	if equipped.infinite_ammo:
		notified.emit("Súng này không bao giờ hết đạn")
		return
	if equipped.rounds_loaded >= equipped.capacity():
		return
	if reserve_rounds() == 0:
		notified.emit("Không còn đạn trong túi")
		return
	is_reloading = true
	Sfx.play(self, "reload")
	_reload_left = equipped.reload_seconds() * (1.0 - _equipment.reload_bonus())
	changed.emit()


## Số đạn còn trong túi cho khẩu đang cầm.
func reserve_rounds() -> int:
	return _inventory.total_of(equipped.ammo) if equipped and equipped.ammo else 0


func _finish_reload() -> void:
	is_reloading = false
	var needed := maxi(equipped.capacity() - equipped.rounds_loaded, 0)
	equipped.rounds_loaded += _inventory.take(equipped.ammo, needed)
	changed.emit()


func _shoot_ray() -> void:
	var camera: Node3D = get_parent()
	var spread := 0.0 if is_aiming and equipped.pellets == 1 else deg_to_rad(equipped.spread())
	var offset := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * tan(spread)
	var direction := (camera.global_basis * Vector3(offset.x, offset.y, -1.0)).normalized()
	var from := camera.global_position
	var hit := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(from, from + direction * equipped.max_range, HIT_MASK))
	if hit.is_empty():
		return
	if not equipped.is_melee:
		_add_bullet_hole(hit.collider, hit.position)
	if hit.collider is CharacterBody3D:
		Sfx.play_at(self, "hit_flesh", hit.position)
	elif equipped.is_melee:
		Sfx.play_at(self, "hit_hard", hit.position)
	var damageable := Damageable.find_on(hit.collider)
	if damageable:
		damageable.apply_damage_at(hit.position, equipped.damage, _shooter, equipped.wall_damage, equipped.breaks_brick)
		if damageable.shows_hit_marker:
			hit_target.emit()


func _add_bullet_hole(body: Node3D, point: Vector3) -> void:
	var hole := MeshInstance3D.new()
	hole.mesh = preload("res://assets/items/bullet_hole.tres")
	hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(hole)
	hole.global_position = point
	hole.create_tween().tween_callback(hole.queue_free).set_delay(BULLET_HOLE_SECONDS)


# Vũ khí bị tháo khỏi người thì không còn cầm trên tay.
func _on_equipment_changed() -> void:
	if equipped and not _equipment.has(equipped):
		holster()
