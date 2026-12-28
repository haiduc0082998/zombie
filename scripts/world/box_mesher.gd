class_name BoxMesher
extends RefCounted
## Gộp nhiều hộp màu thành một mesh. Mỗi hộp luôn chiếm đúng VERTICES_PER_BOX đỉnh liên tiếp.

const VERTICES_PER_BOX := 36
## Đỉnh sát sàn tối đi, mặt trên sáng hơn: bóng tiếp xúc giả, không tốn gì khi vẽ.
const GROUND_SHADE := 0.68
const SHADE_HEIGHT := 0.3
const MIN_SHADED_HEIGHT := 0.6
const CORNERS: Array[Vector2] = [
	Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1)]

var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()


## `hidden` là các mặt khuất (theo trục của khối) khỏi dựng, cho nhẹ. Tường phá được phải đủ sáu mặt.
func add_box(size: Vector3, at: Vector3, color: Color, basis := Basis.IDENTITY, hidden: Array[Vector3] = []) -> void:
	var half := size / 2.0
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			var normal := Vector3.ZERO
			normal[axis] = side
			if normal in hidden:
				continue
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = 1.0
			var v := normal.cross(u)
			for pair in CORNERS:
				vertices.append(basis * ((normal + u * pair.x + v * pair.y) * half) + at)
				normals.append(basis * normal)
				var corner := vertices[-1]
				var shade := 1.0
				if normals[-1].y > 0.9:
					shade = 1.06
				elif normals[-1].y < -0.9:
					shade = 0.75
				elif size.y >= MIN_SHADED_HEIGHT and corner.y < SHADE_HEIGHT and corner.y < at.y:
					shade = GROUND_SHADE
				# Alpha giữ nguyên: nó nói chất liệu, xem shaders/facade.gdshader và solid.gdshader.
				colors.append(Color(color.r * shade, color.g * shade, color.b * shade, color.a).clamp())


## Khối tròn thuôn (nón, trụ, thân cây): `at` là tâm đáy. `top` bằng 0 thì thành hình nón.
func add_frustum(bottom: float, top: float, height: float, at: Vector3, color: Color, sides := 7, basis := Basis.IDENTITY) -> void:
	var base := at
	var peak := at + basis * Vector3(0, height, 0)
	for i in sides:
		var from := basis * Vector3.RIGHT.rotated(Vector3.UP, i * TAU / sides)
		var to := basis * Vector3.RIGHT.rotated(Vector3.UP, (i + 1) * TAU / sides)
		var out := ((from + to).normalized() * height + basis.y * (bottom - top)).normalized()
		_add_triangle(base + from * bottom, base + to * bottom, peak + from * top, out, color)
		_add_triangle(base + from * bottom, base + to * bottom, base, -basis.y, color.darkened(0.3))
		if top > 0.01:
			_add_triangle(base + to * bottom, peak + from * top, peak + to * top, out, color)
			_add_triangle(peak + from * top, peak + to * top, peak, basis.y, color.lightened(0.06))


## Khối tròn sần sùi nhiều mặt tam giác (tán lá, bụi). `radii` có ba cột là ba bán trục, `detail` là số lần chia nhỏ.
func add_blob(radii: Basis, at: Vector3, color: Color, detail := 1) -> void:
	for face in _sphere(detail):
		var corners: Array[Vector3] = []
		for corner: Vector3 in face:
			# Độ lồi lõm chỉ phụ thuộc hướng và vị trí, nên hai mặt kề nhau luôn khít.
			var bump := 0.9 + 0.2 * fposmod(sin(corner.dot(Vector3(12.99, 78.23, 37.72)) + at.x * 3.1 + at.z * 5.3) * 437.58, 1.0)
			corners.append(at + radii * (corner * bump))
		var normal := (corners[1] - corners[0]).cross(corners[2] - corners[0]).normalized()
		if normal.dot((corners[0] + corners[1] + corners[2]) / 3.0 - at) < 0.0:
			normal = -normal
		var shade := (0.9 + 0.2 * normal.y) * (0.96 + 0.08 * fposmod(sin(normal.dot(Vector3(41.3, 17.7, 63.1))) * 91.7, 1.0))
		_add_triangle(corners[0], corners[1], corners[2], normal, Color(color.r * shade, color.g * shade, color.b * shade).clamp())


## Khối nối các vòng điểm có cùng số đỉnh, mặt ngoài tự quay ra; hai đầu bịt kín.
func add_hull(rings: Array, color: Color) -> void:
	var middles: Array[Vector3] = []
	for ring: Array in rings:
		var sum := Vector3.ZERO
		for point: Vector3 in ring:
			sum += point
		middles.append(sum / ring.size())
	for i in rings.size() - 1:
		var middle := (middles[i] + middles[i + 1]) / 2.0
		for k in rings[i].size():
			var next: int = (k + 1) % (rings[i] as Array).size()
			add_facet(rings[i][k], rings[i][next], rings[i + 1][next], middle, color)
			add_facet(rings[i][k], rings[i + 1][next], rings[i + 1][k], middle, color)
	for end: int in [0, rings.size() - 1]:
		var ring: Array = rings[end]
		for k in range(1, ring.size() - 1):
			add_facet(ring[0], ring[k], ring[k + 1], middles[1 if end == 0 else end - 1], color)


## Mảnh phẳng lồi thấy được từ hai phía.
func add_sheet(points: Array, color: Color) -> void:
	var normal: Vector3 = (points[1] - points[0]).cross(points[2] - points[0]).normalized()
	for k in range(1, points.size() - 1):
		_add_triangle(points[0], points[k], points[k + 1], normal, color)
		_add_triangle(points[0], points[k], points[k + 1], -normal, color)


## Một tam giác quay mặt ra xa `middle`.
func add_facet(a: Vector3, b: Vector3, c: Vector3, middle: Vector3, color: Color) -> void:
	var normal := (b - a).cross(c - a)
	if normal.length_squared() < 1e-10:
		return
	normal = normal.normalized()
	if normal.dot((a + b + c) / 3.0 - middle) < 0.0:
		normal = -normal
	var shade := 1.05 if normal.y > 0.7 else 0.75 if normal.y < -0.7 else 1.0
	_add_triangle(a, b, c, normal, Color(color.r * shade, color.g * shade, color.b * shade, color.a).clamp())


# Khối 20 mặt đều, mỗi lần chia nhỏ thì một tam giác thành bốn.
static func _sphere(detail: int) -> Array[PackedVector3Array]:
	var points: Array[Vector3] = [Vector3.UP]
	for ring in 2:
		for i in 5:
			var turn := (i + ring * 0.5) * TAU / 5.0
			points.append(Vector3(cos(turn) * 0.8944, 0.4472 - ring * 0.8944, sin(turn) * 0.8944))
	points.append(Vector3.DOWN)
	var faces: Array[PackedVector3Array] = []
	for i in 5:
		var next := (i + 1) % 5
		faces.append(PackedVector3Array([points[0], points[1 + i], points[1 + next]]))
		faces.append(PackedVector3Array([points[1 + i], points[1 + next], points[6 + i]]))
		faces.append(PackedVector3Array([points[1 + next], points[6 + i], points[6 + next]]))
		faces.append(PackedVector3Array([points[11], points[6 + i], points[6 + next]]))
	for step in detail:
		var finer: Array[PackedVector3Array] = []
		for face in faces:
			var ab := (face[0] + face[1]).normalized()
			var bc := (face[1] + face[2]).normalized()
			var ca := (face[2] + face[0]).normalized()
			finer.append_array([PackedVector3Array([face[0], ab, ca]), PackedVector3Array([ab, face[1], bc]),
					PackedVector3Array([ca, bc, face[2]]), PackedVector3Array([ab, bc, ca])])
		faces = finer
	return faces


# Tự đảo thứ tự đỉnh cho mặt trước quay về phía `normal`.
func _add_triangle(a: Vector3, b: Vector3, c: Vector3, normal: Vector3, color: Color) -> void:
	var is_flipped := (b - a).cross(c - a).dot(normal) > 0.0
	for corner: Vector3 in ([a, c, b] if is_flipped else [a, b, c]):
		vertices.append(corner)
		normals.append(normal)
		colors.append(color)


## Một lá cỏ hình tam giác, thấy được từ hai phía. Pháp tuyến hướng lên để cả bụi sáng đều.
func add_blade(base: Vector3, side: Vector3, tip: Vector3, color: Color) -> void:
	for corner: Vector3 in [base - side, base + side, tip, base + side, base - side, tip]:
		vertices.append(corner)
		normals.append(Vector3.UP)
		colors.append(color if corner == tip else color.darkened(0.4))


## null nếu chưa có hộp nào.
func commit(material: Material) -> ArrayMesh:
	if vertices.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	return from_arrays(arrays, material)


static func from_arrays(arrays: Array, material: Material) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	return mesh
