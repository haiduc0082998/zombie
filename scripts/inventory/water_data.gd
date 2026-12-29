class_name WaterData
extends ItemData
## Nước tự lấy: độ đục, vi khuẩn, hóa chất, mỗi thứ 0 (sạch) tới 100. Mỗi cách xử lý chỉ bớt được một phần:
## để lắng chỉ bớt đục, lọc bớt cả ba nhưng không hết, đun và viên khử trùng chỉ diệt khuẩn.
## Vi khuẩn không nhìn thấy được, nên state_text() chỉ kể thứ mắt, mũi nhận ra và những gì đã làm với chai nước.
## Luật chơi đơn giản hóa, không phải hướng dẫn xử lý nước ngoài đời.

enum Treatment { FILTERED = 1, BOILED = 2, DISINFECTED = 4 }

const NAMES: Dictionary[Treatment, String] = {
	Treatment.FILTERED: "đã lọc", Treatment.BOILED: "đã đun", Treatment.DISINFECTED: "đã khử trùng",
}
const CLEAR := 15.0
const MURKY := 40.0
const ODD_SMELL := 12.0
const CHEMICAL_SMELL := 25.0
const STACK_GAP := 5.0
## Mỗi giờ để yên, cặn lắng bớt chừng này, nhưng không trong hơn SETTLED.
const SETTLING := 6.0
const SETTLED := 25.0
const REGROWTH := 0.4
## Uống dưới mức này thì cơ thể tự lo được.
const SAFE_MICROBES := 15.0

@export_storage var turbidity := 0.0
@export_storage var microbes := 0.0
@export_storage var chemicals := 0.0
@export_storage var treatments := 0


func make_instance() -> ItemData:
	return duplicate()


func split() -> ItemData:
	return duplicate()


func has_state() -> bool:
	return true


## `quality`: độ đục, vi khuẩn, hóa chất.
func with_quality(quality: Vector3) -> WaterData:
	var copy: WaterData = duplicate()
	copy.turbidity = quality.x
	copy.microbes = quality.y
	copy.chemicals = quality.z
	return copy


func can_stack(other: ItemData) -> bool:
	var water := other as WaterData
	return (water != null and water.id == id and water.treatments == treatments and absf(water.turbidity - turbidity) <= STACK_GAP
			and absf(water.microbes - microbes) <= STACK_GAP and absf(water.chemicals - chemicals) <= STACK_GAP)


func blend(other: ItemData, own_count: int, other_count: int) -> void:
	var water := other as WaterData
	var share := float(other_count) / (own_count + other_count)
	turbidity = lerpf(turbidity, water.turbidity, share)
	microbes = lerpf(microbes, water.microbes, share)
	chemicals = lerpf(chemicals, water.chemicals, share)


func age(hours: float, heat: float, _damp: float) -> bool:
	turbidity = maxf(turbidity - SETTLING * hours, minf(turbidity, SETTLED))
	# Còn sót vi khuẩn thì chúng sinh sôi lại; đã đun sạch thì không.
	if microbes > 0.0:
		microbes = minf(microbes + REGROWTH * heat * hours, 100.0)
	return true


# --- Xử lý ---

func filter() -> void:
	turbidity *= 0.15
	microbes *= 0.4
	chemicals *= 0.35
	treatments |= Treatment.FILTERED


## Diệt hết vi khuẩn; nước bay hơi bớt nên hóa chất còn lại đặc hơn.
func boil() -> void:
	microbes = 0.0
	chemicals = minf(chemicals * 1.15, 100.0)
	treatments |= Treatment.BOILED


## Nước đục thì cặn che cho vi khuẩn, viên thuốc kém tác dụng.
func disinfect() -> void:
	microbes *= 0.05 if turbidity < MURKY else 0.5
	chemicals = minf(chemicals + 6.0, 100.0)
	treatments |= Treatment.DISINFECTED


# --- Mô tả ---

func look_text() -> String:
	return "nước trong" if turbidity < CLEAR else "hơi đục" if turbidity < MURKY else "đục ngầu"


func smell_text() -> String:
	return "không mùi" if chemicals < ODD_SMELL else "có mùi lạ" if chemicals < CHEMICAL_SMELL else "nồng mùi hóa chất"


func treatment_text() -> String:
	var done: PackedStringArray = []
	for treatment in NAMES:
		if treatments & treatment:
			done.append(NAMES[treatment])
	return ", ".join(done) if done else "chưa xử lý"


func state_text() -> String:
	var text := "%s, %s, %s" % [look_text(), smell_text(), treatment_text()]
	return text[0].to_upper() + text.substr(1)


func is_disinfected() -> bool:
	return treatments & (Treatment.BOILED | Treatment.DISINFECTED) != 0


func state_level() -> int:
	return 2 if turbidity >= MURKY or chemicals >= CHEMICAL_SMELL else 0 if is_disinfected() else 1


func sample() -> Dictionary:
	return {"microbes": microbes, "turbidity": turbidity, "chemicals": chemicals}


func microbe_dose() -> float:
	return microbes / 100.0 if microbes > SAFE_MICROBES else 0.0


func chemical_dose() -> float:
	return maxf(chemicals - CHEMICAL_SMELL, 0.0) / (100.0 - CHEMICAL_SMELL)


func pack_state() -> Dictionary:
	return {"turbidity": turbidity, "microbes": microbes, "chemicals": chemicals, "treatments": treatments}


func unpack_state(state: Dictionary) -> void:
	turbidity = state.get("turbidity", 0.0)
	microbes = state.get("microbes", 0.0)
	chemicals = state.get("chemicals", 0.0)
	treatments = state.get("treatments", 0)
