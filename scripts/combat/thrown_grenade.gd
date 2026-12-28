class_name ThrownGrenade
extends RigidBody3D
## Lựu đạn đang bay hoặc lăn. Hết giờ (hoặc chạm, với bom xăng) thì phát tác theo ThrowableData.

const THROW_SPEED := 14.0
const WORLD_MASK := 1
const NOISE := 25.0

var data: ThrowableData
var thrower: Node3D

var _fuse_left := 0.0
var _is_spent := false


static func throw_from(by: Node3D, eye: Transform3D, item: ThrowableData, parent: Node3D) -> ThrownGrenade:
	var grenade := ThrownGrenade.new()
	grenade.data = item
	grenade.thrower = by
	var forward := -eye.basis.z
	var start := eye.origin + forward * 0.5
	# Đứng sát tường thì thả ngay trước mặt, không lọt qua tường.
	var wall := by.get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(eye.origin, start, WORLD_MASK))
	if wall:
		start = wall.position - forward * 0.12
	grenade.position = start
	grenade.linear_velocity = forward * THROW_SPEED + Vector3.UP * 2.5
	grenade.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
	parent.add_child(grenade)
	return grenade


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 | 8
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 2
	mass = 0.4
	angular_damp = 2.0
	linear_damp = 0.15
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.bounce = 0.3
	physics_material_override.friction = 0.9
	var shape := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.06
	shape.shape = ball
	add_child(shape)
	var model := MeshInstance3D.new()
	model.mesh = data.mesh
	model.position = -data.mesh.get_aabb().get_center()
	add_child(model)
	_fuse_left = data.fuse if data.fuse > 0.0 else 6.0
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	_fuse_left -= delta
	if _fuse_left <= 0.0:
		_go_off()


func _on_body_entered(_body: Node) -> void:
	if data.fuse <= 0.0:
		# Không đổi thế giới vật lý ngay trong lúc nó đang báo va chạm.
		_go_off.call_deferred()
	else:
		Sfx.play_at(self, "hit_hard", global_position, -8.0)


func _go_off() -> void:
	if _is_spent or not is_inside_tree():
		return
	_is_spent = true
	var world := get_parent() as Node3D
	match data.effect:
		ThrowableData.Effect.FRAG:
			Blast.explode(world, global_position + Vector3.UP * 0.1, data.radius, data.damage, thrower)
		ThrowableData.Effect.FLASH:
			_dazzle()
		ThrowableData.Effect.GAS:
			HazardZone.create(world, global_position, HazardZone.Kind.GAS, data, thrower)
		ThrowableData.Effect.FIRE:
			HazardZone.create(world, global_position, HazardZone.Kind.FIRE, data, thrower)
	queue_free()


# Ai nhìn thấy chỗ nổ thì choáng.
func _dazzle() -> void:
	var at := global_position + Vector3.UP * 0.3
	var space := get_world_3d().direct_space_state
	Effects.puff(get_parent(), at, Color(1.0, 1.0, 0.95, 1.0), 1.2)
	Sfx.play_at(self, "flashbang", at, 6.0, 0.05, 90.0)
	get_tree().call_group("zombies", "hear_noise", at, NOISE)
	for body: Node3D in get_tree().get_nodes_in_group("zombies") + get_tree().get_nodes_in_group("raiders"):
		if (body.global_position.distance_to(at) <= data.radius
				and not Blast.is_covered(space, at, body.global_position + Vector3.UP * 1.4, body)):
			body.daze(data.seconds)
	var player: Player = get_tree().get_first_node_in_group("player")
	if player and player.global_position.distance_to(at) <= data.radius and not Blast.is_covered(space, at, player.eye_position(), player):
		player.dazzle(at)
