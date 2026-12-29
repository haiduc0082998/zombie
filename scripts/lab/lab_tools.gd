class_name LabTools
extends RefCounted
## Dụng cụ trên bàn thí nghiệm. Mỗi dụng cụ đo một tính chất của `ItemData.sample()` và làm tròn theo độ chính xác của nó.
## Chỉ trả về con số; số đó tốt hay xấu thì người chơi tự rút ra bằng cách so sánh.

const STRIPS := &"test_strips"
## [tên dụng cụ, tính chất đo, nhãn, đơn vị, nấc chia, cách dùng]
const LIST: Dictionary[StringName, Array] = {
	&"microscope": ["Kính hiển vi", "microbes", "Vi khuẩn", "con trong một ô nhìn", 1.0, "nhỏ một giọt lên kính rồi đếm thứ đang bơi"],
	&"tube": ["Ống so độ đục", "turbidity", "Độ đục", "vạch", 5.0, "nhìn qua cột nước, càng mờ số càng cao"],
	&"strip": ["Giấy thử", "chemicals", "Hóa chất", "/10 bậc màu", 1.0, "nhúng giấy rồi so màu, tốn một tờ"],
	&"scale": ["Cân và lò sấy", "moisture", "Độ ẩm", "%", 5.0, "cân trước và sau khi sấy khô"],
	&"acid": ["Giấy quỳ", "acidity", "Độ chua (pH)", "", 0.5, "dưới 7 là chua, trên 7 là kiềm"],
}
const MICROBES_PER_CELL := 4.0
const CHEMICALS_PER_STEP := 10.0


## Mẫu này đo được bằng dụng cụ này không.
static func fits(tool_id: StringName, item: ItemData) -> bool:
	return item != null and item.sample().has(LIST[tool_id][1])


static func measure(tool_id: StringName, item: ItemData) -> float:
	var value: float = item.sample()[LIST[tool_id][1]]
	if tool_id == &"microscope":
		value /= MICROBES_PER_CELL
	elif tool_id == &"strip":
		value /= CHEMICALS_PER_STEP
	return snappedf(value, LIST[tool_id][4])


static func text(tool_id: StringName, value: float) -> String:
	var number := ("%.1f" % value).replace(".", ",") if tool_id == &"acid" else "%d" % roundi(value)
	var unit: String = LIST[tool_id][3]
	return number + ("" if unit.is_empty() else unit if unit[0] in ["/", "%"] else " " + unit)


## Ví dụ "giảm 12", "tăng 3", "không đổi".
static func change_text(tool_id: StringName, before: float, after: float) -> String:
	if is_equal_approx(before, after):
		return "không đổi"
	var amount := absf(after - before)
	var number := ("%.1f" % amount).replace(".", ",") if tool_id == &"acid" else "%d" % roundi(amount)
	return "%s %s" % ["tăng" if after > before else "giảm", number]
