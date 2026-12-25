class_name GearData
extends ItemData
## Đồ mặc trên người: mũ, áo giáp, áo chiến thuật, balo.

## Tỉ lệ sát thương được chặn, 0.3 = giảm 30%.
@export_range(0.0, 0.9) var protection := 0.0
## Số ô đồ được thêm khi mặc.
@export var extra_slots := 0
## Cộng thêm vào tốc độ di chuyển, 0.1 = nhanh hơn 10%.
@export var speed_bonus := 0.0
## Giảm thời gian nạp đạn, 0.2 = nhanh hơn 20%.
@export_range(0.0, 0.8) var reload_bonus := 0.0
## Tỉ lệ hơi lạnh được cản, 0.2 = bớt lạnh 20%.
@export_range(0.0, 0.8) var warmth := 0.0
