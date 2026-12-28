class_name BodyReport
extends RefCounted
## Dịch các chỉ số cơ thể thành lời: đang bị gì, vì sao, nên làm gì. HUD, thông báo và bảng Cơ thể (J) đều đọc ở đây.

## [tên ngắn, vì sao và nên làm gì]
const TEXTS: Dictionary[StringName, Array] = {
	&"heatstroke": ["Sốc nhiệt", "Sốc nhiệt! Vào bóng râm, uống nước, cởi bớt đồ ấm ngay"],
	&"overheated": ["Kiệt sức vì nóng", "Người nóng quá, đi chậm lại. Vào chỗ mát và uống nước"],
	&"hot": ["Nóng", "Trời nóng, mồ hôi làm mất nước và muối. Cởi bớt đồ ấm hoặc vào bóng râm"],
	&"shivering": ["Đang run", "Bạn run vì lạnh, máu không tự hồi. Tìm lửa, mái che hoặc áo ấm"],
	&"thirsty": ["Khát", "Thiếu nước nên đi chậm dần. Uống nước"],
	&"hungry": ["Đói", "Bụng đói, thể lực hồi chậm. Ăn gì đó"],
	&"cramps": ["Chuột rút", "Chuột rút vì cạn muối. Uống gói bù khoáng hoặc ăn đồ mặn"],
	&"low_salt": ["Thiếu muối", "Mồ hôi và nước lã làm cơ thể thiếu muối, sức hồi chậm. Ăn đồ mặn hoặc uống gói bù khoáng"],
	&"exhausted": ["Kiệt sức vì thiếu ngủ", "Thức quá lâu: tay run, chân nặng. Tìm giường ngủ ngay"],
	&"tired": ["Buồn ngủ", "Bạn buồn ngủ, tay bắt đầu run. Nhìn vào giường và nhấn E để ngủ"],
	&"low_protein": ["Thiếu đạm", "Thiếu đạm nên vết thương lâu lành. Ăn đồ hộp hoặc bò khô"],
	&"low_vitamins": ["Thiếu vitamin", "Thiếu vitamin nên đề kháng tụt. Uống nước cam hoặc viên vitamin"],
	&"weak": ["Đề kháng yếu", "Đề kháng yếu, dễ nhiễm bệnh và lâu khỏi. Ngủ đủ, ăn đủ đạm và vitamin"],
}


## Những tình trạng đang có, nặng trước nhẹ sau.
static func active(stats: SurvivalStats) -> Array[StringName]:
	var result: Array[StringName] = []
	var temperature := stats.temperature
	if temperature.is_hot():
		result.append(&"heatstroke" if temperature.has_heatstroke() else &"overheated" if temperature.is_overheated() else &"hot")
	if stats.is_shivering():
		result.append(&"shivering")
	if stats.thirst < stats.slow_threshold:
		result.append(&"thirsty")
	if stats.hunger < stats.slow_threshold:
		result.append(&"hungry")
	if stats.hydration.is_low_on_salt():
		result.append(&"cramps" if stats.hydration.has_cramps() else &"low_salt")
	if stats.rest.is_tired():
		result.append(&"exhausted" if stats.rest.is_exhausted() else &"tired")
	if stats.nutrition.lacks_protein():
		result.append(&"low_protein")
	if stats.nutrition.lacks_vitamins():
		result.append(&"low_vitamins")
	if stats.immunity.is_weak():
		result.append(&"weak")
	return result


static func title(id: StringName) -> String:
	return TEXTS[id][0]


static func advice(id: StringName) -> String:
	return TEXTS[id][1]
