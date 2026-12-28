class_name Chemistry
extends RefCounted
## Tính chất hóa học ở mức luật chơi: mỗi món mang vài nhãn nguy hiểm (ItemData.hazards), hai nhãn kỵ nhau
## mà để chung trên lưới chế tạo thì phản ứng. Không mô tả chất hay liều lượng ngoài đời.

enum Hazard { FLAMMABLE = 1, OXIDIZER = 2, ACID = 4 }
enum Reaction { NONE, TOXIC_GAS, FIRE }

## Để chung chừng này giây thì phản ứng, đủ để đọc cảnh báo và gỡ ra.
const REACTION_SECONDS := 5.0
const LABELS: Dictionary[Hazard, String] = {
	Hazard.FLAMMABLE: "Dễ cháy: để xa chất oxy hóa",
	Hazard.OXIDIZER: "Chất oxy hóa: đừng để chung với axit hay chất dễ cháy",
	Hazard.ACID: "Axit: đừng để chung với chất oxy hóa",
}
const WARNINGS: Dictionary[Reaction, String] = {
	Reaction.TOXIC_GAS: "NGUY HIỂM! Axit gặp chất oxy hóa sinh khí độc. Gỡ ra ngay",
	Reaction.FIRE: "NGUY HIỂM! Chất dễ cháy gặp chất oxy hóa sẽ bốc lửa. Gỡ ra ngay",
}


static func reaction_of(items: Array[ItemData]) -> Reaction:
	var found := 0
	for item in items:
		found |= item.hazards
	if not found & Hazard.OXIDIZER:
		return Reaction.NONE
	return Reaction.TOXIC_GAS if found & Hazard.ACID else Reaction.FIRE if found & Hazard.FLAMMABLE else Reaction.NONE


## Dòng cảnh báo trên nhãn, rỗng nếu món này vô hại.
static func label_of(item: ItemData) -> String:
	var lines: PackedStringArray = []
	for hazard in LABELS:
		if item.hazards & hazard:
			lines.append(LABELS[hazard])
	return ". ".join(lines)
