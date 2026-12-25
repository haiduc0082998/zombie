class_name Player
extends CharacterBody3D
## Điều khiển góc nhìn thứ nhất: di chuyển, nhìn, tương tác, túi đồ và dùng súng.

## Phát khi lời nhắc tương tác thay đổi; chuỗi rỗng = không nhìn vào vật nào.
signal prompt_changed(text: String)
## Thông báo ngắn cho người chơi.
signal notified(text: String)

const DROP_DISTANCE := 0.9

## Zombie nghe thấy tiếng chạy trong bán kính này.
const SPRINT_NOISE_RADIUS := 7.0
const SPRINT_NOISE_INTERVAL := 0.5

@export var walk_speed := 3.5
@export var sprint_speed := 5.5
@export var acceleration := 30.0
@export var air_acceleration := 8.0
@export var jump_velocity := 4.2
## Radian trên mỗi pixel chuột.
@export var mouse_sensitivity := 0.0025
@export var pickup_scene: PackedScene

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _focused: Interactable
var _prompt := ""
var _base_fov := 0.0
var _step_noise_left := 0.0

@onready var stats: SurvivalStats = $Stats
@onready var inventory: Inventory = $Inventory
@onready var weapon: WeaponHolder = $Camera/Weapon
@onready var _camera: Camera3D = $Camera
@onready var _ray: RayCast3D = $Camera/InteractionRay
@onready var _hud: HUD = $HUD


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_base_fov = _camera.fov
	weapon.bind(self, inventory)
	weapon.fired.connect(_on_weapon_fired)
	_hud.bind(stats, inventory, weapon)
	_hud.inventory_panel.use_requested.connect(use_slot)
	_hud.inventory_panel.drop_requested.connect(drop_slot)
	stats.died.connect(_on_died)


# Xử lý ở _input vì giao diện sẽ nuốt phím Tab trước khi tới _unhandled_input.
func _input(event: InputEvent) -> void:
	if stats.is_dead:
		return
	var is_open := _hud.inventory_panel.visible
	if event is InputEventKey and event.pressed:
		if event.physical_keycode == KEY_TAB:
			_set_inventory_open(not is_open)
			get_viewport().set_input_as_handled()
		elif is_open and event.physical_keycode == KEY_ESCAPE:
			_set_inventory_open(false)
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not _has_control():
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.screen_relative.x * mouse_sensitivity)
		var pitch: float = _camera.rotation.x - event.screen_relative.y * mouse_sensitivity
		_camera.rotation.x = clampf(pitch, deg_to_rad(-89.0), deg_to_rad(89.0))
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_E and is_instance_valid(_focused):
		_focused.interact(self)
	elif event.is_action_pressed("fire"):
		weapon.try_fire()
	elif event.is_action_pressed("reload"):
		weapon.start_reload()
	elif event.is_action_pressed("toggle_weapon"):
		_toggle_first_weapon()


func _process(delta: float) -> void:
	weapon.is_aiming = (weapon.equipped != null and not weapon.is_reloading and _has_control()
			and Input.is_action_pressed("aim"))
	var fov := weapon.equipped.aim_fov if weapon.is_aiming else _base_fov
	_camera.fov = lerpf(_camera.fov, fov, 1.0 - exp(-14.0 * delta))


func _physics_process(delta: float) -> void:
	_move(delta)
	_make_step_noise(delta)
	_update_focus()


func use_slot(slot: int) -> void:
	var item := inventory.item_at(slot)
	if item == null:
		return
	if item is WeaponData:
		weapon.toggle(item)
	elif item.hunger_restore == 0.0 and item.thirst_restore == 0.0:
		notified.emit("Thứ này không dùng trực tiếp được")
	elif stats.consume(item):
		inventory.remove_at(slot)
	else:
		notified.emit("Bạn chưa cần dùng thứ này")


func open_storage(storage: Inventory) -> void:
	_set_inventory_open(true, storage)


## Đặt một món trong ô xuống sàn trước mặt.
func drop_slot(slot: int) -> void:
	var item := inventory.item_at(slot)
	if item == null:
		return
	var pickup: Pickup = pickup_scene.instantiate()
	pickup.item = item
	get_parent().add_child(pickup)
	pickup.global_position = _find_drop_point()
	inventory.remove_at(slot)


func _find_drop_point() -> Vector3:
	var chest := global_position + Vector3.UP
	var front := chest - global_basis.z * DROP_DISTANCE
	var space := get_world_3d().direct_space_state
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(chest, front, 1))
	if wall:
		front = wall.position + global_basis.z * 0.15
	var ground := space.intersect_ray(
			PhysicsRayQueryParameters3D.create(front, front + Vector3.DOWN * 10.0, 1))
	return ground.position if ground else global_position


func _has_control() -> bool:
	return not stats.is_dead and not _hud.inventory_panel.visible


func _set_inventory_open(open: bool, storage: Inventory = null) -> void:
	if open:
		_hud.inventory_panel.open(storage)
	else:
		_hud.inventory_panel.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED


func _toggle_first_weapon() -> void:
	if weapon.equipped:
		weapon.holster()
		return
	for slot in inventory.capacity:
		if inventory.item_at(slot) is WeaponData:
			weapon.toggle(inventory.item_at(slot))
			return
	notified.emit("Bạn không có súng")


func _on_weapon_fired(recoil_degrees: float) -> void:
	_make_noise(weapon.equipped.noise_radius)
	_camera.rotation.x = minf(_camera.rotation.x + deg_to_rad(recoil_degrees), deg_to_rad(89.0))
	rotate_y(deg_to_rad(randf_range(-0.3, 0.3) * recoil_degrees))


func _on_died() -> void:
	weapon.holster()
	_set_inventory_open(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _move(delta: float) -> void:
	var has_control := _has_control()
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif has_control and Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity

	var input := Vector2.ZERO
	if has_control:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	stats.is_sprinting = Input.is_action_pressed("sprint") and not input.is_zero_approx()
	var speed := (sprint_speed if stats.is_sprinting else walk_speed) * stats.speed_multiplier()
	var target := global_basis * Vector3(input.x, 0.0, input.y) * speed
	var accel := acceleration if is_on_floor() else air_acceleration
	var horizontal := Vector3(velocity.x, 0.0, velocity.z).move_toward(target, accel * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	move_and_slide()


func _make_step_noise(delta: float) -> void:
	_step_noise_left -= delta
	if stats.is_sprinting and is_on_floor() and _step_noise_left <= 0.0:
		_step_noise_left = SPRINT_NOISE_INTERVAL
		_make_noise(SPRINT_NOISE_RADIUS)


func _make_noise(radius: float) -> void:
	get_tree().call_group(Zombie.GROUP, "hear_noise", global_position, radius)


func _update_focus() -> void:
	_focused = Interactable.find_on(_ray.get_collider() as Node) if _has_control() else null
	var text := _focused.prompt if _focused else ""
	if text != _prompt:
		_prompt = text
		prompt_changed.emit(text)
