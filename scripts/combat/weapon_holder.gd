class_name WeaponHolder
extends Node3D
## Khẩu súng đang cầm: bắn, ngắm, nạp đạn và hình trên tay. Là con của camera, bắn theo hướng -Z.

## Súng, số đạn hoặc trạng thái nạp thay đổi.
signal changed
signal fired(recoil_degrees: float)
signal hit_target
signal notified(text: String)

const HIP_POSITION := Vector3(0.17, -0.15, -0.38)
const AIM_DISTANCE := 0.32
const RELOAD_OFFSET := Vector3(0.0, -0.14, 0.0)
const KICK_DISTANCE := 0.05
const STAB_DISTANCE := 0.22
const FLASH_SECONDS := 0.04
const BULLET_HOLE_SECONDS := 10.0
## Lớp world và enemy.
const HIT_MASK := 1 | 8

var equipped: WeaponData
var is_aiming := false
var is_reloading := false

var _inventory: Inventory
var _equipment: Equipment
var _shooter: Node3D
var _cooldown := 0.0
var _reload_left := 0.0
var _flash_left := 0.0
var _kick := 0.0

@onready var _model: MeshInstance3D = $Model
@onready var _flash: Node3D = $Flash


func bind(shooter: Node3D, inventory: Inventory, equipment: Equipment) -> void:
	_shooter = shooter
	_inventory = inventory
	_equipment = equipment
	inventory.changed.connect(changed.emit)
	equipment.changed.connect(_on_equipment_changed)


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if is_reloading:
		_reload_left -= delta
		if _reload_left <= 0.0:
			_finish_reload()


func _process(delta: float) -> void:
	# Xét trước khi trừ để chớp lửa luôn hiện ít nhất một khung hình, kể cả khi FPS thấp.
	_flash.visible = _flash_left > 0.0
	_flash_left -= delta
	_kick = move_toward(_kick, 0.0, (0.4 if _kick > 0.0 else 1.2) * delta)
	var target := HIP_POSITION
	if is_aiming:
		target = Vector3(0.0, -equipped.sight_height, -AIM_DISTANCE)
	if is_reloading:
		target = HIP_POSITION + RELOAD_OFFSET
	position = position.lerp(target, 1.0 - exp(-14.0 * delta))
	_model.position.z = _kick


## Cầm súng lên, hoặc cất đi nếu đang cầm đúng khẩu đó.
func toggle(weapon: WeaponData) -> void:
	equipped = null if weapon == equipped else weapon
	is_reloading = false
	is_aiming = false
	_model.mesh = equipped.mesh if equipped else null
	if equipped:
		_flash.position = equipped.muzzle_position
	position = HIP_POSITION + RELOAD_OFFSET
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
		_kick = -STAB_DISTANCE
		_shoot_ray()
		return true
	if equipped.rounds_loaded <= 0:
		notified.emit("Băng đạn trống, nhấn R để nạp" if reserve_rounds() > 0 else "Hết đạn")
		return false
	equipped.rounds_loaded -= 1
	_cooldown = equipped.fire_interval
	_flash_left = FLASH_SECONDS
	_kick = KICK_DISTANCE
	_shoot_ray()
	fired.emit(equipped.recoil_degrees)
	changed.emit()
	return true


func start_reload() -> void:
	if equipped == null or is_reloading or equipped.is_melee:
		return
	if equipped.rounds_loaded >= equipped.magazine_size:
		return
	if reserve_rounds() == 0:
		notified.emit("Không còn đạn trong túi")
		return
	is_reloading = true
	_reload_left = equipped.reload_time
	changed.emit()


## Số đạn còn trong túi cho khẩu đang cầm.
func reserve_rounds() -> int:
	return _inventory.total_of(equipped.ammo) if equipped and equipped.ammo else 0


func _finish_reload() -> void:
	is_reloading = false
	var needed := equipped.magazine_size - equipped.rounds_loaded
	equipped.rounds_loaded += _inventory.take(equipped.ammo, needed)
	changed.emit()


func _shoot_ray() -> void:
	var camera: Node3D = get_parent()
	var spread := 0.0 if is_aiming else deg_to_rad(equipped.hip_spread_degrees)
	var offset := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * tan(spread)
	var direction := (camera.global_basis * Vector3(offset.x, offset.y, -1.0)).normalized()
	var from := camera.global_position
	var hit := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(from, from + direction * equipped.max_range, HIT_MASK))
	if hit.is_empty():
		return
	if not equipped.is_melee:
		_add_bullet_hole(hit.collider, hit.position)
	var damageable := Damageable.find_on(hit.collider)
	if damageable:
		damageable.apply_damage_at(hit.position, equipped.damage, _shooter)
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
