class_name Rocket
extends Node3D
## Quả đạn nổ bay: rốc két, đạn pháo xe tăng, tên lửa tự dẫn. Dùng chung cho người chơi và địch.

const HIT_MASK := 1 | 2 | 8
const LIFE_SECONDS := 9.0
const TURN_SPEED := 2.6
## Tên lửa tự dẫn bay vọt lên rồi bổ xuống nóc xe.
const CLIMB_HEIGHT := 9.0
const DIVE_DISTANCE := 12.0

var speed := 60.0
var radius := 4.0
var damage := 500.0
var wall_damage := 700.0
var shooter: Node3D
var target: Node3D

var _direction := Vector3.FORWARD
var _age := 0.0
var _trail: CPUParticles3D


static func launch(parent: Node3D, from: Vector3, direction: Vector3, new_shooter: Node3D) -> Rocket:
	var rocket := Rocket.new()
	rocket.shooter = new_shooter
	rocket._direction = direction.normalized()
	rocket.position = from
	parent.add_child(rocket)
	return rocket


func _ready() -> void:
	var body := MeshInstance3D.new()
	body.mesh = load("res://assets/items/ammo_rpg_mesh.tres")
	body.position.y = -0.04
	add_child(body)
	_trail = Effects.plume(self, Color(0.75, 0.73, 0.7, 0.6), 0.05, 0.4, 0.8, 24, 0.0)
	_face()


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > LIFE_SECONDS:
		_explode(global_position, null)
		return
	if is_instance_valid(target) and target.is_inside_tree():
		_steer(delta)
	var next := global_position + _direction * speed * delta
	var excluded: Array[RID] = []
	if is_instance_valid(shooter) and shooter is CollisionObject3D:
		excluded.append((shooter as CollisionObject3D).get_rid())
		if shooter is Player and (shooter as Player).vehicle:
			excluded.append((shooter as Player).vehicle.get_rid())
	var hit := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(global_position, next, HIT_MASK, excluded))
	if hit:
		_explode(hit.position + hit.normal * 0.2, hit.collider)
		return
	global_position = next
	_face()


func _steer(delta: float) -> void:
	var goal := target.global_position + Vector3.UP * 1.2
	var flat := Vector2(goal.x - global_position.x, goal.z - global_position.z).length()
	if flat > DIVE_DISTANCE and not target is EnemyHelicopter:
		goal.y += CLIMB_HEIGHT
	var wanted := (goal - global_position).normalized()
	var angle := _direction.angle_to(wanted)
	if angle > 0.001:
		# Càng gần càng bẻ lái gắt, để không lượn vòng quanh mục tiêu.
		var turn := TURN_SPEED * (3.0 if flat < DIVE_DISTANCE * 2.0 else 1.0) * delta
		_direction = _direction.slerp(wanted, minf(turn / angle, 1.0)).normalized()


func _face() -> void:
	global_basis = Basis.looking_at(_direction, Vector3.RIGHT if absf(_direction.y) > 0.99 else Vector3.UP)


func _explode(at: Vector3, direct: Node3D) -> void:
	set_physics_process(false)
	var world := get_parent() as Node3D
	# Để vệt khói tan nốt.
	_trail.emitting = false
	_trail.reparent(world)
	_trail.create_tween().tween_callback(_trail.queue_free).set_delay(1.0)
	Blast.explode(world, at, radius, damage, shooter, wall_damage, direct)
	queue_free()
