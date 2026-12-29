class_name ItemData
extends Resource
## Định nghĩa một loại vật phẩm. Mỗi loại là một file .tres trong resources/items/.

enum Kind {
	NORMAL, PRIMARY, SIDEARM, MELEE, HELMET, ARMOR, RIG, BACKPACK,
	MASK, GLOVES, PANTS, BOOTS, BELT, SHIRT, SLING,
}

@export var id: StringName
@export var display_name := ""
@export_multiline var description := ""
@export_range(1, 99) var max_stack := 5
## Hình 3D của vật phẩm khi nằm ngoài thế giới.
@export var mesh: Mesh
## Góc xoay khi nằm trên mặt phẳng, ví dụ súng nằm nghiêng.
@export var rest_rotation_degrees := Vector3.ZERO

## Khác NORMAL thì mặc hoặc cầm được, xem Equipment.
@export var kind := Kind.NORMAL

@export_group("Khi dùng")
@export var hunger_restore := 0.0
@export var health_restore := 0.0
@export var stops_bleeding := false
@export var cures_poison := false
## Chữa vết thương mới viêm, hoặc sát trùng vết đang chảy máu cho khỏi viêm.
@export var is_antiseptic := false
## Diệt vi khuẩn ở vết thương, phổi, ruột trong một thời gian, xem Illness.treat().
@export var is_antibiotic := false
@export var cures_cold := false
## Giảm đau trong chừng này giây: bệnh không làm chậm, không ho, bớt sốt, nhưng không khỏi.
@export var relief_seconds := 0.0
## Có thể âm: đồ khô làm khát thêm.
@export var thirst_restore := 0.0
@export var stamina_restore := 0.0
## Tăng lực trong chừng này giây: chạy đỡ tốn sức, thể lực hồi nhanh hơn.
@export var energy_seconds := 0.0
## Muối khoáng, đạm và vitamin, xem Hydration và Nutrition.
@export var salt_restore := 0.0
@export var protein_restore := 0.0
@export var vitamin_restore := 0.0
## Còn lại sau khi dùng, ví dụ vỏ chai.
@export var leftover: ItemData
## Lau vũ khí bằng kim loại: bớt gỉ chừng này, và chống gỉ trong chừng này giờ.
@export var rust_removal := 0.0
@export var oil_hours := 0.0
## Xem Chemistry.
@export_flags("Dễ cháy", "Oxy hóa", "Axit") var hazards := 0
## Dùng bao nhiêu lần cũng không hết.
@export var is_infinite := false


## Thành phần dinh dưỡng, ví dụ "No +30, Nước -4, Đạm +5"; rỗng nếu không ăn uống được.
func nutrition_text() -> String:
	var parts: PackedStringArray = []
	for entry: Array in [["No", hunger_restore], ["Nước", thirst_restore], ["Muối", salt_restore],
			["Đạm", protein_restore], ["Vitamin", vitamin_restore]]:
		if entry[1] != 0.0:
			parts.append("%s %+d" % entry)
	return ", ".join(parts)


## Trả về bản dùng cho một món cụ thể. Đồ thường dùng chung một định nghĩa;
## đồ có trạng thái riêng (như súng còn bao nhiêu đạn) thì ghi đè để tạo bản sao.
func make_instance() -> ItemData:
	return self


# --- Trạng thái riêng của từng món (độ tươi, nước bẩn, gỉ). Lớp con ghi đè; đồ thường không có gì ---

func has_state() -> bool:
	return false


## Cùng một loại, không kể trạng thái. Súng và đồ có số riêng thì mỗi khẩu là một món khác nhau.
func is_kind(other: ItemData) -> bool:
	return self == other or (other != null and has_state() and max_stack > 1 and id == other.id)


## Nằm chung một ô được.
func can_stack(other: ItemData) -> bool:
	return self == other


## Bản để đặt vào một ô mới; đồ có trạng thái thì mỗi ô giữ một bản sao.
func split() -> ItemData:
	return self


## Trộn thêm `other_count` món vào chồng này: trạng thái thành trung bình của cả hai.
func blend(_other: ItemData, _own_count: int, _other_count: int) -> void:
	pass


## Để đó `hours` giờ; `heat`, `damp` xem ItemAging.climate(). Trả về true nếu có gì đổi.
func age(_hours: float, _heat: float, _damp: float) -> bool:
	return false


## Lục được trong tủ thì đã cũ sẵn.
func wear_as_found(_random: RandomNumberGenerator, _hours_passed: float) -> void:
	pass


## 0 = tốt, 1 = tạm, 2 = xấu.
func state_level() -> int:
	return 0


func state_text() -> String:
	return ""


## Mô tả đầy đủ cho bảng túi đồ: công dụng, tình trạng, thành phần, cảnh báo.
func full_text() -> String:
	var parts: PackedStringArray = ["%s: %s" % [display_name, description]]
	if state_text():
		parts.append("Tình trạng: %s" % state_text())
	if nutrition_text():
		parts.append("[%s]" % nutrition_text())
	var warning := Chemistry.label_of(self)
	if warning:
		parts.append("⚠ %s" % warning)
	return "   ".join(parts)


## Đồ hỏng thì còn bấy nhiêu chất.
func nutrient_factor() -> float:
	return 1.0


## Lượng vi khuẩn và hóa chất nuốt vào, 0 tới 1.
func microbe_dose() -> float:
	return 0.0


func chemical_dose() -> float:
	return 0.0


## Tính chất đo được ở bàn thí nghiệm, xem LabTools; rỗng nếu không phải thứ để làm mẫu.
func sample() -> Dictionary:
	if hunger_restore <= 0.0 and thirst_restore <= 0.0:
		return {}
	return {"microbes": microbe_dose() * 100.0, "chemicals": chemical_dose() * 100.0}


## Nhân vào giá bán.
func value_factor() -> float:
	return 1.0


func pack_state() -> Dictionary:
	return {}


func unpack_state(_state: Dictionary) -> void:
	pass
