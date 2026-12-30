class_name AttachmentData
extends ItemData
## Phụ kiện gắn lên súng. Gốc mô hình là chỗ chạm vào súng, nòng hướng -Z.

enum Slot { OPTIC, MUZZLE, GRIP, MAGAZINE }

const SLOT_NAMES: Dictionary[Slot, String] = {
	Slot.OPTIC: "Ống ngắm", Slot.MUZZLE: "Đầu nòng", Slot.GRIP: "Tay cầm", Slot.MAGAZINE: "Băng đạn",
}

@export_group("Phụ kiện")
@export var slot := Slot.OPTIC
## Góc nhìn khi ngắm, càng nhỏ càng phóng to. 0 = theo súng.
@export var aim_fov := 0.0
## Ngắm thì hiện vòng kính thay cho khẩu súng.
@export var has_lens := false
## Tâm kính cao hơn chỗ gắn bao nhiêu.
@export var sight_height := 0.0
## Các hệ số nhân với chỉ số của súng.
@export var recoil_scale := 1.0
@export var spread_scale := 1.0
@export var noise_scale := 1.0
@export var reload_scale := 1.0
@export var magazine_scale := 1.0
@export var hides_flash := false
## Chiếu tia laser tới chỗ sẽ bắn trúng.
@export var has_laser := false
