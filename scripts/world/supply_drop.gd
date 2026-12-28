class_name SupplyDrop
extends Node3D
## Thùng tiếp tế: rơi bằng dù xuống đúng `position`, rồi phun khói đỏ để tìm từ xa. Tiếng rơi gọi zombie tới.

signal landed

const GROUP := "supply_drops"
const CRATE := preload("res://scenes/city/containers/military_crate.tscn")
const FALL_HEIGHT := 45.0
const FALL_SECONDS := 9.0
const LAND_NOISE := 40.0
const SMOKE_SECONDS := 240.0
const ROLLS := 6

var has_landed := false

## Thùng của bản lưu: đã nằm sẵn dưới đất với đồ còn lại.
var saved_state: Variant

var _crate: StaticBody3D
var _parachute := MeshInstance3D.new()


func _ready() -> void:
	add_to_group(GROUP)
	_crate = CRATE.instantiate()
	_crate.set("display_name", "thùng tiếp tế")
	var table: LootTable = load("res://resources/loot/military.tres").duplicate()
	table.min_rolls = ROLLS
	table.max_rolls = ROLLS + 2
	_crate.set("table", table)
	# Phải nhìn thấy từ xa lúc đang rơi.
	(_crate.get_node("Mesh") as MeshInstance3D).visibility_range_end = 0.0
	if has_landed:
		add_child(_crate)
		if saved_state != null:
			_crate.load_state(saved_state)
		return
	_crate.position.y = FALL_HEIGHT
	_set_solid(false)
	add_child(_crate)
	_add_parachute()
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(_crate, "position:y", 0.0, FALL_SECONDS)
	tween.tween_callback(_land)


func pack() -> Dictionary:
	return {"position": global_position, "state": _crate.save_state()}


func _land() -> void:
	has_landed = true
	Sfx.play_at(self, "crash", global_position, 6.0, 0.05, 90.0)
	_set_solid(true)
	_parachute.queue_free()
	add_child(_make_smoke())
	get_tree().call_group("zombies", "hear_noise", global_position, LAND_NOISE)
	get_tree().call_group(ChunkStreamer.GROUP, "rebake_at", global_position)
	landed.emit()


func _set_solid(is_solid: bool) -> void:
	for shape in _crate.find_children("*", "CollisionShape3D", true, false):
		(shape as CollisionShape3D).disabled = not is_solid


func _add_parachute() -> void:
	var canopy := SphereMesh.new()
	canopy.radius = 2.2
	canopy.height = 2.0
	canopy.is_hemisphere = true
	canopy.radial_segments = 10
	canopy.rings = 3
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.85, 0.32, 0.2)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	canopy.material = material
	_parachute.mesh = canopy
	_parachute.position.y = 3.2
	_crate.add_child(_parachute)


func _make_smoke() -> CPUParticles3D:
	var puff := QuadMesh.new()
	puff.size = Vector2(1.6, 1.6)
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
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
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_color = Color(0.8, 0.16, 0.12, 0.5)
	material.albedo_texture = texture
	material.disable_fog = true
	puff.material = material
	var smoke := CPUParticles3D.new()
	smoke.name = "Smoke"
	smoke.mesh = puff
	smoke.amount = 40
	smoke.lifetime = 8.0
	smoke.position = Vector3(0.0, 0.8, 0.0)
	smoke.direction = Vector3.UP
	smoke.spread = 6.0
	smoke.gravity = Vector3(0.25, 0.0, 0.1)
	smoke.initial_velocity_min = 2.6
	smoke.initial_velocity_max = 3.4
	smoke.scale_amount_min = 0.9
	smoke.scale_amount_max = 1.8
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.visibility_aabb = AABB(Vector3(-8, 0, -8), Vector3(24, 34, 24))
	get_tree().create_timer(SMOKE_SECONDS, false).timeout.connect(smoke.set_emitting.bind(false))
	return smoke
