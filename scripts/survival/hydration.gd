class_name Hydration
extends RefCounted
## Nước và muối khoáng. Đổ mồ hôi mất cả hai; uống nước lã chỉ bù nước nên muối còn lại bị loãng ra.
## Luật chơi đơn giản hóa, không phải hướng dẫn y tế.

const MAX_VALUE := 100.0
## Dưới mức này thì yếu cơ, dưới CRAMP thì chuột rút.
const LOW_SALT := 25.0
const CRAMP := 10.0
const SALT_DRAIN := 0.03
const SPRINT_SALT_DRAIN := 0.08
## Mất thêm mỗi giây khi mồ hôi ra nhiều nhất (nóng 100).
const SWEAT_WATER := 0.2
const SWEAT_SALT := 0.15
## Mỗi điểm nước lã làm loãng chừng này điểm muối.
const DILUTION := 0.12

var water := 60.0
var salt := 80.0
var water_drain := 0.25


## `sweat`: 0 = khô ráo, 1 = mồ hôi như tắm.
func advance(delta: float, effort: float, is_sprinting: bool, sweat: float) -> void:
	water = maxf(water - (water_drain * effort + SWEAT_WATER * sweat) * delta, 0.0)
	salt = maxf(salt - (SALT_DRAIN * minf(effort, 1.0) + (SPRINT_SALT_DRAIN if is_sprinting else 0.0) + SWEAT_SALT * sweat) * delta, 0.0)


func take(water_gain: float, salt_gain: float) -> void:
	var before := water
	water = clampf(water + water_gain, 0.0, MAX_VALUE)
	# Đồ uống có sẵn muối khoáng thì không làm loãng.
	var dilution := maxf(water - before, 0.0) * DILUTION if salt_gain <= 0.0 else 0.0
	salt = clampf(salt + salt_gain - dilution, 0.0, MAX_VALUE)


func is_low_on_salt() -> bool:
	return salt < LOW_SALT


func has_cramps() -> bool:
	return salt < CRAMP


func stamina_multiplier() -> float:
	return 0.7 if is_low_on_salt() else 1.0


func speed_multiplier() -> float:
	return 0.88 if has_cramps() else 1.0
