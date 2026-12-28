class_name Diagnosis
extends RefCounted
## Sổ tay bệnh: triệu chứng có thể do đâu, mỗi bệnh có dấu hiệu gì và xử lý ra sao. Người chơi đối chiếu với kết quả khám
## rồi tự kết luận; game chỉ nói đúng sai khi đã khỏi. Luật chơi đơn giản hóa, không phải hướng dẫn y tế.

## [tên trên HUD, gợi ý trong bảng Cơ thể]
const SYMPTOMS: Dictionary[StringName, Array] = {
	&"fever": ["Sốt", "cơ thể đang chống lại thứ gì đó ở vết thương, phổi hoặc bụng"],
	&"high_fever": ["Sốt cao", "bệnh đã nặng, phải tìm ra nguyên nhân ngay"],
	&"sore": ["Vết thương đau", "xem vết thương, có thể đã bẩn"],
	&"cough": ["Ho", "do lạnh, do phổi hoặc do khói. Zombie gần đó nghe thấy"],
	&"breathless": ["Khó thở", "phổi có vấn đề, máu tụt dần"],
	&"stomach": ["Đau bụng", "nhớ lại vừa ăn, uống hay dùng thuốc gì. Bù nước và khoáng"],
	&"cramps": ["Đau bụng dữ dội", "mất nước rất nhanh, uống nước sạch và gói bù khoáng"],
}
## Theo thứ tự hiện trong bảng khám: [tên, dấu hiệu, xử lý]
const CAUSES: Dictionary[StringName, Array] = {
	&"wound": ["Nhiễm khuẩn vết thương", "Vết thương đỏ, sưng, chảy mủ. Mới bị thì chưa sốt, để lâu sốt càng cao.",
			"Mới đỏ thì bôi cồn sát trùng hoặc dùng hộp cứu thương. Đã sưng mủ thì phải uống kháng sinh."],
	&"cold": ["Cảm lạnh", "Ho, sổ mũi, thở vẫn êm, chỉ hơi ấm người. Trước đó bị lạnh run hoặc ở gần người ho.",
			"Giữ ấm và nghỉ thì tự khỏi; thuốc cảm giúp mau khỏi. Kháng sinh không có tác dụng."],
	&"lung": ["Viêm phổi", "Ho, thở gấp, tức ngực, sốt rõ. Thường sau khi cảm mà vẫn để lạnh.",
			"Uống kháng sinh, giữ ấm, nằm nghỉ. Thuốc cảm không đủ."],
	&"gut": ["Nhiễm khuẩn đường ruột", "Đau bụng một lúc sau khi uống nước bẩn hoặc ăn đồ ôi. Nặng thì đau quặn và sốt.",
			"Uống nước sạch và gói bù khoáng. Nhẹ thì tự khỏi, nặng thì thêm kháng sinh."],
	&"upset": ["Kích ứng dạ dày", "Buồn nôn, cồn cào nhưng không sốt. Sau khi uống nước có mùi hóa chất hoặc dùng thuốc sai, quá liều.",
			"Ngừng thuốc, uống nước sạch, nghỉ cho tự khỏi. Kháng sinh làm nặng thêm."],
	&"smoke": ["Hít phải khói", "Ho, rát họng nhưng không sốt, không sổ mũi. Vừa đứng trong khói.",
			"Ra chỗ thoáng, nghỉ một lúc là hết. Lần sau đeo mặt nạ phòng độc."],
}


static func symptom_name(id: StringName) -> String:
	return SYMPTOMS[id][0]


static func hint(id: StringName) -> String:
	return SYMPTOMS[id][1]


static func cause_name(id: StringName) -> String:
	return CAUSES[id][0]


static func handbook(id: StringName) -> String:
	return "Dấu hiệu: %s\nXử lý: %s" % [CAUSES[id][1], CAUSES[id][2]]


## Câu tổng kết khi đã khỏi. `had`: mọi bệnh đã mắc trong đợt này.
static func verdict(had: Array[StringName], conclusion: StringName) -> String:
	var names := " và ".join(had.map(cause_name)).to_lower()
	if conclusion == &"":
		return "Đã khỏi: %s" % names
	if had.has(conclusion):
		return "Đã khỏi, kết luận đúng: %s" % names
	return "Đã khỏi. Thật ra là %s, không phải %s" % [names, cause_name(conclusion).to_lower()]
