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
## Zombie trong bán kính này nghe thấy tiếng súng.
@export var noise_radius := 30.0

@export_storage var rounds_loaded := 0


func make_instance() -> ItemData:
	return duplicate()
