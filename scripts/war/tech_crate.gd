class_name TechCrate
extends "res://scripts/loot/loot_container.gd"
## Hòm kỹ thuật văng ra khi trực thăng địch hoặc boss bị hạ: khói xanh báo chỗ cho tới khi có người mở.
## Súng bên trong đã lắp sẵn phụ kiện và đầy đạn.

const GROUP := "tech_crates"
## Không preload: cảnh này dùng chính script này.
const SCENE := "res://scenes/war/tech_crate.tscn"
const ITEM_PATH := "res://resources/items/%s.tres"
const TOSS_SECONDS := 1.1
const TOSS_HEIGHT := 3.0
const GLOW := Color(0.25, 0.9, 1.0)
## Phụ kiện lắp sẵn, theo loại súng nhận được; súng bắn tỉa thì thay kính chấm đỏ bằng ống ngắm 8x.
const KIT: Array[String] = ["red_dot", "compensator", "vertical_grip", "extended_mag"]
const SNIPERS: Array[StringName] = [&"m82", &"awm"]
## Mỗi hòm có thêm một phần ngẫu nhiên trong số này.
const BONUSES: Array[Array] = [
	[["awm", 1], ["ammo_338", 20]],
	[["m4a1", 1], ["ammo_556", 120]],
	[["p90", 1], ["ammo_57", 120]],
	[["scope_8x", 1], ["suppressor", 1], ["quick_mag", 1]],
]

## Chỗ văng ra, tọa độ thế giới; Vector3.INF = đã nằm sẵn dưới đất.
var thrown_from := Vector3.INF

var _smoke: CPUParticles3D
var _light := OmniLight3D.new()


## Đặt một hòm mới với đồ trong `contents` ([id, số lượng]) cộng một phần thưởng ngẫu nhiên.
static func drop(parent: Node, contents: Array[Array], at: Vector3, from: Vector3) -> TechCrate:
	var crate: TechCrate = (load(SCENE) as PackedScene).instantiate()
	crate.position = at
	crate.rotation.y = randf() * TAU
	crate.thrown_from = from
	parent.add_child(crate)
	for entry: Array in contents + BONUSES.pick_random():
		crate._put(entry[0], entry[1])
	return crate


## Dựng lại hòm từ bản lưu, xem pack().
static func restore(parent: Node, state: Dictionary) -> void:
	var crate: TechCrate = (load(SCENE) as PackedScene).instantiate()
	crate.transform = state["transform"]
	parent.add_child(crate)
	if state["searched"]:
		crate.load_state(state)
		crate._stop_beacon()
	else:
		crate._inventory.unpack(state["items"])


## Chỗ trống ngoài trời gần xác xe nhất mà đi bộ tới được; `gap` là khoảng cách từ tâm xác.
static func find_spot(world: World3D, center: Vector3, gap: float, player: Vector3) -> Vector3:
	var start := randf() * TAU
	for ring in 9:
		for step in 8:
			var side := Vector2.from_angle(start + TAU * step / 8.0) * (gap + ring * 3.0)
			var spot := WorldEvents.open_ground(world, center + Vector3(side.x, 0.0, side.y))
			# Không rơi trúng đầu người chơi, không bị kéo ngược vào xác xe.
			if spot.is_finite() and spot.distance_to(player) > 2.0 and Vector2(spot.x - center.x, spot.z - center.z).length() > gap - 0.5:
				return spot
	var beside := center + Vector3(cos(start), 0.0, sin(start)) * gap
	var hit := world.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			Vector3(beside.x, center.y + 3.0, beside.z), Vector3(beside.x, -1.0, beside.z), 1))
	return hit.position if hit else Vector3(beside.x, 0.0, beside.z)


func _ready() -> void:
	super()
	add_to_group(GROUP)
	$Interactable.interacted.connect(func(_by: Node3D) -> void: _stop_beacon())
	_light.light_color = GLOW
	_light.light_energy = 1.6
	_light.omni_range = 5.0
	_light.position.y = 1.1
	add_child(_light)
	_smoke = Effects.plume(self, Color(GLOW, 0.5), 0.2, 1.5, 7.0, 36, 0.5)
	_smoke.position.y = 0.8
	_smoke.visibility_aabb = AABB(Vector3(-8, 0, -8), Vector3(16, 30, 16))
	if not thrown_from.is_finite():
		_rebake()
		return
	$Shape.disabled = true
	_smoke.emitting = false
	var start := to_local(thrown_from)
	_fly(0.0, start)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(_fly.bind(start), 0.0, 1.0, TOSS_SECONDS)
	tween.tween_callback(_land)


func pack() -> Dictionary:
	return {"transform": global_transform, "items": _inventory.pack(), "searched": is_searched}


func _fly(progress: float, start: Vector3) -> void:
	$Mesh.position = start.lerp(Vector3.ZERO, progress) + Vector3.UP * sin(progress * PI) * TOSS_HEIGHT
	$Mesh.rotation.x = (1.0 - progress) * TAU


func _land() -> void:
	$Mesh.transform = Transform3D.IDENTITY
	$Shape.disabled = false
	_smoke.emitting = true
	Sfx.play_at(self, "crash", global_position, 2.0, 0.05, 60.0)
	_rebake()


func _rebake() -> void:
	get_tree().call_group(ChunkStreamer.GROUP, "rebake_at", global_position)


func _stop_beacon() -> void:
	_smoke.emitting = false
	_light.hide()


# Mỗi khẩu súng là một bản riêng; đồ thường thì dồn thành chồng.
func _put(id: String, count: int) -> void:
	var item: ItemData = load(ITEM_PATH % id)
	if not item is WeaponData:
		_inventory.add(item.make_instance(), count)
		return
	for i in count:
		var gun: WeaponData = item.make_instance()
		for part_id in KIT:
			var part: AttachmentData = load(ITEM_PATH % ("scope_8x" if part_id == "red_dot" and SNIPERS.has(gun.id) else part_id))
			if gun.can_attach(part):
				gun.attach(part)
		gun.set_found_rounds(gun.capacity())
		_inventory.add(gun, 1)
