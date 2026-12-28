class_name Recipes
extends RefCounted
## Công thức của bàn chế tạo, xếp trên lưới 3 x 3 như Minecraft. Hình có thể đặt lệch hoặc lật ngang.
## Thêm công thức: một dòng trong LIST, mỗi chữ cái tra ở KEYS, dấu cách là ô trống.

const SIZE := 3
const ITEM_PATH := "res://resources/items/%s.tres"
const KEYS: Dictionary[String, StringName] = {
	"W": &"wood", "S": &"scrap", "B": &"bandage", "G": &"gas_can", "D": &"ammo_12g", "K": &"bandana",
}
## [món làm ra, số lượng, các hàng].
const LIST: Array[Array] = [
	[&"mask", 1, ["SBS", " S "]],
	[&"bandage", 2, ["K"]],
	[&"water_filter", 2, ["B", "W", "B"]],
	[&"medkit", 1, [" B ", "BSB", " B "]],
	[&"knife", 1, ["S", "W"]],
	[&"machete", 1, ["S", "S", "W"]],
	[&"baseball_bat", 1, ["W", "W", "W"]],
	[&"crowbar", 1, ["SS", "S ", "S "]],
	[&"axe", 1, ["SS", "SW", " W"]],
	[&"sledgehammer", 1, ["SSS", "SWS", " W "]],
	[&"hard_hat", 1, ["SSS", "S S"]],
	[&"stab_vest", 1, ["S S", "SSS", "SSS"]],
	[&"work_boots", 1, ["S S", "S S"]],
	[&"ammo_9mm", 10, ["SS"]],
	[&"molotov", 2, ["B", "G"]],
	[&"grenade_frag", 1, [" S ", "SDS", " S "]],
]


static func item_of(id: StringName) -> ItemData:
	return load(ITEM_PATH % id)


static func result_of(index: int) -> ItemData:
	return item_of(LIST[index][0])


static func count_of(index: int) -> int:
	return LIST[index][1]


## Món cần cho từng ô của lưới, &"" = ô trống. Hình nằm ở góc trên bên trái.
static func pattern_of(index: int) -> Array[StringName]:
	var cells: Array[StringName] = []
	cells.resize(SIZE * SIZE)
	var rows: Array = LIST[index][2]
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			cells[y * SIZE + x] = KEYS.get(row[x], &"")
	return cells


## Nguyên liệu và số lượng cần cho một lần làm.
static func cost_of(index: int) -> Dictionary[StringName, int]:
	var cost: Dictionary[StringName, int] = {}
	for id in pattern_of(index):
		if id:
			cost[id] = cost.get(id, 0) + 1
	return cost


## Công thức khớp với lưới (9 id, &"" = ô trống); -1 nếu không có.
static func find(cells: Array[StringName]) -> int:
	var shape := _trim(cells)
	if shape.is_empty():
		return -1
	for i in LIST.size():
		var wanted := _trim(pattern_of(i))
		if shape == wanted or shape == _mirror(wanted):
			return i
	return -1


# Bỏ các hàng, cột trống bao quanh: hai hình giống nhau thì ra cùng một mảng dù đặt ở đâu.
static func _trim(cells: Array[StringName]) -> Array[Array]:
	var low := Vector2i(SIZE, SIZE)
	var high := Vector2i(-1, -1)
	for i in cells.size():
		if cells[i]:
			var at := Vector2i(i % SIZE, i / SIZE)
			low = low.min(at)
			high = high.max(at)
	var rows: Array[Array] = []
	for y in range(low.y, high.y + 1):
		var row := []
		for x in range(low.x, high.x + 1):
			row.append(cells[y * SIZE + x])
		rows.append(row)
	return rows


static func _mirror(rows: Array[Array]) -> Array[Array]:
	var result: Array[Array] = []
	for row in rows:
		var flipped := row.duplicate()
		flipped.reverse()
		result.append(flipped)
	return result
