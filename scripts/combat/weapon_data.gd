class_name WeaponData
extends ItemData
## Định nghĩa một loại súng. Mỗi khẩu trong game là một bản sao riêng để nhớ số đạn trong băng.

@export_group("Súng")
@export var ammo: ItemData
@export var magazine_size := 12
@export var damage := 25.0
@export var max_range := 60.0
## Thời gian tối thiểu giữa hai phát, tính bằng giây.
@export var fire_interval := 0.18
@export var reload_time := 1.4
@export var recoil_degrees := 1.6
## Độ tản khi bắn từ hông; khi ngắm thì gần như bằng 0.
@export var hip_spread_degrees := 1.8
@export var aim_fov := 52.0
## Giữ chuột để bắn liên tục.
@export var automatic := false
## Vũ khí cận chiến không dùng đạn.
@export var is_melee := false
## Từ lúc bấm tới lúc lưỡi chạm mục tiêu, tính bằng giây.
@export var strike_delay := 0.1
## Bổ từ trên đầu xuống (rìu) thay vì chém ngang và đâm (dao).
@export var is_overhead := false
## Số viên mỗi phát, súng săn bắn chùm nhiều viên.
@export var pellets := 1
## Sức phá tường mỗi phát; âm = bằng `damage`.
@export var wall_damage := -1.0
## Đập được tường gạch.
@export var breaks_brick := false
@export var grip_position := Vector3(0.0, -0.08, 0.04)
## Vị trí tay trái; Vector3.ZERO = chỉ cầm một tay.
@export var support_position := Vector3.ZERO
## Độ cao đường ngắm so với gốc mô hình.
@export var sight_height := 0.024
@export var muzzle_position := Vector3(0.0, 0.0, -0.16)
## Zombie trong bán kính này nghe thấy tiếng súng.
@export var noise_radius := 30.0

## Bắn không bao giờ hết đạn, khỏi nạp.
@export var infinite_ammo := false
## Súng có sẵn kính ngắm liền thân: ngắm thì hiện vòng kính.
@export var has_lens := false

@export_group("Bệ phóng")
## Bắn ra quả đạn nổ bán kính chừng này thay vì tia đạn. 0 = súng thường.
@export var blast_radius := 0.0
@export var projectile_speed := 60.0
## Phải ngắm để khóa một chiếc xe hay máy bay rồi mới bắn được; tên lửa tự bám theo.
@export var needs_lock := false
## Bắn một phát rồi bỏ ống.
@export var is_disposable := false

@export_group("Dao khí nén")
## Sát thương cộng thêm khi xả khí vào vết đâm. 0 = dao thường.
@export var gas_damage := 0.0
## Bình nạp lại sau chừng này giây.
@export var gas_recharge := 2.5

@export_group("Phụ kiện")
## Loại phụ kiện gắn được, theo thứ tự AttachmentData.Slot.
@export_flags("Ống ngắm", "Đầu nòng", "Tay cầm", "Băng đạn") var accepts := 0
## Chỗ gắn từng loại; đầu nòng dùng `muzzle_position`.
@export var optic_mount := Vector3(0.0, 0.035, 0.0)
@export var grip_mount := Vector3(0.0, -0.025, -0.24)
@export var magazine_mount := Vector3(0.0, -0.15, -0.08)

@export_storage var rounds_loaded := 0
@export_storage var attachments: Dictionary[AttachmentData.Slot, AttachmentData] = {}
## Hình của súng khi chưa gắn gì; null nếu chưa từng gắn.
@export_storage var _bare_mesh: Mesh

## Mỗi tổ hợp súng và phụ kiện chỉ gộp một lần.
static var _assembled: Dictionary[Array, ArrayMesh] = {}


func make_instance() -> ItemData:
	var copy: WeaponData = duplicate()
	copy.attachments = attachments.duplicate()
	if is_disposable:
		copy.rounds_loaded = magazine_size
	return copy


## Đặt số đạn có sẵn khi súng được tìm thấy; ống phóng dùng một lần thì luôn còn nguyên quả.
func set_found_rounds(count: int) -> void:
	rounds_loaded = magazine_size if is_disposable else (0 if is_melee else count)


func make_endless() -> void:
	infinite_ammo = true
	rounds_loaded = capacity()
	display_name += " (vô hạn đạn)"


func can_attach(item: AttachmentData) -> bool:
	return accepts & (1 << item.slot) != 0


## Gắn phụ kiện, trả về món cũ ở chỗ đó (null nếu trống).
func attach(item: AttachmentData) -> AttachmentData:
	var old: AttachmentData = attachments.get(item.slot)
	attachments[item.slot] = item
	_rebuild()
	return old


func detach(slot: AttachmentData.Slot) -> void:
	attachments.erase(slot)
	_rebuild()


func capacity() -> int:
	return roundi(magazine_size * _scale(&"magazine_scale"))


## Bớt đạn thừa sau khi tháo băng đạn mở rộng, trả về số viên lấy ra.
func unload_excess() -> int:
	var excess := maxi(rounds_loaded - capacity(), 0)
	rounds_loaded -= excess
	return excess


func recoil() -> float:
	return recoil_degrees * _scale(&"recoil_scale")


func spread() -> float:
	return hip_spread_degrees * _scale(&"spread_scale")


func noise() -> float:
	return noise_radius * _scale(&"noise_scale")


func reload_seconds() -> float:
	return reload_time * _scale(&"reload_scale")


func zoom_fov() -> float:
	var optic: AttachmentData = attachments.get(AttachmentData.Slot.OPTIC)
	return optic.aim_fov if optic and optic.aim_fov > 0.0 else aim_fov


func sight() -> float:
	var optic: AttachmentData = attachments.get(AttachmentData.Slot.OPTIC)
	return optic_mount.y + optic.sight_height if optic else sight_height


func looks_through_lens() -> bool:
	var optic: AttachmentData = attachments.get(AttachmentData.Slot.OPTIC)
	return optic.has_lens if optic else has_lens


func hides_flash() -> bool:
	return attachments.values().any(func(item: AttachmentData) -> bool: return item.hides_flash)


func _scale(property: StringName) -> float:
	var total := 1.0
	for item: AttachmentData in attachments.values():
		total *= item.get(property)
	return total


func _mount(slot: AttachmentData.Slot) -> Vector3:
	return [optic_mount, muzzle_position, grip_mount, magazine_mount][slot]


# Gộp súng và phụ kiện thành một mesh, nên hình trên tay, icon và đồ rơi đều tự đúng.
func _rebuild() -> void:
	if _bare_mesh == null:
		_bare_mesh = mesh
	if attachments.is_empty():
		mesh = _bare_mesh
		return
	var key: Array = [_bare_mesh]
	for slot: AttachmentData.Slot in AttachmentData.Slot.values():
		key.append(attachments.get(slot))
	if not _assembled.has(key):
		var merger := MeshMerger.new()
		merger.add(_bare_mesh)
		for slot in attachments:
			merger.add(attachments[slot].mesh, Transform3D(Basis.IDENTITY, _mount(slot)))
		_assembled[key] = merger.commit()
	mesh = _assembled[key]
