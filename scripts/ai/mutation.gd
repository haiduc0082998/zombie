class_name Mutation
extends RefCounted
## Zombie mạnh dần theo số đêm trăng máu đã qua ("giai đoạn"), và danh sách các loại đột biến.
## Loại mới: scene kế thừa zombie.tscn trong scenes/zombies/, rồi thêm một dòng vào LIST.

const PATH := "res://scenes/zombies/%s.tscn"
## Mỗi dòng: tên scene, tên hiện lên màn hình, giai đoạn bắt đầu có, tỉ lệ gặp (zombie thường là 10).
const LIST: Array[Array] = [
	["bomber", "con phát nổ", 1, 1.5],
	["toxic", "con mang độc", 1, 2.0],
	["wrecker", "con phá căn cứ", 2, 1.2],
	["gunner", "con dùng súng", 2, 1.4],
	["leaper", "con nhảy vồ", 3, 2.0],
	["stalker", "con tàng hình", 3, 1.2],
	["shaman", "con hồi máu cho bầy", 4, 0.9],
]
## Mỗi giai đoạn sau khi xuất hiện thì gặp nhiều thêm, tới tối đa gấp đôi.
const GROWTH := 0.35
const MAX_GROWTH := 2.0
## Trước trăng máu đầu tiên thì ít con khó chơi.
const HARD_TYPES: Array[String] = ["brute", "screamer", "soldier_zombie"]
const CALM_RATIO := 0.4
## Trong đêm trăng máu: nhiều con chạy nhanh và con đột biến hơn.
const BLOOD_RUNNER_RATIO := 3.0
const BLOOD_MUTANT_RATIO := 2.0

## Theo giai đoạn 0, 1, 2...; quá cuối bảng thì giữ mức cuối.
const HEALTH: Array[float] = [0.8, 1.0, 1.15, 1.3, 1.5, 1.7, 2.0]
const DAMAGE: Array[float] = [0.7, 1.0, 1.1, 1.2, 1.3, 1.45, 1.6]
const SPEED: Array[float] = [0.92, 1.0, 1.03, 1.06, 1.09, 1.12, 1.15]
const CROWD: Array[int] = [28, 38, 46, 50]


static func at_stage(table: Array, stage: int) -> Variant:
	return table[clampi(stage, 0, table.size() - 1)]


## Gọi trước khi đưa con zombie vào cây cảnh.
static func strengthen(zombie: Zombie, stage: int) -> void:
	zombie.max_health *= at_stage(HEALTH, stage)
	zombie.player_damage *= at_stage(DAMAGE, stage)
	zombie.bite_damage *= at_stage(DAMAGE, stage)
	zombie.chase_speed *= at_stage(SPEED, stage)


## Tỉ lệ của loại thường ở giai đoạn này.
static func common_weight(id: String, base: float, stage: int, is_blood: bool) -> float:
	if stage <= 0 and HARD_TYPES.has(id):
		base *= CALM_RATIO
	return base * BLOOD_RUNNER_RATIO if is_blood and id == "runner" else base


## Tỉ lệ của một dòng trong LIST; 0 nếu chưa tới giai đoạn của nó.
static func mutant_weight(entry: Array, stage: int, is_blood: bool) -> float:
	if stage < entry[2]:
		return 0.0
	var growth := minf(1.0 + GROWTH * (stage - entry[2]), MAX_GROWTH)
	return entry[3] * growth * (BLOOD_MUTANT_RATIO if is_blood else 1.0)


## Tên các loại vừa xuất hiện khi bước vào giai đoạn này, ví dụ "con phát nổ, con mang độc".
static func newcomers(stage: int) -> String:
	var names: PackedStringArray = []
	for entry in LIST:
		if entry[2] == stage:
			names.append(entry[1])
	return ", ".join(names)
