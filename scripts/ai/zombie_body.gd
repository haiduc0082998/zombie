class_name ZombieBody
extends Node3D
## Thân zombie bằng lưới tam giác có xương, nướng sẵn trong assets/characters/zombies/ (tools/make_zombies.gd).
## Mỗi loại một lưới tên trùng với scene; mọi loại chung bộ xương và động tác. Động tác chỉ chạy khi gọi advance(),
## để con ở xa chạy thưa nhịp.

const FOLDER := "res://assets/characters/zombies/"
## Loại có nhiều hình: "zombie", "zombie_1", "zombie_2"...
const VARIANTS: Dictionary[String, int] = {"zombie": 4}
const BLEND := 0.18
## Giây tay vồ tới xa nhất, khi phát ở tốc độ 1.
const SWIPE_CONTACT := 0.37
## Tốc độ (m/s) mà bàn chân khớp với mặt đất khi phát ở tốc độ 1, với mô hình cỡ 1.
const WALK_PACE := 0.6
const RUN_PACE := 1.55
const SPRINT_PACE := 2.9
const CRAWL_PACE := 0.55
const BLOOD_EYES := Color(1.0, 0.06, 0.03)
const BLOOD_STAIN := Color(0.8, 0.32, 0.3, 0.55)

static var _plain: ShaderMaterial
static var _blood: ShaderMaterial

var animator: AnimationPlayer
var skeleton: Skeleton3D
var mesh: MeshInstance3D

var _aim: ArmAim


static func create(id: String, is_blood := false) -> ZombieBody:
	var body := ZombieBody.new()
	body.name = "Visual"
	# Mô hình gốc nhìn về +Z, còn game coi -Z là phía trước.
	body.rotation.y = PI
	var rig: Node3D = (load(FOLDER + "rig.scn") as PackedScene).instantiate()
	body.add_child(rig)
	body.animator = rig.get_node("AnimationPlayer")
	body.skeleton = rig.get_node("Zombie_Rig/Skeleton3D")
	body.mesh = body.skeleton.get_node("Mesh")
	var variant := randi() % VARIANTS.get(id, 1) as int
	body.mesh.mesh = load(FOLDER + (id if variant == 0 else "%s_%d" % [id, variant]) + ".res")
	body.mesh.material_override = material(is_blood)
	# Tư thế vươn tay, ngã ra ngoài khung của dáng đứng.
	body.mesh.extra_cull_margin = 0.6
	body.play("Idle")
	body.animator.advance(randf() * 2.0)
	return body


static func material(is_blood: bool) -> ShaderMaterial:
	if _plain == null:
		_plain = ShaderMaterial.new()
		_plain.shader = load("res://shaders/zombie.gdshader")
		_blood = _plain.duplicate()
		_blood.set_shader_parameter("eye_color", BLOOD_EYES)
		_blood.set_shader_parameter("stain", BLOOD_STAIN)
	return _blood if is_blood else _plain


func play(animation: String, speed := 1.0, from := 0.0) -> void:
	animator.play(animation, BLEND, speed)
	if from > 0.0:
		animator.seek(from)


func is_playing(prefix: String) -> bool:
	return animator.is_playing() and animator.current_animation.begins_with(prefix)


func advance(delta: float) -> void:
	animator.advance(delta)


## Động tác tự chạy tiếp mà không cần ai gọi advance(), dùng cho cái chết và hình trang trí.
func run_by_itself() -> void:
	animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE


## Đi, chạy hay đứng theo tốc độ thật, để chân không trượt.
func move(speed: float, is_crawling := false) -> void:
	speed /= maxf(global_basis.y.length(), 0.01)
	if is_crawling:
		play("Prone_Crawl", clampf(speed / CRAWL_PACE, 0.12, 3.0))
	elif speed < 0.15:
		play("Idle")
	elif speed < 1.1:
		play("Walk", speed / WALK_PACE)
	elif speed < 2.3:
		play("Run", speed / RUN_PACE)
	else:
		play("Sprint", speed / SPRINT_PACE)


## Gắn vật vào một xương, ví dụ súng vào "hand.R".
func attach(node: Node3D, bone: String) -> void:
	var holder := BoneAttachment3D.new()
	holder.bone_name = bone
	skeleton.add_child(holder)
	holder.add_child(node)


## 0 = tay theo động tác, 1 = hai tay chĩa thẳng ra trước như cầm súng.
func set_aim(amount: float) -> void:
	if _aim == null:
		if amount <= 0.0:
			return
		_aim = ArmAim.new()
		skeleton.add_child(_aim)
	_aim.influence = amount
	_aim.active = amount > 0.01


class ArmAim extends SkeletonModifier3D:
	## Mỗi xương: xương kế tiếp và hướng phải chĩa tới (+Z là phía trước của mô hình).
	const POSE: Dictionary[String, Array] = {
		"upper_arm.R": ["forearm.R", Vector3(0.1, -0.75, 0.65)], "forearm.R": ["hand.R", Vector3(-0.35, 0.3, 0.9)],
		"upper_arm.L": ["forearm.L", Vector3(0.15, -0.5, 0.85)], "forearm.L": ["hand.L", Vector3(0.45, 0.2, 0.87)],
	}

	func _process_modification_with_delta(_delta: float) -> void:
		var skeleton := get_skeleton()
		for bone: String in POSE:
			var index := skeleton.find_bone(bone)
			var pose := skeleton.get_bone_global_pose(index)
			var reach := skeleton.get_bone_global_pose(skeleton.find_bone(POSE[bone][0])).origin - pose.origin
			var turn := Quaternion(reach.normalized(), (POSE[bone][1] as Vector3).normalized())
			skeleton.set_bone_global_pose(index, Transform3D(Basis(turn) * pose.basis, pose.origin))
