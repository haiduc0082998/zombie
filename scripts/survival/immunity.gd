class_name Immunity
extends RefCounted
## Sức đề kháng: không tăng trực tiếp được, nó đi theo giấc ngủ, đạm, vitamin, đói và khát, chậm vài phút.
## Quyết định dễ mắc bệnh tới đâu, bệnh nặng lên nhanh hay chậm.

const MAX_VALUE := 100.0
const WEAK := 40.0
## Ở mức này mọi thứ như bình thường.
const NORMAL := 75.0
## Điểm đổi mỗi giây khi đi về mức mà cơ thể đáng có.
const DRIFT := 0.12
const WEAKEST_RISK := 2.0
const STRONGEST_RISK := 0.7

var level := NORMAL


static func target(rest: float, protein: float, vitamins: float, energy: float, water: float) -> float:
	return 0.25 * rest + 0.25 * protein + 0.25 * vitamins + 0.125 * energy + 0.125 * water


func advance(delta: float, wanted: float) -> void:
	level = move_toward(level, wanted, DRIFT * delta)


func is_weak() -> bool:
	return level < WEAK


## Nhân vào xác suất mắc và tốc độ bệnh nặng lên.
func risk() -> float:
	return remap(level, NORMAL, MAX_VALUE, 1.0, STRONGEST_RISK) if level >= NORMAL else remap(level, 0.0, NORMAL, WEAKEST_RISK, 1.0)
