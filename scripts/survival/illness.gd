class_name Illness
extends RefCounted
## Bệnh của người chơi, hai thang riêng từ 0 (khỏe) đến 100 (nặng nhất):
## `infection`: vết thương bẩn, viêm -> nhiễm trùng -> nhiễm trùng máu. Không tự khỏi.
## `cold`: để lạnh run lâu, cảm lạnh -> viêm phổi. Cảm thì ấm lại sẽ tự khỏi dần, viêm phổi thì không.
## `gut`: nước bẩn, đồ ăn hỏng, đau bụng -> nhiễm khuẩn ruột. Mất nước và muối; tự khỏi nếu bù đủ và không nuốt thêm.
## Chỉ là luật chơi đơn giản hóa, không phải hướng dẫn y tế.

## Vừa mắc hoặc vừa chuyển nặng; kèm câu báo cho người chơi.
signal worsened(message: String)
signal coughed

const MAX_VALUE := 100.0
## Vết thương vừa bẩn thì bắt đầu từ đây.
const INFECTION_START := 5.0
const INFECTED := 40.0
const SEPTIC := 80.0
const SICK := 30.0
## Phát bệnh thì nhảy lên mức này, để không khỏi rồi mắc lại liên tục quanh ngưỡng.
const COLD_ONSET := 45.0
const PNEUMONIA := 70.0
## Mỗi giây. Từ lúc viêm tới nhiễm trùng chừng 3 phút, tới nhiễm trùng máu thêm chừng 3 phút rưỡi.
const INFECTION_GROWTH := 0.19
const COLD_GROWTH := 0.55
const COLD_RECOVERY := 0.2
const PNEUMONIA_GROWTH := 0.05
const SEPTIC_DAMAGE := 0.6
const PNEUMONIA_DAMAGE := 0.3
const COUGH_SECONDS := Vector2(14.0, 26.0)
## Xác suất nhiễm bẩn mỗi lần bị zombie đánh trúng.
const SCRATCH_RISK := 0.05
const STOMACH_ACHE := 20.0
const GUT_INFECTION := 55.0
## Nuốt liều vi khuẩn 1 thì cuối cùng lên tới chừng này.
const DOSE_TO_GUT := 75.0
## Ủ bệnh một lúc mới đau, nên phải tự nhớ lại vừa ăn uống gì.
const INCUBATION_SECONDS := 20.0
const GUT_GROWTH := 1.5
const GUT_RECOVERY := 0.2
const ADVICE: Dictionary[String, String] = {
	"Viêm vết thương": "bôi cồn sát trùng, dùng hộp cứu thương hoặc kháng sinh",
	"Nhiễm trùng": "phải uống kháng sinh", "Nhiễm trùng máu": "uống kháng sinh ngay",
	"Cảm lạnh": "giữ ấm hoặc uống thuốc cảm", "Viêm phổi": "phải uống kháng sinh",
	"Đau bụng": "do nước hoặc đồ ăn bẩn. Uống nước sạch, gói bù khoáng, chờ tự khỏi",
	"Nhiễm khuẩn ruột": "do nước hoặc đồ ăn bẩn. Bù nước và khoáng liên tục, kháng sinh thì mau khỏi",
}

var infection := 0.0
var cold := 0.0
var gut := 0.0
## Thuốc giảm đau còn tác dụng: hết chậm, hết ho, nhưng bệnh vẫn nặng lên.
var relief_left := 0.0
## Vết thương đang chảy máu đã được sát trùng.
var is_wound_clean := false
## Test tắt xác suất nhiễm bẩn khi bị cào.
var is_scratch_safe := false
## Để lưu và tải.
var state: Array:
	get:
		return [infection, cold, relief_left, is_wound_clean, gut, _swallowed, _incubation_left]
	set(value):
		# Bản lưu cũ chưa có bệnh đường ruột.
		value = value + [0.0, 0.0, 0.0].slice(maxi(value.size() - 4, 0))
		infection = value[0]
		cold = value[1]
		relief_left = value[2]
		is_wound_clean = value[3]
		gut = value[4]
		_swallowed = value[5]
		_incubation_left = value[6]

var _cough_left := COUGH_SECONDS.x
var _risk := 1.0
var _swallowed := 0.0
var _incubation_left := 0.0


## `risk`: đề kháng yếu thì trên 1, bệnh nặng nhanh và lâu khỏi; xem Immunity.risk().
func advance(delta: float, is_shivering: bool, risk := 1.0) -> void:
	_risk = risk
	relief_left = maxf(relief_left - delta, 0.0)
	if infection > 0.0:
		_set_infection(infection + INFECTION_GROWTH * risk * delta)
	if cold >= PNEUMONIA:
		_set_cold(cold + PNEUMONIA_GROWTH * risk * delta)
	elif is_shivering:
		_set_cold(cold + COLD_GROWTH * risk * delta)
	else:
		cold = maxf(cold - COLD_RECOVERY / risk * delta, 0.0)
	_advance_gut(delta, risk)
	if is_sick() and relief_left <= 0.0:
		_cough_left -= delta
		if _cough_left <= 0.0:
			_cough_left = randf_range(COUGH_SECONDS.x, COUGH_SECONDS.y)
			coughed.emit()


func _advance_gut(delta: float, risk: float) -> void:
	_incubation_left = maxf(_incubation_left - delta, 0.0)
	if _swallowed > 0.0 and _incubation_left <= 0.0:
		var moved := minf(_swallowed, GUT_GROWTH * delta)
		_swallowed -= moved
		_set_gut(gut + moved)
	else:
		gut = maxf(gut - GUT_RECOVERY / risk * delta, 0.0)


## Nuốt phải vi khuẩn, `dose` từ 0 tới 1.
func swallow(dose: float) -> void:
	if dose <= 0.0:
		return
	if _swallowed <= 0.0:
		_incubation_left = INCUBATION_SECONDS
	_swallowed = minf(_swallowed + dose * DOSE_TO_GUT * _risk, MAX_VALUE)


func has_stomach_ache() -> bool:
	return gut >= STOMACH_ACHE


func has_gut_infection() -> bool:
	return gut >= GUT_INFECTION


## Mất nước vì bệnh, cộng vào lượng mồ hôi, xem Hydration.
func fluid_loss() -> float:
	return 1.5 if has_gut_infection() else 0.6 if has_stomach_ache() else 0.0


## Máu tự khô mà chưa băng: vết thương bẩn, trừ khi đã sát trùng.
func on_wound_dried() -> void:
	if not is_wound_clean:
		infect()
	is_wound_clean = false


func on_scratched(risk := SCRATCH_RISK) -> void:
	# Chắc chắn thì vẫn chắc chắn, còn lại thì đề kháng làm tăng hoặc giảm.
	if not is_scratch_safe and randf() < 1.0 - pow(1.0 - risk, _risk):
		infect()


func infect() -> void:
	if infection <= 0.0:
		_set_infection(INFECTION_START)


func is_inflamed() -> bool:
	return infection > 0.0


func is_infected() -> bool:
	return infection >= INFECTED


func is_septic() -> bool:
	return infection >= SEPTIC


func is_sick() -> bool:
	return cold >= SICK


func has_pneumonia() -> bool:
	return cold >= PNEUMONIA


## Đang viêm hoặc viêm phổi thì máu không tự hồi.
func blocks_healing() -> bool:
	return is_inflamed() or has_pneumonia() or has_gut_infection()


func damage_per_second() -> float:
	return (SEPTIC_DAMAGE if is_septic() else 0.0) + (PNEUMONIA_DAMAGE if has_pneumonia() else 0.0)


func speed_multiplier() -> float:
	if relief_left > 0.0:
		return 1.0
	return (0.8 if is_septic() else 0.9 if is_infected() else 1.0) * (0.85 if has_pneumonia() else 1.0)


func stamina_multiplier() -> float:
	if relief_left > 0.0:
		return 1.0
	return (0.6 if is_infected() else 1.0) * (0.5 if has_pneumonia() else 0.7 if is_sick() else 1.0) \
			* (0.6 if has_gut_infection() else 0.8 if has_stomach_ache() else 1.0)


## Tên các bệnh đang mắc, để hiện trên HUD.
func names() -> PackedStringArray:
	var result: PackedStringArray = []
	if is_inflamed():
		result.append("Nhiễm trùng máu" if is_septic() else "Nhiễm trùng" if is_infected() else "Viêm vết thương")
	if is_sick():
		result.append("Viêm phổi" if has_pneumonia() else "Cảm lạnh")
	if has_stomach_ache():
		result.append("Nhiễm khuẩn ruột" if has_gut_infection() else "Đau bụng")
	return result


func can_treat(item: ItemData, is_bleeding: bool) -> bool:
	return (item.is_antiseptic and ((is_inflamed() and not is_infected()) or (is_bleeding and not is_wound_clean))
			or item.is_antibiotic and (is_inflamed() or has_pneumonia() or has_stomach_ache())
			or item.cures_cold and is_sick() and not has_pneumonia()
			or item.relief_seconds > 0.0 and not names().is_empty() and relief_left < item.relief_seconds * 0.5)


func treat(item: ItemData, is_bleeding: bool) -> void:
	if item.is_antiseptic:
		if not is_infected():
			infection = 0.0
		is_wound_clean = is_bleeding
	if item.is_antibiotic:
		infection = 0.0
		gut = 0.0
		_swallowed = 0.0
		if has_pneumonia():
			cold = 0.0
	if item.cures_cold and not has_pneumonia():
		cold = 0.0
	relief_left = maxf(relief_left, item.relief_seconds)


func _set_infection(value: float) -> void:
	var before := infection
	infection = minf(value, MAX_VALUE)
	if before < SEPTIC and is_septic():
		worsened.emit("Nhiễm trùng máu! Cần kháng sinh ngay")
	elif before < INFECTED and is_infected():
		worsened.emit("Vết thương đã nhiễm trùng, phải uống kháng sinh")
	elif before <= 0.0 and infection > 0.0:
		worsened.emit("Vết thương bị viêm. Bôi cồn sát trùng trước khi nặng hơn")


func _set_cold(value: float) -> void:
	var before := cold
	cold = minf(value, MAX_VALUE)
	if before < PNEUMONIA and has_pneumonia():
		worsened.emit("Cảm lạnh đã thành viêm phổi, phải uống kháng sinh")
	elif before < SICK and is_sick():
		cold = maxf(cold, COLD_ONSET)
		worsened.emit("Bạn bị cảm lạnh. Giữ ấm hoặc uống thuốc cảm")


func _set_gut(value: float) -> void:
	var before := gut
	gut = minf(value, MAX_VALUE)
	if before < GUT_INFECTION and has_gut_infection():
		worsened.emit("Bụng đau quặn, mất nước rất nhanh. Uống nước sạch với gói bù khoáng, có kháng sinh thì dùng")
	elif before < STOMACH_ACHE and has_stomach_ache():
		worsened.emit("Đau bụng! Nước hoặc đồ ăn vừa rồi không sạch. Uống bù nước và khoáng")
