class_name Illness
extends RefCounted
## Bệnh của một người (người chơi hoặc cư dân). Mỗi nguyên nhân một thang riêng từ 0 (khỏe) đến 100 (nặng nhất):
## `infection`: vết thương bẩn, viêm -> nhiễm trùng -> nhiễm trùng máu. Không tự khỏi.
## `cold`: để lạnh run lâu, cảm lạnh -> viêm phổi. Cảm thì ấm lại sẽ tự khỏi dần, viêm phổi thì không.
## `gut`: nước bẩn, đồ ăn hỏng, đau bụng -> nhiễm khuẩn ruột. Mất nước và muối; tự khỏi nếu bù đủ và không nuốt thêm.
## `airway`: hít khói. `upset`: dạ dày bị hóa chất hoặc thuốc sai, thuốc quá liều kích ứng. Cả hai tự khỏi.
## Người chơi chỉ thấy triệu chứng (`symptoms()`); nhiều nguyên nhân cho cùng một triệu chứng, xem Diagnosis và Examination.
## Chỉ là luật chơi đơn giản hóa, không phải hướng dẫn y tế.

## Vừa mắc hoặc vừa chuyển nặng; câu báo chỉ kể triệu chứng.
signal worsened(message: String)
## Hết sạch bệnh; câu báo nói thật ra là bệnh gì và người chơi kết luận có đúng không.
signal recovered(message: String)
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
const SMOKED := 30.0
const AIRWAY_RECOVERY := 0.4
const UPSET_RECOVERY := 0.25

## Một liều kháng sinh hoặc thuốc cảm có tác dụng chừng này giây; bệnh giảm dần chứ không hết ngay.
const ANTIBIOTIC_SECONDS := 180.0
const COLD_MEDICINE_SECONDS := 120.0
const ANTIBIOTIC_POWER := 0.5
const COLD_MEDICINE_POWER := 0.4
## Trong người còn quá một liều mà dùng thêm thì quá liều.
const SAFE_DOSES := 2.0
const OVERDOSE_UPSET := 45.0
const WRONG_DRUG_UPSET := 25.0
const RELIEF_FEVER := 0.35
const FEVER := 1.0
const HIGH_FEVER := 2.2
## Ghi nhớ chuyện đã xảy ra: tối đa mấy mục, trong mấy giây.
const MAX_NOTES := 6
const NOTE_SECONDS := 900.0
const CHECK_INTERVAL := 1.0

var infection := 0.0
var cold := 0.0
var gut := 0.0
var airway := 0.0
var upset := 0.0
## Thuốc giảm đau còn tác dụng: hết chậm, hết ho, hạ sốt, nhưng bệnh vẫn nặng lên.
var relief_left := 0.0
var antibiotic_left := 0.0
var cold_medicine_left := 0.0
## Vết thương đang chảy máu đã được sát trùng.
var is_wound_clean := false
## Test tắt xác suất nhiễm bẩn khi bị cào.
var is_scratch_safe := false
## Người chơi tự kết luận là bệnh gì, xem Diagnosis.CAUSES; rỗng = chưa.
var conclusion := &""
## Để lưu và tải; chỉ thêm ở cuối, bản lưu cũ ngắn hơn thì phần thiếu lấy mức khỏe mạnh.
var state: Array:
	get:
		var notes := _notes.map(func(note: Array) -> Array: return [note[0], _time - note[1]])
		return [infection, cold, relief_left, is_wound_clean, gut, _swallowed, _incubation_left,
				airway, upset, antibiotic_left, cold_medicine_left, conclusion, _had.duplicate(), notes]
	set(value):
		var healthy := [0.0, 0.0, 0.0, false, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, &"", [], []]
		value = value + healthy.slice(value.size())
		infection = value[0]
		cold = value[1]
		relief_left = value[2]
		is_wound_clean = value[3]
		gut = value[4]
		_swallowed = value[5]
		_incubation_left = value[6]
		airway = value[7]
		upset = value[8]
		antibiotic_left = value[9]
		cold_medicine_left = value[10]
		conclusion = value[11]
		_had.assign(value[12])
		_time = 0.0
		_notes.assign(value[13].map(func(note: Array) -> Array: return [note[0], -note[1]]))

var _cough_left := COUGH_SECONDS.x
var _risk := 1.0
var _swallowed := 0.0
var _incubation_left := 0.0
var _time := 0.0
var _check_left := 0.0
## Những bệnh đã mắc từ lần khỏe gần nhất.
var _had: Array[StringName] = []
## [chuyện gì, lúc nào], cũ trước mới sau.
var _notes: Array[Array] = []


## `risk`: đề kháng yếu thì trên 1, bệnh nặng nhanh và lâu khỏi; xem Immunity.risk().
## `care`: nghỉ, ấm, ăn đủ thì cao, bệnh khỏi nhanh và nặng chậm; xem care_level().
func advance(delta: float, is_shivering: bool, risk := 1.0, care := 1.0) -> void:
	_risk = risk
	_time += delta
	var healing := care / risk
	var antibiotic := minf(antibiotic_left, delta)
	var cold_medicine := minf(cold_medicine_left, delta)
	relief_left = maxf(relief_left - delta, 0.0)
	antibiotic_left -= antibiotic
	cold_medicine_left -= cold_medicine
	if infection > 0.0:
		_set_infection(infection + INFECTION_GROWTH / healing * (delta - antibiotic) - ANTIBIOTIC_POWER * healing * antibiotic)
	if cold >= PNEUMONIA:
		_set_cold(cold + PNEUMONIA_GROWTH / healing * (delta - antibiotic) - ANTIBIOTIC_POWER * healing * antibiotic)
	elif is_shivering:
		note("Run vì lạnh")
		_set_cold(cold + COLD_GROWTH * risk * delta)
	else:
		cold = maxf(cold - healing * (COLD_RECOVERY * delta + COLD_MEDICINE_POWER * cold_medicine), 0.0)
	_advance_gut(delta, antibiotic, healing)
	airway = maxf(airway - AIRWAY_RECOVERY * care * delta, 0.0)
	upset = maxf(upset - UPSET_RECOVERY * care * delta, 0.0)
	if has_cough() and relief_left <= 0.0:
		_cough_left -= delta
		if _cough_left <= 0.0:
			_cough_left = randf_range(COUGH_SECONDS.x, COUGH_SECONDS.y)
			coughed.emit()
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_INTERVAL
		_watch()


func _advance_gut(delta: float, antibiotic: float, healing: float) -> void:
	_incubation_left = maxf(_incubation_left - delta, 0.0)
	if antibiotic > 0.0:
		_swallowed = maxf(_swallowed - ANTIBIOTIC_POWER * antibiotic, 0.0)
		gut = maxf(gut - ANTIBIOTIC_POWER * healing * antibiotic, 0.0)
	if _swallowed > 0.0 and _incubation_left <= 0.0:
		var moved := minf(_swallowed, GUT_GROWTH * delta)
		_swallowed -= moved
		_set_gut(gut + moved)
	else:
		gut = maxf(gut - GUT_RECOVERY * healing * delta, 0.0)


# Ghi lại đã mắc gì; khỏi hết thì tổng kết cho người chơi.
func _watch() -> void:
	while not _notes.is_empty() and _time - _notes[0][1] > NOTE_SECONDS:
		_notes.pop_front()
	var now := causes()
	for cause in now:
		if not _had.has(cause):
			_had.append(cause)
	if now.is_empty() and not _had.is_empty():
		var message := Diagnosis.verdict(_had, conclusion)
		_had.clear()
		conclusion = &""
		recovered.emit(message)


## Mức chăm sóc quanh 1. Đang ngủ hoặc nằm nghỉ thì bệnh khỏi nhanh gấp rưỡi.
static func care_level(is_fed: bool, is_warm: bool, is_resting: bool) -> float:
	return (0.7 + (0.15 if is_fed else 0.0) + (0.15 if is_warm else 0.0)) * (1.6 if is_resting else 1.0)


# --- Mắc bệnh ---

## Nuốt phải vi khuẩn, `dose` từ 0 tới 1.
func swallow(dose: float) -> void:
	if dose <= 0.0:
		return
	if _swallowed <= 0.0:
		_incubation_left = INCUBATION_SECONDS
	_swallowed = minf(_swallowed + dose * DOSE_TO_GUT * _risk, MAX_VALUE)


## Dạ dày bị kích ứng vì hóa chất hoặc thuốc.
func irritate(amount: float) -> void:
	if amount <= 0.0:
		return
	var before := upset
	upset = minf(upset + amount, MAX_VALUE)
	if before < STOMACH_ACHE and upset >= STOMACH_ACHE:
		worsened.emit("Bụng cồn cào, buồn nôn")


func inhale(amount: float) -> void:
	note("Hít phải khói")
	var before := airway
	airway = minf(airway + amount, MAX_VALUE)
	if before < SMOKED and airway >= SMOKED:
		worsened.emit("Cổ họng rát, ho liên tục")


## Đứng cạnh người đang ho.
func expose(amount: float, source: String) -> void:
	note("Ở gần %s đang ho" % source)
	if cold < SICK:
		_set_cold(cold + amount * _risk)


## Máu tự khô mà chưa băng: vết thương bẩn, trừ khi đã sát trùng.
func on_wound_dried() -> void:
	note("Để vết thương tự khô, không băng")
	if not is_wound_clean:
		infect()
	is_wound_clean = false


func on_scratched(risk := SCRATCH_RISK) -> void:
	note("Bị zombie đánh trúng")
	# Chắc chắn thì vẫn chắc chắn, còn lại thì đề kháng làm tăng hoặc giảm.
	if not is_scratch_safe and randf() < 1.0 - pow(1.0 - risk, _risk):
		infect()


func infect() -> void:
	if infection <= 0.0:
		_set_infection(INFECTION_START)


# --- Nhớ lại chuyện đã xảy ra ---

func note(text: String) -> void:
	for i in _notes.size():
		if _notes[i][0] == text:
			_notes.remove_at(i)
			break
	_notes.append([text, _time])
	if _notes.size() > MAX_NOTES:
		_notes.pop_front()


## Mới nhất trước.
func notes() -> PackedStringArray:
	var result: PackedStringArray = []
	for i in range(_notes.size() - 1, -1, -1):
		var minutes := floori((_time - _notes[i][1]) / 60.0)
		result.append("%s (%s)" % [_notes[i][0], "vừa xong" if minutes < 1 else "%d phút trước" % minutes])
	return result


# --- Tình trạng thật ---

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


func has_stomach_ache() -> bool:
	return gut >= STOMACH_ACHE


func has_gut_infection() -> bool:
	return gut >= GUT_INFECTION


func is_smoked() -> bool:
	return airway >= SMOKED


func is_upset() -> bool:
	return upset >= STOMACH_ACHE


func has_cough() -> bool:
	return is_sick() or is_smoked()


## Nặng tới mức phải nằm nghỉ.
func is_severe() -> bool:
	return is_septic() or has_pneumonia() or has_gut_infection()


## Những nguyên nhân thật đang có, theo Diagnosis.CAUSES.
func causes() -> Array[StringName]:
	var result: Array[StringName] = []
	if is_inflamed():
		result.append(&"wound")
	if is_sick():
		result.append(&"lung" if has_pneumonia() else &"cold")
	if has_stomach_ache():
		result.append(&"gut")
	if is_upset():
		result.append(&"upset")
	if is_smoked():
		result.append(&"smoke")
	return result


## Sốt thêm bao nhiêu độ. Thuốc giảm đau che bớt.
func fever() -> float:
	var degrees := 0.0
	if is_inflamed():
		degrees = remap(infection, INFECTED, MAX_VALUE, 1.2, 3.2) if is_infected() else 0.3
	if is_sick():
		degrees = maxf(degrees, remap(cold, PNEUMONIA, MAX_VALUE, 1.9, 2.8) if has_pneumonia() else 0.6)
	if has_gut_infection():
		degrees = maxf(degrees, remap(gut, GUT_INFECTION, MAX_VALUE, 1.3, 2.4))
	return degrees * (RELIEF_FEVER if relief_left > 0.0 else 1.0)


## Thứ người bệnh cảm thấy, để hiện trên HUD; xem Diagnosis.SYMPTOMS.
func symptoms() -> Array[StringName]:
	var result: Array[StringName] = []
	var is_eased := relief_left > 0.0
	if fever() >= FEVER:
		result.append(&"high_fever" if fever() >= HIGH_FEVER else &"fever")
	if is_inflamed() and not is_eased:
		result.append(&"sore")
	if has_pneumonia():
		result.append(&"breathless")
	if has_cough() and not is_eased:
		result.append(&"cough")
	if has_gut_infection():
		result.append(&"cramps")
	elif (has_stomach_ache() or is_upset()) and not is_eased:
		result.append(&"stomach")
	return result


# --- Ảnh hưởng ---

## Mất nước vì bệnh, cộng vào lượng mồ hôi, xem Hydration.
func fluid_loss() -> float:
	return 1.5 if has_gut_infection() else 0.6 if has_stomach_ache() else 0.3 if is_upset() else 0.0


## Đang viêm hoặc viêm phổi thì máu không tự hồi.
func blocks_healing() -> bool:
	return is_inflamed() or has_pneumonia() or has_gut_infection()


func damage_per_second() -> float:
	return ((SEPTIC_DAMAGE if is_septic() else 0.0) + (PNEUMONIA_DAMAGE if has_pneumonia() else 0.0)) \
			* (0.5 if antibiotic_left > 0.0 else 1.0)


func speed_multiplier() -> float:
	if relief_left > 0.0:
		return 1.0
	return (0.8 if is_septic() else 0.9 if is_infected() else 1.0) * (0.85 if has_pneumonia() else 1.0)


func stamina_multiplier() -> float:
	if relief_left > 0.0:
		return 1.0
	return (0.6 if is_infected() else 1.0) * (0.5 if has_pneumonia() else 0.7 if is_sick() else 1.0) \
			* (0.6 if has_gut_infection() else 0.8 if has_stomach_ache() or is_upset() else 1.0) * (0.8 if is_smoked() else 1.0)


# --- Thuốc ---

static func is_drug(item: ItemData) -> bool:
	return item.is_antibiotic or item.cures_cold or item.relief_seconds > 0.0


## Thấy khó ở thì uống thuốc gì cũng được, đúng bệnh hay không là chuyện khác. Khỏe hẳn thì không phí thuốc.
func can_treat(item: ItemData, is_bleeding: bool) -> bool:
	return (item.is_antiseptic and ((is_inflamed() and not is_infected()) or (is_bleeding and not is_wound_clean))
			or is_drug(item) and not causes().is_empty())


## Dùng thêm liều này là quá liều.
func is_over_limit(item: ItemData) -> bool:
	return (item.is_antibiotic and antibiotic_left > ANTIBIOTIC_SECONDS * (SAFE_DOSES - 1.0)
			or item.cures_cold and cold_medicine_left > COLD_MEDICINE_SECONDS * (SAFE_DOSES - 1.0)
			or item.relief_seconds > 0.0 and relief_left > item.relief_seconds * (SAFE_DOSES - 1.0))


## Trả về true nếu quá liều.
func treat(item: ItemData, is_bleeding: bool) -> bool:
	var is_overdose := is_over_limit(item)
	if item.is_antiseptic:
		if not is_infected():
			infection = 0.0
		is_wound_clean = is_bleeding
	if item.is_antibiotic:
		var is_right := is_inflamed() or has_pneumonia() or gut > 0.0 or _swallowed > 0.0
		antibiotic_left += ANTIBIOTIC_SECONDS
		if not is_right:
			irritate(WRONG_DRUG_UPSET)
	if item.cures_cold:
		cold_medicine_left += COLD_MEDICINE_SECONDS
	relief_left += item.relief_seconds
	if is_overdose:
		irritate(OVERDOSE_UPSET)
	return is_overdose


func _set_infection(value: float) -> void:
	var before := infection
	infection = clampf(value, 0.0, MAX_VALUE)
	if before < SEPTIC and is_septic():
		worsened.emit("Sốt cao, tim đập dồn, người lả đi! Rất nguy hiểm")
	elif before < INFECTED and is_infected():
		worsened.emit("Người nóng lên, vết thương nhức nhiều hơn")
	elif before <= 0.0 and infection > 0.0:
		worsened.emit("Vết thương đỏ và đau. Xử lý trước khi nặng hơn")


func _set_cold(value: float) -> void:
	var before := cold
	cold = clampf(value, 0.0, MAX_VALUE)
	if before < PNEUMONIA and has_pneumonia():
		worsened.emit("Ho nặng, tức ngực và khó thở")
	elif before < SICK and is_sick():
		cold = maxf(cold, COLD_ONSET)
		worsened.emit("Bắt đầu ho và sổ mũi")


func _set_gut(value: float) -> void:
	var before := gut
	gut = minf(value, MAX_VALUE)
	if before < GUT_INFECTION and has_gut_infection():
		worsened.emit("Bụng đau quặn, người nóng lên, mất nước rất nhanh")
	elif before < STOMACH_ACHE and has_stomach_ache():
		worsened.emit("Đau bụng! Nhớ lại xem vừa ăn uống gì")
