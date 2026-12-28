class_name Effects
extends RefCounted
## Hiệu ứng nhìn dùng chung cho vũ khí hạng nặng: nổ, khói, vệt đạn. Chỉ để nhìn, không gây sát thương.

const TRACER_SECONDS := 0.07

static var _puff: QuadMesh
static var _tracer_material: StandardMaterial3D


## Quả cầu lửa, khói và đất đá văng ra.
static func explosion(parent: Node3D, at: Vector3, radius: float) -> void:
	var fire := _burst(parent, at, Color(1.0, 0.55, 0.15, 0.95), 16, 0.45, radius * 1.5, radius * 0.35)
	fire.color_ramp = _ramp(Color(1.0, 0.85, 0.5, 1.0), Color(0.5, 0.1, 0.02, 0.0))
	# Lửa vẽ trước khói, không thì khói đen che mất chớp lửa.
	fire.sorting_offset = radius
	var smoke := _burst(parent, at, Color.WHITE, 14, 2.2, radius * 0.6, radius * 0.45)
	smoke.gravity = Vector3(0.2, 1.2, 0.0)
	smoke.color_ramp = _ramp(Color(0.16, 0.14, 0.13, 0.75), Color(0.35, 0.33, 0.31, 0.0))
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.7, 0.35)
	light.light_energy = 5.0
	light.omni_range = radius * 2.5
	parent.add_child(light)
	light.global_position = at + Vector3.UP * 0.5
	var tween := light.create_tween()
	tween.tween_property(light, "light_energy", 0.0, 0.35)
	tween.tween_callback(light.queue_free)


## Một cụm khói nhỏ tan nhanh.
static func puff(parent: Node3D, at: Vector3, color: Color, size := 0.5) -> void:
	var cloud := _burst(parent, at, Color.WHITE, 8, 0.6, size * 2.0, size)
	cloud.color_ramp = _ramp(color, Color(color, 0.0))


## Khói hoặc lửa tỏa liên tục; ai gọi thì tự tắt `emitting` và dọn.
static func plume(parent: Node3D, color: Color, spread: float, size: float, seconds: float, amount: int, rise := 0.4) -> CPUParticles3D:
	var cloud := CPUParticles3D.new()
	cloud.mesh = _puff_mesh()
	cloud.amount = amount
	cloud.lifetime = seconds
	cloud.local_coords = false
	cloud.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	cloud.emission_sphere_radius = spread
	cloud.direction = Vector3.UP
	cloud.spread = 40.0
	cloud.gravity = Vector3(0.0, rise, 0.0)
	cloud.initial_velocity_min = 0.1
	cloud.initial_velocity_max = 0.5 + rise
	cloud.scale_amount_min = size * 0.7
	cloud.scale_amount_max = size * 1.3
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud.color_ramp = _ramp(color, Color(color, 0.0))
	parent.add_child(cloud)
	return cloud


static func tracer(parent: Node3D, from: Vector3, to: Vector3) -> void:
	var length := from.distance_to(to)
	if length < 0.5:
		return
	if _tracer_material == null:
		_tracer_material = StandardMaterial3D.new()
		_tracer_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_tracer_material.albedo_color = Color(1.0, 0.8, 0.35)
	var shape := BoxMesh.new()
	shape.size = Vector3(0.035, 0.035, length)
	shape.material = _tracer_material
	var line := MeshInstance3D.new()
	line.mesh = shape
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(line)
	var direction := (to - from) / length
	line.global_transform = Transform3D(Basis.looking_at(direction, Vector3.RIGHT if absf(direction.y) > 0.99 else Vector3.UP), (from + to) / 2.0)
	line.create_tween().tween_callback(line.queue_free).set_delay(TRACER_SECONDS)


static func _burst(parent: Node3D, at: Vector3, color: Color, amount: int, seconds: float, speed: float, size: float) -> CPUParticles3D:
	var burst := CPUParticles3D.new()
	burst.mesh = _puff_mesh()
	burst.color = color
	burst.amount = amount
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.lifetime = seconds
	burst.spread = 180.0
	burst.gravity = Vector3.ZERO
	burst.damping_min = speed * 0.8
	burst.damping_max = speed * 1.4
	burst.initial_velocity_min = speed * 0.4
	burst.initial_velocity_max = speed
	burst.scale_amount_min = size * 0.7
	burst.scale_amount_max = size * 1.4
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Hạt bay ra ngay lúc vào cây, nên phải đặt chỗ trước.
	burst.position = parent.to_local(at)
	parent.add_child(burst)
	burst.create_tween().tween_callback(burst.queue_free).set_delay(seconds + 0.3)
	return burst


static func _ramp(from: Color, to: Color) -> Gradient:
	var ramp := Gradient.new()
	ramp.set_color(0, from)
	ramp.set_color(1, to)
	return ramp


static func _puff_mesh() -> QuadMesh:
	if _puff:
		return _puff
	var gradient := _ramp(Color.WHITE, Color(1, 1, 1, 0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 32
	texture.height = 32
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	# Hạt chưa bay ra có cỡ 0; không giữ cỡ thì chúng hiện thành một cục đen ở miệng khói.
	material.billboard_keep_scale = true
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = texture
	_puff = QuadMesh.new()
	_puff.size = Vector2(1.6, 1.6)
	_puff.material = material
	return _puff
