class_name Jeep
extends CharacterBody3D
## Xe jeep quân sự lái được. W/S ga và lùi, A/D bẻ lái, Space phanh, E xuống, V đổi góc nhìn. Chạy bằng xăng.
## Ngồi trên xe vẫn bắn được súng đang cầm.

const GROUP := "vehicles"
const FUEL_ITEM: ItemData = preload("res://resources/items/gas_can.tres")
## Đỗ: chặn mọi thứ như vật cản. Lái: ở lớp player để zombie vẫn nhìn thấy và chặn được, tia nhìn thì xuyên qua.
const PARKED_LAYER := 1 | 4
const DRIVEN_LAYER := 2 | 4
## world và xe bọc thép.
const MASK := 1 | 16
const TOP_SPEED := 17.0
const REVERSE_SPEED := 5.0
const ACCELERATION := 7.0
const BRAKING := 16.0
const DRAG := 3.0
const STEER_SPEED := 1.7
const SEAT := Vector3(-0.42, -0.1, 0.25)
const MAX_FUEL := 100.0
const FUEL_PER_SECOND := 0.3
const FUEL_PER_CAN := 50.0
const MAX_HEALTH := 600.0
const RAM_SPEED := 4.0
const NOISE := 26.0
const NOISE_INTERVAL := 1.5
const EXITS: Array[Vector3] = [Vector3(-1.75, 0.05, 0.2), Vector3(1.75, 0.05, 0.2), Vector3(0, 0.05, 3.1), Vector3(0, 0.05, -3.1)]
const CHASE_DISTANCE := 6.5

var girth := 1.6
var fuel := 60.0
var health := MAX_HEALTH
var speed := 0.0
var driver: Player
var is_wrecked := false

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _steer := 0.0
var _noise_left := 0.0
var _wheels: Array[Node3D] = []
var _body: Node3D
var _camera := Camera3D.new()
var _interactable := Interactable.new()
var _sound: AudioStreamPlayer3D


func _ready() -> void:
	add_to_group(GROUP)
	collision_layer = PARKED_LAYER
	collision_mask = MASK
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.0, 1.5, 4.3)
	shape.shape = box
	shape.position.y = 0.75
	add_child(shape)
	_body = Node3D.new()
	add_child(_body)
	var mesh := MeshInstance3D.new()
	mesh.mesh = load("res://assets/war/jeep_body.tres")
	_body.add_child(mesh)
	for at: Vector3 in [Vector3(-0.85, 0.42, -1.35), Vector3(0.85, 0.42, -1.35), Vector3(-0.85, 0.42, 1.35), Vector3(0.85, 0.42, 1.35)]:
		var pivot := Node3D.new()
		pivot.position = at
		var wheel := MeshInstance3D.new()
		wheel.mesh = load("res://assets/war/jeep_wheel.tres")
		pivot.add_child(wheel)
		add_child(pivot)
		_wheels.append(pivot)
	var damageable := Damageable.new()
	damageable.name = "Damageable"
	damageable.shows_hit_marker = false
	damageable.damaged.connect(func(amount: float, _by: Node3D) -> void: take_hit(amount))
	add_child(damageable)
	_interactable.name = "Interactable"
	_interactable.interacted.connect(_on_interacted)
	add_child(_interactable)
	_camera.top_level = true
	_camera.fov = 72.0
	_camera.far = 200.0
	add_child(_camera)
	_sound = Sfx.loop_on(self, "car_engine", 0.0, 50.0)
	_update_prompt()


func _on_interacted(by: Node3D) -> void:
	var player := by as Player
	if player == null or is_wrecked or driver:
		return
	if fuel <= MAX_FUEL - FUEL_PER_CAN and player.inventory.take(FUEL_ITEM, 1) == 1:
		fuel += FUEL_PER_CAN
		player.notified.emit("Đã đổ một can xăng (%d%%)" % roundi(fuel))
	if fuel <= 0.0:
		player.notified.emit("Hết xăng, cần một can xăng")
		return
	driver = player
	collision_layer = DRIVEN_LAYER
	player.rotation.y = global_rotation.y
	player.set_seated(self)
	_sound.play()
	_carry_driver()


## Xuống xe ở phía còn trống. Bị kẹt cứng bốn phía thì ngồi yên.
func leave() -> void:
	if driver == null:
		return
	var spot := exit_point()
	if not spot.is_finite():
		if not driver.stats.is_dead and not is_wrecked:
			driver.notified.emit("Không mở được cửa, lùi xe ra đã")
			return
		spot = global_position + Vector3.UP * 1.6
	var player := driver
	driver = null
	collision_layer = PARKED_LAYER
	speed = 0.0
	velocity = Vector3.ZERO
	player.global_position = spot
	player.set_seated(null)
	_sound.stop()
	_update_prompt()


## Vector3.INF nếu không phía nào trống.
func exit_point() -> Vector3:
	var body := CapsuleShape3D.new()
	body.radius = 0.33
	body.height = 1.7
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.collision_mask = MASK | 8
	query.exclude = [get_rid()]
	for local in EXITS:
		var spot := global_transform * local
		query.transform = Transform3D(Basis.IDENTITY, spot + Vector3.UP * 0.92)
		if get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			return spot
	return Vector3.INF


func toggle_camera() -> void:
	if _camera.current:
		driver.get_node("Camera").make_current()
	else:
		_place_camera()
		_camera.make_current()


func take_hit(amount: float) -> void:
	if is_wrecked:
		return
	health -= amount
	if health <= 0.0:
		_blow_up()


func _physics_process(delta: float) -> void:
	if is_wrecked:
		return
	var throttle := 0.0
	var wheel := 0.0
	var is_braking := false
	if driver and driver.can_open_menu() and fuel > 0.0:
		throttle = Input.get_axis("move_back", "move_forward")
		wheel = Input.get_axis("move_right", "move_left")
		is_braking = Input.is_action_pressed("jump")
	if driver == null and is_zero_approx(speed) and is_on_floor():
		return
	drive(throttle, wheel, is_braking, delta)
	if driver:
		_carry_driver()
		_spend(throttle, delta)


## Một bước lái: `throttle` và `wheel` từ -1 tới 1.
func drive(throttle: float, wheel: float, is_braking: bool, delta: float) -> void:
	var is_reversing := throttle * speed < 0.0
	if is_braking or is_reversing:
		speed = move_toward(speed, 0.0, BRAKING * delta)
	elif throttle != 0.0:
		speed = move_toward(speed, TOP_SPEED if throttle > 0.0 else -REVERSE_SPEED, absf(throttle) * ACCELERATION * delta)
	else:
		speed = move_toward(speed, 0.0, DRAG * delta)
	_steer = lerpf(_steer, wheel, 1.0 - exp(-7.0 * delta))
	# Xe đứng yên thì không quay được; chạy nhanh thì vòng cua rộng hơn.
	var grip := clampf(absf(speed) / 4.0, 0.0, 1.0) * lerpf(1.0, 0.5, absf(speed) / TOP_SPEED)
	var turn := _steer * STEER_SPEED * grip * signf(speed) * delta
	rotate_y(turn)
	if driver:
		driver.rotate_y(turn)
	var forward := -global_basis.z
	velocity = Vector3(forward.x * speed, 0.0 if is_on_floor() else velocity.y - _gravity * delta, forward.z * speed)
	move_and_slide()
	_hit_things(forward)
	for i in _wheels.size():
		_wheels[i].get_child(0).rotation.x -= speed * delta / 0.42
		if i < 2:
			_wheels[i].rotation.y = _steer * 0.5
	_body.rotation = _body.rotation.lerp(Vector3(-throttle * 0.02, 0.0, _steer * absf(speed) * 0.004), 1.0 - exp(-5.0 * delta))


# Đâm vào tường thì mất đà và hỏng xe; tông zombie thì hất văng nó.
func _hit_things(forward: Vector3) -> void:
	var real := velocity.dot(forward)
	if is_on_wall() and absf(speed) - absf(real) > 2.0:
		var impact := absf(speed) - absf(real)
		speed = real
		if impact > 5.0:
			Sfx.play_at(self, "crash", global_position, 0.0)
			take_hit((impact - 5.0) * 9.0)
			if is_wrecked:
				return
	if absf(speed) < RAM_SPEED:
		return
	for group: String in [Zombie.GROUP, Raider.GROUP]:
		for body: Node3D in get_tree().get_nodes_in_group(group):
			var local := global_transform.affine_inverse() * body.global_position
			if absf(local.x) < 1.35 and absf(local.z) < 2.75 and absf(local.y) < 1.5:
				Damageable.find_on(body).apply_damage(absf(speed) * 28.0, driver if driver else self as Node3D)
				Sfx.play_at(self, "hit_flesh", body.global_position, 4.0)
				speed *= 0.86
				if body is Zombie and (body as Zombie).state != Zombie.State.DEAD:
					(body as Zombie).shove_away(global_position)
				take_hit(6.0)
				if is_wrecked:
					return


func _carry_driver() -> void:
	driver.global_position = global_transform * SEAT
	driver.velocity = Vector3.ZERO


func _spend(throttle: float, delta: float) -> void:
	fuel = maxf(fuel - FUEL_PER_SECOND * (0.25 + 0.75 * absf(throttle)) * delta, 0.0)
	if fuel <= 0.0 and _sound.playing:
		_sound.stop()
		driver.notified.emit("Xe hết xăng")
	_sound.pitch_scale = 0.7 + absf(speed) / TOP_SPEED * 0.9
	_noise_left -= delta
	if _noise_left <= 0.0 and fuel > 0.0:
		_noise_left = NOISE_INTERVAL
		get_tree().call_group(Zombie.GROUP, "hear_noise", global_position, NOISE)


func _process(_delta: float) -> void:
	if _camera.current and driver:
		_place_camera()


# Máy quay phía sau, xoay theo chuột, không chui qua tường.
func _place_camera() -> void:
	var pivot := global_position + Vector3.UP * 1.9
	var view := Basis.from_euler(Vector3(clampf(driver.camera_pitch() - 0.12, -1.2, 0.5), driver.global_rotation.y, 0.0))
	var goal := pivot + view.z * CHASE_DISTANCE
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(pivot, goal, 1))
	if hit:
		goal = hit.position + hit.normal * 0.2
	goal.y = maxf(goal.y, global_position.y + 0.4)
	_camera.global_transform = Transform3D(view, goal)


func _update_prompt() -> void:
	_interactable.prompt = "Lái xe jeep (xăng %d%%, máy %d%%)" % [roundi(fuel), roundi(health / MAX_HEALTH * 100.0)]


func _blow_up() -> void:
	is_wrecked = true
	var player := driver
	if player:
		leave()
		player.stats.take_damage(35.0)
	Blast.explode(get_parent(), global_position + Vector3.UP, 4.5, 220.0, self)
	_settle_as_wreck()


func _settle_as_wreck() -> void:
	is_wrecked = true
	collision_layer = 1
	_interactable.queue_free()
	var burnt := StandardMaterial3D.new()
	burnt.albedo_color = WarMachine.BURNT
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		part.material_override = burnt


func pack() -> Dictionary:
	return {"transform": global_transform, "fuel": fuel, "health": health, "wrecked": is_wrecked}


func unpack(state: Dictionary) -> void:
	global_transform = state["transform"]
	fuel = state["fuel"]
	health = state["health"]
	if state["wrecked"]:
		_settle_as_wreck()
	else:
		_update_prompt()
