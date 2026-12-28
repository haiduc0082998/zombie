class_name Nutrition
extends RefCounted
## Dinh dưỡng: năng lượng (độ no) tụt nhanh, đạm và vitamin tụt chậm qua nhiều ngày.
## Không món nào đủ cả ba, nên ăn mãi một món thì no mà vẫn thiếu chất.

const MAX_VALUE := 100.0
const LOW := 25.0
## Mỗi giây. Một ngày trong game dài khoảng 300 giây.
const PROTEIN_DRAIN := 0.065
const VITAMIN_DRAIN := 0.045

var energy := 70.0
var protein := 75.0
var vitamins := 75.0
var energy_drain := 0.17


func advance(delta: float, effort: float) -> void:
	energy = maxf(energy - energy_drain * effort * delta, 0.0)
	protein = maxf(protein - PROTEIN_DRAIN * delta, 0.0)
	vitamins = maxf(vitamins - VITAMIN_DRAIN * delta, 0.0)


func take(energy_gain: float, protein_gain: float, vitamin_gain: float) -> void:
	energy = clampf(energy + energy_gain, 0.0, MAX_VALUE)
	protein = clampf(protein + protein_gain, 0.0, MAX_VALUE)
	vitamins = clampf(vitamins + vitamin_gain, 0.0, MAX_VALUE)


func lacks_protein() -> bool:
	return protein < LOW


func lacks_vitamins() -> bool:
	return vitamins < LOW


## Thiếu đạm thì vết thương lâu lành.
func healing_multiplier() -> float:
	return 0.5 if lacks_protein() else 1.0
