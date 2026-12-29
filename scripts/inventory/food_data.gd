class_name FoodData
extends ItemData
## Đồ ăn hỏng dần. Mỗi chồng là một bản sao riêng để nhớ độ tươi; đồ hộp, mì ly không hỏng nên vẫn là ItemData.
## Hỏng nhanh hay chậm tùy món (`shelf_hours`), trời nóng thì nhanh, lạnh thì chậm, ẩm thì mau mốc.

const FRESH := 50.0
const SPOILED := 20.0
## Hai chồng lệch nhau dưới mức này thì dồn chung được.
const STACK_GAP := 12.0
const DAMP_FACTOR := 0.5
const STALE_MICROBES := 0.25
const SPOILED_MICROBES := 0.8

## Từ lúc mới tới lúc hỏng hẳn ở chỗ mát, khô, tính bằng giờ trong game.
@export var shelf_hours := 72.0
@export_storage var freshness := 100.0


func make_instance() -> ItemData:
	return duplicate()


func split() -> ItemData:
	return duplicate()


func has_state() -> bool:
	return true


func can_stack(other: ItemData) -> bool:
	var food := other as FoodData
	return food != null and food.id == id and absf(food.freshness - freshness) <= STACK_GAP and food.state_level() == state_level()


func blend(other: ItemData, own_count: int, other_count: int) -> void:
	freshness = (freshness * own_count + (other as FoodData).freshness * other_count) / (own_count + other_count)


func age(hours: float, heat: float, damp: float) -> bool:
	freshness = maxf(freshness - 100.0 / shelf_hours * hours * heat * (1.0 + DAMP_FACTOR * damp), 0.0)
	return true


## Đồ lục được đã nằm đó từ đầu dịch: càng về sau càng cũ.
func wear_as_found(random: RandomNumberGenerator, hours_passed: float) -> void:
	freshness = maxf(100.0 - random.randf_range(0.0, 30.0) - hours_passed / shelf_hours * 45.0, 5.0)


func state_level() -> int:
	return 0 if freshness >= FRESH else 1 if freshness >= SPOILED else 2


func state_text() -> String:
	return ["Còn tươi", "Hơi ôi, có thể đau bụng", "Đã hỏng, ăn vào là ngộ độc"][state_level()]


func nutrient_factor() -> float:
	return 0.5 if state_level() == 2 else 1.0


## Vi khuẩn sinh dần từ trước khi mắt và mũi nhận ra.
func sample() -> Dictionary:
	return {"microbes": 100.0 - freshness, "chemicals": 0.0}


func microbe_dose() -> float:
	return [0.0, STALE_MICROBES, SPOILED_MICROBES][state_level()]


func value_factor() -> float:
	return [1.0, 0.5, 0.0][state_level()]


func pack_state() -> Dictionary:
	return {"fresh": freshness}


func unpack_state(state: Dictionary) -> void:
	freshness = state.get("fresh", 100.0)
