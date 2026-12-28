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
## Chữa nhiễm trùng ở mọi mức và viêm phổi.
@export var is_antibiotic := false
@export var cures_cold := false
## Giảm đau trong chừng này giây: bệnh không làm chậm, không ho, nhưng không khỏi.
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
