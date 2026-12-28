class_name BodyHeat
extends RefCounted
## Thân nhiệt hai phía: `warmth` (100 = ấm, 0 = lạnh cóng) và `heat` (0 = mát, 100 = sốc nhiệt).
## Quần áo giữ hơi ấm: đỡ lạnh ban đêm nhưng làm nóng thêm giữa trưa.

const MAX_VALUE := 100.0
const HOT := 35.0
const HEAT_EXHAUSTION := 65.0
const HEATSTROKE := 90.0
const HEATSTROKE_DAMAGE := 0.8
## Cảm giác nóng quá mức này thì cơ thể không tỏa nhiệt kịp.
const COMFORTABLE_HEAT := 0.5
const HEATING := 1.8
const COOLING := 1.0
const BARE_FACTOR := 0.6
const CLOTHES_FACTOR := 0.8
const SPRINT_HEAT := 0.25
## Mỗi điểm nước uống vào làm mát chừng này.
const DRINK_COOLING := 0.4

var warmth := 100.0
var heat := 0.0
var warmth_drain := 0.55
var warmth_regen := 1.2
var fire_warmth_regen := 8.0
## Hơi lạnh còn lại dưới mức này thì cơ thể tự ấm lên được.
var comfortable_chill := 0.25


## `chill`, `hotness`: trời lạnh và nóng cỡ nào ở chỗ đang đứng, xem WorldClock.
func advance(delta: float, chill: float, hotness: float, insulation: float, is_near_fire: bool, is_sprinting: bool) -> void:
	var cold := chill * (1.0 - insulation)
	if is_near_fire:
		warmth += fire_warmth_regen * delta
	elif cold <= comfortable_chill:
		warmth += warmth_regen * delta
	else:
		warmth -= warmth_drain * cold * delta
	warmth = clampf(warmth, 0.0, MAX_VALUE)
	var excess := felt_heat(hotness, insulation, is_sprinting) - COMFORTABLE_HEAT
	heat = clampf(heat + (excess * HEATING if excess > 0.0 else -COOLING) * delta, 0.0, MAX_VALUE)


static func felt_heat(hotness: float, insulation: float, is_sprinting: bool) -> float:
	return hotness * (BARE_FACTOR + insulation * CLOTHES_FACTOR) + (SPRINT_HEAT if is_sprinting and hotness > 0.2 else 0.0)


func drink(water: float) -> void:
	heat = maxf(heat - maxf(water, 0.0) * DRINK_COOLING, 0.0)


## Lượng mồ hôi, 0 tới 1.
func sweat() -> float:
	return heat / MAX_VALUE


func is_hot() -> bool:
	return heat >= HOT


func is_overheated() -> bool:
	return heat >= HEAT_EXHAUSTION


func has_heatstroke() -> bool:
	return heat >= HEATSTROKE


func damage_per_second() -> float:
	return HEATSTROKE_DAMAGE if has_heatstroke() else 0.0


func stamina_multiplier() -> float:
	return 0.5 if is_overheated() else 0.8 if is_hot() else 1.0


func speed_multiplier() -> float:
	return 0.8 if has_heatstroke() else 0.9 if is_overheated() else 1.0
