class_name Rest
extends RefCounted
## Tỉnh táo: thức thì tụt dần, ngủ thì hồi. Cà phê chỉ che cơn buồn ngủ, không thay được giấc ngủ.

const MAX_VALUE := 100.0
const TIRED := 30.0
const EXHAUSTED := 10.0
## Mỗi giây thức: buồn ngủ sau chừng hai ngày.
const DRAIN := 0.11
## Mỗi giờ (trong game) nằm ngủ.
const PER_HOUR := 12.5

var value := 90.0


func advance(delta: float) -> void:
	value = maxf(value - DRAIN * delta, 0.0)


func sleep(hours: float, quality := 1.0) -> void:
	value = minf(value + PER_HOUR * hours * quality, MAX_VALUE)


func is_tired() -> bool:
	return value < TIRED


func is_exhausted() -> bool:
	return value < EXHAUSTED


## Tay run cỡ nào, 0 tới 1.
func tremor(is_energized: bool) -> float:
	return clampf(1.0 - value / TIRED, 0.0, 1.0) * (0.5 if is_energized else 1.0)


func stamina_multiplier(is_energized: bool) -> float:
	return 1.0 if is_energized else 0.6 if is_exhausted() else 0.8 if is_tired() else 1.0


func speed_multiplier(is_energized: bool) -> float:
	return 0.92 if is_exhausted() and not is_energized else 1.0
