class_name SoilData
extends ItemData
## Một lọ đất: ẩm, độ chua, hóa chất, vi khuẩn. Mỗi vùng một khác; muốn biết thì mang tới bàn thí nghiệm.

## Theo vùng gốc trong WorldLayout: [tên, ẩm, độ chua (pH), hóa chất, vi khuẩn].
const AREAS: Dictionary[Vector2i, Array] = {
	Vector2i(0, 0): ["trong thành phố", 25.0, 6.8, 20.0, 35.0],
	Vector2i(0, 1): ["khu công nghiệp", 10.0, 5.0, 70.0, 10.0],
	Vector2i(-1, 1): ["khu quân sự", 8.0, 7.5, 35.0, 8.0],
	Vector2i(-1, 0): ["sân bay", 8.0, 7.8, 42.0, 8.0],
	Vector2i(-1, -1): ["mỏ đá", 5.0, 8.2, 25.0, 5.0],
	Vector2i(0, -1): ["rừng thông", 55.0, 5.2, 3.0, 70.0],
	Vector2i(1, -1): ["đầm lầy", 90.0, 4.8, 15.0, 90.0],
	Vector2i(1, 0): ["nông trại", 50.0, 6.6, 10.0, 80.0],
	Vector2i(1, 1): ["ngoại ô", 40.0, 6.7, 8.0, 60.0],
}
const RAIN_MOISTURE := 30.0

@export_storage var place := ""
@export_storage var moisture := 0.0
@export_storage var acidity := 7.0
@export_storage var chemicals := 0.0
@export_storage var microbes := 0.0


## `area`: vùng gốc, xem WorldLayout.area_of().
func from_area(area: Vector2i, is_raining: bool) -> SoilData:
	var copy: SoilData = duplicate()
	var row: Array = AREAS.get(area, AREAS[Vector2i.ZERO])
	copy.place = row[0]
	copy.moisture = minf(row[1] + (RAIN_MOISTURE if is_raining else 0.0), 100.0)
	copy.acidity = row[2]
	copy.chemicals = row[3]
	copy.microbes = row[4]
	return copy


func make_instance() -> ItemData:
	return duplicate()


func split() -> ItemData:
	return duplicate()


func has_state() -> bool:
	return true


func state_text() -> String:
	return "Lấy ở %s, %s" % [place, "ướt sũng" if moisture >= 70.0 else "ẩm" if moisture >= 35.0 else "khô"]


func sample() -> Dictionary:
	return {"microbes": microbes, "chemicals": chemicals, "moisture": moisture, "acidity": acidity}


func pack_state() -> Dictionary:
	return {"place": place, "moisture": moisture, "acidity": acidity, "chemicals": chemicals, "microbes": microbes}


func unpack_state(state: Dictionary) -> void:
	place = state.get("place", "")
	moisture = state.get("moisture", 0.0)
	acidity = state.get("acidity", 7.0)
	chemicals = state.get("chemicals", 0.0)
	microbes = state.get("microbes", 0.0)
