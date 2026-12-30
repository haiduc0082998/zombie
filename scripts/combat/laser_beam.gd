class_name LaserBeam
extends Node3D
## Tia laser từ thân súng tới chỗ đạn sẽ trúng, kèm một chấm sáng. WeaponHolder gọi mỗi khung hình.

const COLOR := Color(1.0, 0.08, 0.05)
const WIDTH := 0.0035
## Không trúng gì thì tia tắt dần ở khoảng này.
const REACH := 60.0
const HIT_MASK := 1 | 8

var _line := MeshInstance3D.new()
var _dot := MeshInstance3D.new()


func _init() -> void:
	top_level = true
	visible = false
	var box := BoxMesh.new()
	box.size = Vector3(WIDTH, WIDTH, 1.0)
	box.material = _glow(0.4)
	_line.mesh = box
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 8
	ball.rings = 4
	ball.material = _glow(1.0)
	_dot.mesh = ball
	for part: MeshInstance3D in [_line, _dot]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(part)


## `from`: chỗ gắn đèn. Tia chạy tới điểm giữa màn hình, nên chấm luôn nằm đúng tâm ngắm.
func aim(from: Vector3, eye: Node3D) -> void:
	var start := eye.global_position
	var forward := -eye.global_basis.z
	var hit := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(start, start + forward * REACH, HIT_MASK))
	var end: Vector3 = start + forward * REACH if hit.is_empty() else hit.position
	var length := from.distance_to(end)
	if length < 0.05:
		hide()
		return
	show()
	global_transform = Transform3D(Basis.IDENTITY, from)
	_line.global_transform = Transform3D(Basis.looking_at(end - from, eye.global_basis.y), (from + end) / 2.0)
	_line.scale = Vector3(1.0, 1.0, length)
	_dot.visible = not hit.is_empty()
	# Càng xa chấm càng to, để vẫn thấy được.
	_dot.global_position = end - forward * 0.01
	_dot.scale = Vector3.ONE * clampf(start.distance_to(end) * 0.005, 0.012, 0.16)


static func _glow(strength: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.disable_fog = true
	material.albedo_color = Color(COLOR, strength)
	return material
