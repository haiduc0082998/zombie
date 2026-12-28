class_name Blast
extends RefCounted
## Vụ nổ: gây sát thương quanh tâm, phá tường từng mảng, gọi zombie tới.

## world, player, item (xe đang lái) và enemy.
const BODY_MASK := 1 | 2 | 4 | 8
const WORLD_MASK := 1
const EDGE_RATIO := 0.2
## Đứng sau vật chắn thì chỉ lãnh chừng này.
const COVER_RATIO := 0.15
## Người chơi lãnh chừng này sát thương, để một quả đạn không giết ngay từ đầy máu.
const PLAYER_RATIO := 0.25
const NOISE := 70.0
const WALL_RAYS := 20


## `direct` là vật bị bắn trúng thẳng, lãnh trọn sát thương.
static func explode(world: Node3D, at: Vector3, radius: float, damage: float, by: Node3D, wall_damage := 700.0, direct: Node3D = null) -> void:
	var source := by if is_instance_valid(by) and by.is_inside_tree() else world
	Effects.explosion(world, at, radius)
	Sfx.play_at(world, "explosion", at, 10.0, 0.08, 220.0)
	world.get_tree().call_group("zombies", "hear_noise", at, NOISE)
	world.get_tree().call_group("raiders", "hear_noise", at, NOISE)
	var space := world.get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform.origin = at
	query.collision_mask = BODY_MASK
	var seen: Dictionary[Node, bool] = {}
	for hit in space.intersect_shape(query, 96):
		var body := hit.collider as CollisionObject3D
		if body == null or seen.has(body) or body is BreakableWalls:
			continue
		seen[body] = true
		if body == direct:
			_hurt(body, damage, source)
			continue
		var center := body.global_position + Vector3.UP * 0.9
		var girth: float = body.get("girth") if "girth" in body else 0.0
		var distance := maxf(at.distance_to(center) - girth, 0.0)
		if distance > radius:
			continue
		var amount := damage * lerpf(1.0, EDGE_RATIO, distance / radius)
		if is_covered(space, at, center, body):
			amount *= COVER_RATIO
		_hurt(body, amount, source)
	_break_walls(space, at, radius, source, wall_damage)


static func is_covered(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, body: CollisionObject3D) -> bool:
	return not space.intersect_ray(PhysicsRayQueryParameters3D.create(
			from + Vector3.UP * 0.15, to, WORLD_MASK, [body.get_rid()])).is_empty()


static func _hurt(body: Node3D, amount: float, by: Node3D) -> void:
	if body is Player:
		(body as Player).receive_hit(amount * PLAYER_RATIO)
		return
	if body is Survivor:
		(body as Survivor).take_damage(amount)
		return
	var damageable := Damageable.find_on(body)
	if damageable:
		damageable.apply_damage(amount, by)


# Bắn tia ra xung quanh, mảng tường nào chắn tia thì bị phá.
static func _break_walls(space: PhysicsDirectSpaceState3D, at: Vector3, radius: float, by: Node3D, wall_damage: float) -> void:
	if wall_damage <= 0.0:
		return
	for i in WALL_RAYS:
		var direction := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 10.0)
		direction.y = 0.0 if i < 10 else 0.6
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + direction * radius * 0.7, WORLD_MASK))
		if hit and hit.collider is BreakableWalls:
			Damageable.find_on(hit.collider).apply_damage_at(hit.position, 0.0, by, wall_damage, true)
