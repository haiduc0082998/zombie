class_name Examination
extends RefCounted
## Khám một người: chỉ kể thứ đo, nhìn, nghe, hỏi được, không nói tên bệnh. Có nhiệt kế thì ra số độ, không thì sờ trán.

const NORMAL_TEMPERATURE := 36.7
## Nóng vì trời hoặc lạnh run cũng làm lệch nhiệt kế.
const HEAT_DEGREES := 3.5
const CHILL_DEGREES := 1.8


static func temperature(illness: Illness, heat: BodyHeat, shiver_threshold: float) -> float:
	var degrees := illness.fever()
	if heat.is_hot():
		degrees = maxf(degrees, heat.heat / BodyHeat.MAX_VALUE * HEAT_DEGREES)
	if heat.warmth < shiver_threshold:
		degrees -= (1.0 - heat.warmth / shiver_threshold) * CHILL_DEGREES
	return NORMAL_TEMPERATURE + degrees


## Mỗi mục là [khám gì, thấy gì].
static func findings(illness: Illness, heat: BodyHeat, shiver_threshold: float, is_bleeding: bool, has_thermometer: bool) -> Array[Array]:
	var degrees := temperature(illness, heat, shiver_threshold)
	var result: Array[Array] = [
		["Nhiệt độ", temperature_text(degrees, has_thermometer) + (" (người đang nóng vì trời)" if heat.is_hot() else "")],
		["Vết thương", _wound_text(illness, is_bleeding)],
		["Hơi thở", _breath_text(illness)],
		["Bụng", _belly_text(illness)],
	]
	if illness.relief_left > 0.0:
		result.append(["Lưu ý", "thuốc giảm đau đang che bớt sốt và cơn đau"])
	if illness.antibiotic_left > 0.0:
		result.append(["Kháng sinh", "còn tác dụng %d giây" % ceili(illness.antibiotic_left)])
	if illness.cold_medicine_left > 0.0:
		result.append(["Thuốc cảm", "còn tác dụng %d giây" % ceili(illness.cold_medicine_left)])
	return result


static func temperature_text(degrees: float, has_thermometer: bool) -> String:
	if has_thermometer:
		return ("%.1f°C" % degrees).replace(".", ",")
	if degrees < 36.0:
		return "sờ trán thấy lạnh"
	return "sờ trán thấy bình thường" if degrees < 37.2 else "sờ trán thấy hơi ấm" if degrees < 37.8 else "sờ trán thấy nóng"


static func _wound_text(illness: Illness, is_bleeding: bool) -> String:
	if is_bleeding:
		return "đang chảy máu, %s" % ("đã sát trùng" if illness.is_wound_clean else "chưa sát trùng")
	if illness.is_septic():
		return "sưng mủ, vệt đỏ lan ra xa"
	if illness.is_infected():
		return "sưng to, có mủ, chạm vào rất đau"
	return "đỏ và nóng quanh miệng vết thương" if illness.is_inflamed() else "không có gì lạ"


static func _breath_text(illness: Illness) -> String:
	if illness.has_pneumonia():
		return "thở gấp, có tiếng khò khè, ho tức ngực"
	if illness.is_sick():
		return "ho, sổ mũi, thở vẫn êm" + (", họng rát" if illness.is_smoked() else "")
	return "ho khan, họng rát, mũi khô" if illness.is_smoked() else "êm, đều"


static func _belly_text(illness: Illness) -> String:
	if illness.has_gut_infection():
		return "đau quặn từng cơn, đi ngoài liên tục"
	if illness.has_stomach_ache():
		return "đau âm ỉ, sôi bụng" + (", buồn nôn" if illness.is_upset() else "")
	return "cồn cào, buồn nôn" if illness.is_upset() else "mềm, không đau"
