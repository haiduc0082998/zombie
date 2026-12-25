extends BoxMesher
## Gộp nhiều khối thành một mesh (một lần vẽ) kèm khối va chạm, dùng cho các script dựng thế giới.

const SOLID := -1
var shapes: Array[Array] = []
## Các hộp đủ lớn để thấy từ xa.
var far: Array[Array] = []
var wall_data := WallData.new()
## Cánh, nắp, ngăn kéo mở được: [Kit của riêng nó, bản lề, góc xoay (độ), quãng trượt]. Xem OpeningData.
var leaves: Array[Array] = []
## Hình lúc đã mở; null = giữ nguyên hình lúc đóng.
var frame: RefCounted
var _wall_mesher := BoxMesher.new()
## Loại tường mà wall() sẽ dựng: BreakableWalls.Kind, hoặc SOLID = không phá được.
var wall_kind := BreakableWalls.Kind.PARTITION as int
## Độ cao sàn cho wall(), để dựng tường các tầng trên.
var base := 0.0


func box(size: Vector3, at: Vector3, color: Color, solid := true, angles := Vector3.ZERO) -> void:
	var basis := Basis.from_euler(angles * PI / 180.0)
	add_box(size, at, color, basis)
	_add_far(size, at, color, basis)
	if solid:
		shapes.append([size, at, basis])


## Phần mở được. Mỗi khối: [kích thước, vị trí, màu, góc (tùy chọn)], tọa độ của món đồ lúc đóng.
## Khối cũng được vẽ vào hình lúc đóng, trừ khi `is_hidden` (chỉ xuất hiện lúc mở).
func leaf(boxes: Array, pivot: Vector3, turn: Vector3, slide := Vector3.ZERO, is_hidden := false) -> void:
	var part: RefCounted = get_script().new()
	for entry: Array in boxes:
		var angles: Vector3 = entry[3] if entry.size() > 3 else Vector3.ZERO
		part.box(entry[0], entry[1] - pivot, entry[2], false, angles)
		if not is_hidden:
			box(entry[0], entry[1], entry[2], false, angles)
	leaves.append([part, pivot, turn, slide])


## Khoảng tối nằm sát bề mặt, lộ ra khi cánh mở: trông như khoang rỗng mà không phải khoét khối.
func recess(size: Vector3, at: Vector3) -> void:
	leaf([[size, at, Color(0.05, 0.045, 0.045)]], at, Vector3.ZERO, Vector3.ZERO, true)


## Hình lúc mở của tủ hộp: vỏ rỗng hở mặt +Z (hoặc hở nắp), kèm vài tầng kệ.
func hollow(size: Vector3, color: Color, shelves := 0, is_top_open := false) -> void:
	const T := 0.05
	var shell: RefCounted = get_script().new()
	var inside := color.darkened(0.3)
	var middle := size.y / 2.0
	for x: float in [-1.0, 1.0]:
		shell.box(Vector3(T, size.y, size.z), Vector3(x * (size.x - T) / 2.0, middle, 0), color, false)
	shell.box(Vector3(size.x, size.y, T), Vector3(0, middle, (T - size.z) / 2.0), inside, false)
	shell.box(Vector3(size.x, T, size.z), Vector3(0, T / 2.0, 0), inside, false)
	if is_top_open:
		shell.box(Vector3(size.x, size.y, T), Vector3(0, middle, (size.z - T) / 2.0), color, false)
	else:
		shell.box(Vector3(size.x, T, size.z), Vector3(0, size.y - T / 2.0, 0), color, false)
	for i in shelves:
		shell.box(Vector3(size.x - T * 2.0, 0.03, size.z - T), Vector3(0, size.y * (i + 1.0) / (shelves + 1.0), 0), inside.lightened(0.1), false)
	frame = shell


## Khối tròn thuôn, `at` là tâm đáy. Va chạm là hộp nằm gọn bên trong.
func frustum(bottom: float, top: float, height: float, at: Vector3, color: Color, solid := false, sides := 7, angles := Vector3.ZERO) -> void:
	var basis := Basis.from_euler(angles * PI / 180.0)
	add_frustum(bottom, top, height, at, color, sides, basis)
	if bottom >= 0.7 and height >= 1.5:
		add_far_frustum(bottom, top, height, at, color, sides, basis)
	if solid:
		var width := maxf(bottom, top) * 1.6
		shapes.append([Vector3(width, height, width), at + basis * Vector3(0, height / 2.0, 0), basis])


func add_far_frustum(bottom: float, top: float, height: float, at: Vector3, color: Color, sides := 5, basis := Basis.IDENTITY) -> void:
	far.append([Vector3(bottom, height, top), at, color, basis, sides])


func _add_far(size: Vector3, at: Vector3, color: Color, basis: Basis) -> void:
	var sides := [size.x, size.y, size.z]
	sides.sort()
	if sides[1] >= 1.5:
		far.append([size, at, color, basis])


## null nếu bộ này không có tường phá được.
func finish_walls(material: Material) -> WallData:
	if wall_data.centers.is_empty():
		return null
	wall_data.mesh = _wall_mesher.commit(material)
	return wall_data


## Tường dọc theo trục từ a tới b, chừa lỗ. Mỗi lỗ: [vị trí tính từ a, rộng, đáy, đỉnh].
func wall(a: Vector2, b: Vector2, height: float, color: Color, holes: Array = []) -> void:
	var length := a.distance_to(b)
	var along := (b - a) / length
	var cursor := 0.0
	var sorted := holes.duplicate()
	sorted.sort_custom(func(first: Array, second: Array) -> bool: return first[0] < second[0])
	for hole: Array in sorted:
		var left: float = hole[0] - hole[1] / 2.0
		_piece(a, along, cursor, left, 0.0, height, color)
		_piece(a, along, left, left + hole[1], 0.0, hole[2], color)
		_piece(a, along, left, left + hole[1], hole[3], height, color)
		cursor = left + hole[1]
	_piece(a, along, cursor, length, 0.0, height, color)


func _piece(a: Vector2, along: Vector2, from: float, to: float, bottom: float, top: float, color: Color) -> void:
	if to - from < 0.01 or top - bottom < 0.01:
		return
	var middle := a + along * (from + to) / 2.0
	var size := Vector3(absf(along.x) * (to - from), top - bottom, absf(along.y) * (to - from))
	size.x = maxf(size.x, 0.2)
	size.z = maxf(size.z, 0.2)
	var center := Vector3(middle.x, base + (bottom + top) / 2.0, middle.y)
	if wall_kind == SOLID:
		box(size, center, color)
		return
	wall_data.add(center, size, color, wall_kind)
	_wall_mesher.add_box(size, center, color)
	if wall_kind != BreakableWalls.Kind.PARTITION:
		_add_far(size, center, color, Basis.IDENTITY)
