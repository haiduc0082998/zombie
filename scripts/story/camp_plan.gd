class_name CampPlan
extends RefCounted
## Trại Maya dựng trong hai đêm đầu, ở khoảng sân bên hông chung cư của người chơi. Mỗi giờ một món nên ngủ qua đêm hay
## tải lại game vẫn ra đúng như vậy.

## Ô gốc có chung cư, xem WorldLayout.
const CELL := Vector2i(-1, 0)
const CENTER := Vector3(-9.8, 0.05, 0.0)
## [ngày, giờ, công trình, vị trí (x, z) trong ô, xoay (độ), đồ bỏ vào rương]
const LIST: Array[Array] = [
	[1, 18, &"campfire", Vector2(-10.3, 2.2), 0.0, {}],
	[1, 19, &"storage_crate", Vector2(-8.3, -2.2), 90.0, {"wood": 12, "scrap": 6, "canned_food": 3, "water_bottle": 3, "bandage": 2}],
	[1, 20, &"bed", Vector2(-8.3, -4.6), 0.0, {}],
	[1, 21, &"fence", Vector2(-12.3, -5.0), 90.0, {}],
	[1, 21, &"fence", Vector2(-12.3, -3.0), 90.0, {}],
	[1, 22, &"fence", Vector2(-12.3, -1.0), 90.0, {}],
	[1, 22, &"fence", Vector2(-12.3, 1.0), 90.0, {}],
	[1, 23, &"fence", Vector2(-12.3, 3.0), 90.0, {}],
	[2, 0, &"fence", Vector2(-12.3, 5.0), 90.0, {}],
	[2, 1, &"fence", Vector2(-11.35, -6.0), 0.0, {}],
	[2, 2, &"fence", Vector2(-9.4, -6.0), 0.0, {}],
	[2, 2, &"fence", Vector2(-8.45, -6.0), 0.0, {}],
	[2, 18, &"crafting_table", Vector2(-11.5, -4.9), 90.0, {}],
	[2, 19, &"lab_bench", Vector2(-11.5, -2.6), 90.0, {"empty_bottle": 3, "test_strips": 5, "water_filter": 2}],
	[2, 20, &"rain_barrel", Vector2(-11.6, 4.7), 0.0, {}],
	[2, 21, &"fence", Vector2(-11.35, 6.0), 0.0, {}],
	[2, 22, &"fence", Vector2(-9.85, 6.0), 0.0, {}],
	[2, 23, &"gate", Vector2(-8.15, 6.0), 0.0, {}],
	[3, 1, &"bed", Vector2(-8.3, 2.6), 0.0, {"antiseptic": 1, "ammo_9mm": 24}],
]
const THIN: Array[StringName] = [&"fence", &"gate"]


static func is_due(index: int, day: int, hour: float) -> bool:
	return day * 24 + floori(hour) >= LIST[index][0] * 24 + LIST[index][1]


## Tối ngày 1 và 2 tới rạng sáng hôm sau.
static func is_work_time(day: int, hour: float) -> bool:
	var night := BloodMoon.night_of(day, hour)
	return night in [1, 2] and (hour >= 18.0 or hour < 4.0)


static func center(layout: WorldLayout) -> Vector3:
	return layout.transform_of(CELL) * (_origin() + CENTER)


static func place_of(index: int, layout: WorldLayout) -> Transform3D:
	var row := LIST[index]
	var at: Vector2 = row[3]
	return layout.transform_of(CELL) * Transform3D(Basis(Vector3.UP, deg_to_rad(row[4])), _origin() + Vector3(at.x, 0.0, at.y))


static func _origin() -> Vector3:
	return Vector3(CELL.x, 0, CELL.y) * WorldLayout.SIZE
