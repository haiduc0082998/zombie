class_name Illness
extends RefCounted
## Bệnh của người chơi, hai thang riêng từ 0 (khỏe) đến 100 (nặng nhất):
## `infection`: vết thương bẩn, viêm -> nhiễm trùng -> nhiễm trùng máu. Không tự khỏi.
## `cold`: để lạnh run lâu, cảm lạnh -> viêm phổi. Cảm thì ấm lại sẽ tự khỏi dần, viêm phổi thì không.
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

var infection := 0.0
var cold := 0.0
## Thuốc giảm đau còn tác dụng: hết chậm, hết ho, nhưng bệnh vẫn nặng lên.
var relief_left := 0.0
## Vết thương đang chảy máu đã được sát trùng.
var is_wound_clean := false
## Test tắt xác suất nhiễm bẩn khi bị cào.
var is_scratch_safe := false
## Để lưu và tải.
var state: Array:
	get:
		return [infection, cold, relief_left, is_wound_clean]
	set(value):
		infection = value[0]
		cold = value[1]
		relief_left = value[2]
		is_wound_clean = value[3]

var _cough_left := COUGH_SECONDS.x
var _risk := 1.0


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
	if is_sick() and relief_left <= 0.0:
		_cough_left -= delta
		if _cough_left <= 0.0:
			_cough_left = randf_range(COUGH_SECONDS.x, COUGH_SECONDS.y)
			coughed.emit()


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
	return is_inflamed() or has_pneumonia()


func damage_per_second() -> float:
	return (SEPTIC_DAMAGE if is_septic() else 0.0) + (PNEUMONIA_DAMAGE if has_pneumonia() else 0.0)


func speed_multiplier() -> float:
	if relief_left > 0.0:
		return 1.0
	return (0.8 if is_septic() else 0.9 if is_infected() else 1.0) * (0.85 if has_pneumonia() else 1.0)


func stamina_multiplier() -> float:
	if relief_left > 0.0:
		return 1.0
	return (0.6 if is_infected() else 1.0) * (0.5 if has_pneumonia() else 0.7 if is_sick() else 1.0)


## Tên các bệnh đang mắc, để hiện trên HUD.
func names() -> PackedStringArray:
	var result: PackedStringArray = []
	if is_inflamed():
		result.append("Nhiễm trùng máu" if is_septic() else "Nhiễm trùng" if is_infected() else "Viêm vết thương")
	if is_sick():
		result.append("Viêm phổi" if has_pneumonia() else "Cảm lạnh")
	return result


func can_treat(item: ItemData, is_bleeding: bool) -> bool:
	return (item.is_antiseptic and ((is_inflamed() and not is_infected()) or (is_bleeding and not is_wound_clean))
			or item.is_antibiotic and (is_inflamed() or has_pneumonia())
			or item.cures_cold and is_sick() and not has_pneumonia()
			or item.relief_seconds > 0.0 and not names().is_empty() and relief_left < item.relief_seconds * 0.5)


func treat(item: ItemData, is_bleeding: bool) -> void:
	if item.is_antiseptic:
		if not is_infected():
			infection = 0.0
		is_wound_clean = is_bleeding
	if item.is_antibiotic:
		infection = 0.0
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
