class_name LabMutant
extends Zombie
## Boss của tầng thử nghiệm. Ngoài đánh tay còn biết húc (đâm vào tường thì choáng, lúc đó ăn đòn nặng hơn)
## và khạc khí độc xuống chỗ người chơi. Còn nửa máu thì nổi điên và gọi thêm zombie, một lần.

enum Act { NONE, WARN, CHARGE, STUNNED, SPIT }

const BOSS_GROUP := "lab_boss"
const WARN_SECONDS := 0.9
const CHARGE_SECONDS := 1.5
const CHARGE_SPEED := 10.0
const CHARGE_DAMAGE := 36.0
const CHARGE_REACH := 2.0
const STUN_SECONDS := 2.4
const STUN_DAMAGE_RATIO := 1.8
const SPIT_SECONDS := 0.8
const SPIT_FLIGHT := 0.7
const MIN_SPECIAL_DISTANCE := 3.5
const RAGE_SPEED := 1.3
const MINIONS := 3
## Không preload, xem MilitaryBase.COMMANDO.
const MINION := "res://scenes/zombies/runner.tscn"
const LOOT: Array[Array] = [["mcx", 1], ["ammo_300blk", 90], ["heavy_armor", 1], ["grenade_frag", 3], ["medkit", 2], ["scrap", 15]]

## Tay vồ tới xa nhất ở giây này của động tác, phải trùng lúc hết attack_windup.
const SWIPE_CONTACT := 0.37
const SHOVE_CONTACT := 0.41
## Tốc độ di chuyển (m/s) mà động tác khớp với mặt đất ở tốc độ phát 1, đã tính cỡ mô hình.
const WALK_PACE := 1.2
const RUN_PACE := 3.2
const SPRINT_PACE := 6.0
## Hai hốc mắt trong tọa độ của mô hình (chưa phóng to).
const EYES: Array[Vector3] = [Vector3(-0.0516, 1.649, 0.135), Vector3(0.0224, 1.649, 0.136)]
const EYE_COLOR := Color(0.35, 1.0, 0.25)
const BLEND := 0.18

@export var display_name := "Thể đột biến số 7"

var is_awake := false
var is_raging := false
var act := Act.NONE

var _act_left := 0.0
var _special_left := 3.0
var _charge_direction := Vector3.ZERO
var _spits_next := true
var _eyes := BoneAttachment3D.new()
var _halos: Array[MeshInstance3D] = []

@onready var _animator: AnimationPlayer = $Model/Visual/AnimationPlayer


func _ready() -> void:
	super()
	add_to_group(BOSS_GROUP)


func health_left() -> float:
	return _health


## Dùng khi tải game: máu còn lại; dưới nửa máu thì đã nổi điên từ trước, không gọi bầy nữa.
func restore(health: float) -> void:
	_health = health
	if health <= max_health / 2.0:
		_enrage()


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	if act != Act.NONE:
		_advance_act(delta)
		return
	super(delta)
	if state != State.CHASE:
		return
	is_awake = true
	_special_left -= delta
	if _special_left > 0.0 or _windup_left > 0.0 or not is_instance_valid(_target):
		return
	if global_position.distance_to(_target.global_position) < MIN_SPECIAL_DISTANCE or not _sees(_target):
		return
	_special_left = 3.5 if is_raging else 5.5
	_begin(Act.SPIT if _spits_next else Act.WARN)
	_spits_next = not _spits_next


# Mô hình riêng thay cho hình ghép khối của zombie thường.
func _build_look() -> void:
	for part in _model.find_children("*", "MeshInstance3D", true, false):
		if not $Model/Visual.is_ancestor_of(part):
			part.queue_free()
			continue
		# Mô hình 100 nghìn tam giác: đèn trong hầm không đổ bóng nên khỏi vẽ bóng, ở xa thì giảm lưới sớm hơn.
		(part as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(part as MeshInstance3D).lod_bias = 0.5
	_add_eyes()
	_play("Idle", 1.0)


## Mắt phát sáng gắn vào xương đầu nên đi theo mọi động tác. Chỉ là hình tự sáng, không phải đèn, cho nhẹ máy.
func _add_eyes() -> void:
	var skeleton: Skeleton3D = $Model/Visual.find_children("*", "Skeleton3D", true, false)[0]
	_eyes.bone_name = "head"
	skeleton.add_child(_eyes)
	var to_bone := skeleton.get_bone_global_rest(skeleton.find_bone("head")).affine_inverse()
	var ball := SphereMesh.new()
	ball.radius = 0.0085
	ball.height = 0.017
	ball.radial_segments = 12
	ball.rings = 6
	var core := StandardMaterial3D.new()
	core.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core.albedo_color = EYE_COLOR.lightened(0.45)
	ball.material = core
	var fade := Gradient.new()
	fade.set_color(0, EYE_COLOR)
	fade.set_color(1, Color.BLACK)
	fade.add_point(0.25, EYE_COLOR.darkened(0.55))
	var texture := GradientTexture2D.new()
	texture.gradient = fade
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.billboard_keep_scale = true
	glow.albedo_texture = texture
	var quad := QuadMesh.new()
	quad.size = Vector2(0.095, 0.095)
	quad.material = glow
	for at in EYES:
		var eye := _eye_part(ball, to_bone * Transform3D(Basis.from_scale(Vector3(1.25, 0.75, 0.6)), at))
		eye.name = "Eye"
		_halos.append(_eye_part(quad, to_bone * Transform3D(Basis.IDENTITY, at + Vector3(0, 0, 0.03))))


func _eye_part(mesh: Mesh, place: Transform3D) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.transform = place
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_eyes.add_child(part)
	return part


func _play(animation: String, speed: float, from := 0.0) -> void:
	_animator.play(animation, BLEND, speed)
	if from > 0.0:
		_animator.seek(from)


func _animate(_delta: float) -> void:
	# Chiêu đặc biệt tự chọn động tác trong _begin(); đòn tay thì để vung cho hết.
	if act != Act.NONE or (_animator.is_playing() and _animator.current_animation.begins_with("Attack")):
		return
	var speed := Vector2(velocity.x, velocity.z).length()
	if speed < 0.2:
		_play("Idle", 1.0)
	elif speed < 1.6:
		_play("Walk", speed / WALK_PACE)
	elif speed < 4.4:
		_play("Run", speed / RUN_PACE)
	else:
		_play("Sprint", speed / SPRINT_PACE)


func _fall(tween: Tween) -> void:
	_play("Death_Front", 1.0)
	tween.tween_interval(_animator.get_animation("Death_Front").length)


func _play_attack() -> void:
	_play("Attack_Left_Swipe" if _strike_side < 0.0 else "Attack_Right_Swipe", SWIPE_CONTACT / attack_windup)


## Khí độc và lựu đạn choáng không làm gì được nó.
func daze(_seconds: float) -> void:
	pass


func _begin(new_act: Act) -> void:
	act = new_act
	_windup_left = 0.0
	match act:
		Act.WARN:
			_act_left = WARN_SECONDS
			_play("Roar_Alert", _animator.get_animation("Roar_Alert").length / WARN_SECONDS)
			Sfx.play_at(self, "scream", global_position + Vector3.UP * 2.0, 2.0, 0.05, 60.0)
		Act.CHARGE:
			_act_left = CHARGE_SECONDS
			_play("Sprint", CHARGE_SPEED / SPRINT_PACE)
			_charge_direction = -global_basis.z
		Act.STUNNED:
			_act_left = STUN_SECONDS
			_play("Stagger", 1.0)
			Sfx.play_at(self, "smash", global_position + Vector3.UP, 3.0, 0.05, 60.0)
			Effects.puff(get_parent(), global_position + Vector3.UP * 1.5 + _charge_direction, Color(0.5, 0.48, 0.45, 0.8), 0.9)
		Act.SPIT:
			_act_left = SPIT_SECONDS
			_play("Attack_Bite", 0.9 * _animator.get_animation("Attack_Bite").length / SPIT_SECONDS)
			Sfx.play_at(self, "gas_burst", global_position + Vector3.UP * 2.0, 0.0, 0.05, 40.0)


func _advance_act(delta: float) -> void:
	_act_left -= delta
	var has_target := is_instance_valid(_target) and _target.is_inside_tree()
	match act:
		Act.WARN, Act.SPIT:
			velocity = Vector3.ZERO
			if has_target:
				_turn_toward(_target.global_position - global_position, delta)
		Act.CHARGE:
			_rush(delta)
		Act.STUNNED:
			velocity = Vector3.ZERO
	if _act_left > 0.0:
		return
	match act:
		Act.WARN:
			_begin(Act.CHARGE)
		Act.SPIT:
			if has_target:
				_spit(_target.global_position)
			act = Act.NONE
		_:
			act = Act.NONE


func _rush(delta: float) -> void:
	velocity = Vector3(_charge_direction.x * CHARGE_SPEED, 0.0 if is_on_floor() else velocity.y - _gravity * delta, _charge_direction.z * CHARGE_SPEED)
	move_and_slide()
	if is_instance_valid(_player) and _can_reach(_player, CHARGE_REACH):
		_player.receive_hit(CHARGE_DAMAGE)
		_player.velocity += _charge_direction * 9.0 + Vector3.UP * 2.0
		_play("Attack_Double_Shove", 1.0, SHOVE_CONTACT * 0.7)
		_act_left = 0.0
		return
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		if hit.get_collider() is CharacterBody3D or hit.get_normal().dot(_charge_direction) > -0.6:
			continue
		var damageable := Damageable.find_on(hit.get_collider() as Node)
		if damageable:
			damageable.apply_damage(obstacle_damage * 2.0, self)
		_begin(Act.STUNNED)
		return


## Cục đờm bay vòng cung rồi vỡ thành vùng khí độc.
func _spit(to: Vector3) -> void:
	var glob := MeshInstance3D.new()
	var shape := SphereMesh.new()
	shape.radius = 0.22
	shape.height = 0.44
	shape.radial_segments = 8
	shape.rings = 4
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.55, 0.9, 0.2)
	shape.material = material
	glob.mesh = shape
	var place := get_parent() as Node3D
	place.add_child(glob)
	var from := global_position + Vector3.UP * 3.2 - global_basis.z * 0.8
	to.y = global_position.y
	glob.global_position = from
	var tween := glob.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(func(progress: float) -> void:
		glob.global_position = from.lerp(to, progress) + Vector3.UP * sin(progress * PI) * 0.9, 0.0, 1.0, SPIT_FLIGHT)
	tween.tween_callback(func() -> void:
		var cloud: ThrowableData = (load("res://resources/items/grenade_gas.tres") as ThrowableData).duplicate()
		cloud.radius = 3.0
		cloud.seconds = 7.0
		HazardZone.create(place, to, HazardZone.Kind.GAS, cloud, null)
		glob.queue_free())


func _enrage() -> void:
	is_raging = true
	chase_speed *= RAGE_SPEED
	attack_cooldown *= 0.7
	# Nổi điên thì mắt rực hơn.
	for halo in _halos:
		halo.scale *= 1.7


func _on_damaged(amount: float, by: Node3D) -> void:
	is_awake = true
	super(amount * (STUN_DAMAGE_RATIO if act == Act.STUNNED else 1.0), by)
	if state == State.DEAD or is_raging or _health > max_health / 2.0:
		return
	_enrage()
	Sfx.play_at(self, "scream", global_position + Vector3.UP * 2.0, 5.0, 0.03, 80.0)
	if is_instance_valid(_player):
		_player.notified.emit("%s nổi điên và gọi bầy!" % display_name)
	_call_minions.call_deferred()


func _call_minions() -> void:
	var lab := get_parent() as TestLab
	if lab == null:
		return
	for i in MINIONS:
		var minion := lab.add_zombie(MINION, (lab.get_node("Minions").get_child(i) as Node3D).transform)
		if is_instance_valid(_player):
			minion.join_horde(_player.global_position)


func _die() -> void:
	super()
	remove_from_group(BOSS_GROUP)
	_eyes.hide()
	TechCrate.drop(get_tree().current_scene if get_tree().current_scene else get_parent(), LOOT, global_position, global_position + Vector3.UP * 1.5)
	if is_instance_valid(_player):
		_player.notified.emit("Đã hạ %s! Hòm kỹ thuật rơi ra cạnh xác." % display_name)
