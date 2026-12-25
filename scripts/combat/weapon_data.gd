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

@export_storage var rounds_loaded := 0


func make_instance() -> ItemData:
	return duplicate()
