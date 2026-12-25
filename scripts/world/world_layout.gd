class_name WorldLayout
extends RefCounted
## Bố cục của một lần chơi: ô dựng sẵn nào nằm ở đâu, xoay hướng nào.
## Các khu phố đổi chỗ cho nhau trong thành phố; tám vùng ngoài đổi chỗ quanh thành phố và xoay từng góc 90 độ,
## bốn vùng khô luôn liền nhau ở một nửa bản đồ, bốn vùng xanh ở nửa kia.
## "Ô gốc" là ô theo tọa độ lúc dựng, "chỗ" là ô trong thế giới đang chơi. Số 0 giữ nguyên như lúc dựng.

const SIZE := 34.0
## Mỗi vùng 5 x 5 ô.
const AREA := 5
const CITY := Vector2i.ZERO
## Tám vùng quanh thành phố, theo vòng.
const RING: Array[Vector2i] = [
	Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0),
	Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0)]
## Khu công nghiệp, khu quân sự, sân bay, mỏ đá.
const DESERT: Array[Vector2i] = [Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1)]
## Rừng, đầm lầy, nông trại, ngoại ô.
const PLAINS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1)]

var number := 0
## Hướng (x, z) từ tâm về phía nửa sa mạc.
var desert_direction := Vector2.ZERO

var _slots: Dictionary[Vector2i, Vector2i] = {}
var _sources: Dictionary[Vector2i, Vector2i] = {}
## Vùng gốc -> [vùng đang đứng, số lần xoay 90 độ].
var _areas: Dictionary[Vector2i, Array] = {}


func _init(new_number := 0) -> void:
	number = new_number
	var random := RandomNumberGenerator.new()
	random.seed = number
	_place_areas(random)
	var blocks: Array[Vector2i] = []
	for x in AREA:
		for y in AREA:
			blocks.append(Vector2i(x, y) - Vector2i.ONE * 2)
	var places := blocks.duplicate()
	if number != 0:
		_shuffle(places, random)
	for i in blocks.size():
		_set_slot(blocks[i], places[i])
	for area in RING:
		for block in blocks:
			var offset := block
			for turn: int in _areas[area][1]:
				offset = Vector2i(offset.y, -offset.x)
			_set_slot(area * AREA + block, _areas[area][0] * AREA + offset)


## Chỗ của một ô gốc.
func slot_of(source: Vector2i) -> Vector2i:
	return _slots.get(source, source)


## Ô gốc đang nằm ở một chỗ.
func source_of(slot: Vector2i) -> Vector2i:
	return _sources.get(slot, slot)


## Đưa tọa độ lúc dựng của một ô gốc về đúng chỗ của nó.
func transform_of(source: Vector2i) -> Transform3D:
	return _move(source, slot_of(source), turns_of(source))


func turns_of(source: Vector2i) -> int:
	return _areas[area_of(source)][1]


## Như transform_of() nhưng cho cả một vùng, ví dụ mặt đất của nó.
func area_transform(area: Vector2i) -> Transform3D:
	return _move(area * AREA, _areas[area][0] * AREA, _areas[area][1])


## Vùng gốc đang nằm ở đâu quanh thành phố.
func area_slot(area: Vector2i) -> Vector2i:
	return _areas[area][0]


func map_point(point: Vector3) -> Vector3:
	return transform_of(cell_of(point)) * point


func map_rect(rect: Rect2) -> Rect2:
	var center := Vector3(rect.get_center().x, 0.0, rect.get_center().y)
	var size := rect.size if turns_of(cell_of(center)) % 2 == 0 else Vector2(rect.size.y, rect.size.x)
	center = map_point(center)
	return Rect2(Vector2(center.x, center.z) - size / 2.0, size)


static func cell_of(point: Vector3) -> Vector2i:
	return Vector2i(roundi(point.x / SIZE), roundi(point.z / SIZE))


static func area_of(cell: Vector2i) -> Vector2i:
	return Vector2i(roundi(cell.x / float(AREA)), roundi(cell.y / float(AREA)))


func _place_areas(random: RandomNumberGenerator) -> void:
	_areas[CITY] = [CITY, 0]
	var first := 5
	var kinds: Array[Vector2i] = DESERT + PLAINS
	if number != 0:
		first = random.randi_range(0, RING.size() - 1)
		var dry := DESERT.duplicate()
		var green := PLAINS.duplicate()
		_shuffle(dry, random)
		_shuffle(green, random)
		kinds = dry + green
	for i in kinds.size():
		var place := RING[(first + i) % RING.size()]
		_areas[kinds[i]] = [place, random.randi_range(0, 3) if number != 0 else 0]
		if i < DESERT.size():
			desert_direction += Vector2(place).normalized()
	desert_direction = desert_direction.normalized()


func _set_slot(source: Vector2i, slot: Vector2i) -> void:
	_slots[source] = slot
	_sources[slot] = source


# Array.shuffle() không theo bộ ngẫu nhiên riêng nên không lặp lại được.
func _shuffle(list: Array[Vector2i], random: RandomNumberGenerator) -> void:
	for i in range(list.size() - 1, 0, -1):
		var other := random.randi_range(0, i)
		var kept := list[i]
		list[i] = list[other]
		list[other] = kept


# Ghép ma trận bằng số nguyên để ô xoay vẫn khớp mép tuyệt đối.
func _move(from: Vector2i, to: Vector2i, turns: int) -> Transform3D:
	var x := Vector2i(1, 0)
	for turn in turns:
		x = Vector2i(x.y, -x.x)
	var basis := Basis(Vector3(x.x, 0, x.y), Vector3.UP, Vector3(-x.y, 0, x.x))
	return Transform3D(basis, Vector3(to.x, 0, to.y) * SIZE - basis * (Vector3(from.x, 0, from.y) * SIZE))
