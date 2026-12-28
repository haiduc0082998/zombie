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
## Chất liệu ghi vào alpha của màu, shaders/facade.gdshader đọc.
const LOOK_GRAIN := 0.9
const LOOK_BRICK := 0.8
const LOOK_METAL := 0.7
const LOOK_SHEET := 0.6
const LOOK_FABRIC := 0.5
const LOOK_PLANK := 0.4
const LOOK_TILE := 0.2
const LOOK_GLASS := 0.0
const TRIM := Color(0.8, 0.77, 0.7)
const PANE := Color(0.5, 0.62, 0.66)
## Âm = theo loại tường.
var wall_look := -1.0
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


func hull(rings: Array, color: Color) -> void:
	add_hull(rings, color)


## Hộp vát mép trên và dưới; vát từ 3 cm trở lên thì bo luôn bốn cạnh đứng (nệm, gối).
func bevel(size: Vector3, at: Vector3, color: Color, inset: float, angles := Vector3.ZERO) -> void:
	var basis := Basis.from_euler(angles * PI / 180.0)
	var half := size / 2.0
	var cut := minf(inset, minf(half.x, minf(half.y, half.z)) * 0.9)
	var rings := []
	for level: Vector2 in [Vector2(-half.y, cut), Vector2(cut - half.y, 0.0), Vector2(half.y - cut, 0.0), Vector2(half.y, cut)]:
		var x := half.x - level.y
		var z := half.z - level.y
		var outline := [Vector2(-x, -z), Vector2(x, -z), Vector2(x, z), Vector2(-x, z)]
		if inset >= 0.03:
			outline = [Vector2(cut - x, -z), Vector2(x - cut, -z), Vector2(x, cut - z), Vector2(x, z - cut), Vector2(x - cut, z), Vector2(cut - x, z), Vector2(-x, z - cut), Vector2(-x, cut - z)]
		rings.append(outline.map(func(point: Vector2) -> Vector3: return at + basis * Vector3(point.x, level.x, point.y)))
	add_hull(rings, color)


## Chép hình của `part` vào đây sau khi dời và xoay. Không kèm va chạm.
func put(part: RefCounted, by: Transform3D) -> void:
	var turn := by.basis.inverse().transposed()
	for i in part.vertices.size():
		vertices.append(by * part.vertices[i])
		normals.append((turn * part.normals[i]).normalized())
		colors.append(part.colors[i])


## Như leaf() nhưng hình do `build` vẽ vào một Kit riêng, theo tọa độ lúc đóng.
func flap(build: Callable, pivot: Vector3, turn: Vector3, slide := Vector3.ZERO) -> void:
	var drawn: RefCounted = get_script().new()
	build.call(drawn)
	put(drawn, Transform3D.IDENTITY)
	var part: RefCounted = get_script().new()
	part.put(drawn, Transform3D(Basis.IDENTITY, -pivot))
	leaves.append([part, pivot, turn, slide])


## Thanh vuông nối hai điểm.
func beam(from: Vector3, to: Vector3, width: float, color: Color) -> void:
	var along := (to - from).normalized()
	var side := along.cross(Vector3.UP if absf(along.y) < 0.95 else Vector3.RIGHT).normalized()
	add_box(Vector3(width, from.distance_to(to), width), (from + to) / 2.0, color, Basis(side, along, side.cross(along)))


## Mái dốc hai bên, sống mái dọc trục X, đầu hồi hình tam giác. Va chạm là hai tấm mái.
func gable(size: Vector3, rise: float, roof: Color, wall_color: Color) -> void:
	var half := size.z / 2.0 + 0.5
	var length := Vector2(half, rise).length() + 0.1
	var tilt := atan2(rise, half)
	roof.a = LOOK_TILE
	for side: float in [-1.0, 1.0]:
		box(Vector3(size.x + 0.9, 0.16, length), Vector3(0, size.y + rise / 2.0, side * half / 2.0), roof.darkened(0.05 * (side + 1.0)), true,
				Vector3(rad_to_deg(tilt) * side, 0, 0))
		# Máng xối và diềm mái.
		frustum(0.07, 0.07, size.x + 0.9, Vector3(size.x / 2.0 + 0.45, size.y - 0.02, side * (half + 0.06)), Color(0.4, 0.4, 0.4), false, 6, Vector3(0, 0, 90))
		for x: float in [-1.0, 1.0]:
			beam(Vector3(x * (size.x / 2.0 + 0.47), size.y + rise + 0.03, 0), Vector3(x * (size.x / 2.0 + 0.47), size.y - 0.04, side * (half + 0.03)), 0.2, TRIM.darkened(0.15))
	box(Vector3(size.x + 1.0, 0.12, 0.34), Vector3(0, size.y + rise + 0.09, 0), Color(roof, 1.0).darkened(0.25), false)
	var low := size.y + rise * (1.0 - size.z / 2.0 / half)
	for x: float in [-1.0, 1.0]:
		var outer := x * (size.x / 2.0 - 0.02)
		add_sheet([Vector3(outer, size.y, -size.z / 2.0), Vector3(outer, size.y, size.z / 2.0), Vector3(outer, low, size.z / 2.0),
				Vector3(outer, size.y + rise, 0), Vector3(outer, low, -size.z / 2.0)], wall_color)
		# Ô thông gió dưới đỉnh mái.
		if rise > 1.5:
			box(Vector3(0.06, 0.5, 0.6), Vector3(x * size.x / 2.0, size.y + rise * 0.5, 0), TRIM, false)
			box(Vector3(0.08, 0.38, 0.48), Vector3(x * size.x / 2.0, size.y + rise * 0.5, 0), Color(0.12, 0.11, 0.1), false)


## Khung quanh lỗ cửa, bậu cửa sổ và mảnh kính vỡ còn dính ở mép. Nằm ngoài lòng lỗ nên không cản ai.
func _trim(a: Vector2, along: Vector2, hole: Array) -> void:
	var middle: Vector2 = a + along * float(hole[0])
	var turn := Basis(Vector3(along.x, 0, along.y), Vector3.UP, Vector3(-along.y, 0, along.x))
	var width: float = hole[1]
	var low: float = base + hole[2]
	var top: float = base + hole[3]
	var is_window: bool = hole[2] > 0.2
	var paint := TRIM if wall_kind != BreakableWalls.Kind.PARTITION else Color(0.5, 0.37, 0.25)
	var place := func(size: Vector3, x: float, y: float) -> void:
		add_box(size, Vector3(middle.x, y, middle.y) + turn * Vector3(x, 0, 0), paint, turn)
	place.call(Vector3(width + 0.2, 0.1, 0.29), 0.0, top + 0.05)
	for side: float in [-1.0, 1.0]:
		place.call(Vector3(0.1, top - low, 0.27), side * (width / 2.0 + 0.05), (top + low) / 2.0)
	if not is_window:
		return
	place.call(Vector3(width + 0.36, 0.07, 0.4), 0.0, low - 0.035)
	var random := RandomNumberGenerator.new()
	random.seed = hash([middle.snappedf(0.1), low])
	for i in 5:
		var x := random.randf_range(-0.42, 0.42) * width
		var half := random.randf_range(0.05, 0.14)
		var is_top := random.randf() < 0.4
		var root := top if is_top else low
		var tip := root + random.randf_range(0.1, 0.34) * (-1.0 if is_top else 1.0)
		var shard := []
		for point: Vector2 in [Vector2(x - half, root), Vector2(x + half, root), Vector2(x + random.randf_range(-half, half), tip)]:
			shard.append(Vector3(middle.x, point.y, middle.y) + turn * Vector3(point.x, 0, 0))
		add_sheet(shard, Color(PANE, LOOK_GLASS))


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


## Lấy những gì đã dựng tới lúc này làm hình lúc mở. Gọi trước `leaf()` để nắp đóng không còn nằm lại.
func keep_open_look() -> void:
	frame = get_script().new()
	frame.vertices = vertices.duplicate()
	frame.normals = normals.duplicate()
	frame.colors = colors.duplicate()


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
	color.a = wall_look if wall_look >= 0.0 else LOOK_BRICK if wall_kind == BreakableWalls.Kind.BRICK else LOOK_SHEET if wall_kind == BreakableWalls.Kind.SHEET else 1.0
	for hole: Array in sorted:
		if wall_kind != SOLID:
			_trim(a, along, hole)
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
