class_name MapMarks
extends RefCounted
## Các loại dấu người chơi tự đặt trên bản đồ (M). Dấu nằm trong Player.marks: {"kind": Kind, "at": Vector2(x, z)}.

enum Kind { BASE, GOAL, LOOT, DANGER }

const NAMES: Array[String] = ["Căn cứ", "Điểm đến", "Có đồ", "Nguy hiểm"]
const COLORS: Array[Color] = [Color(0.45, 0.95, 0.5), Color(0.45, 0.75, 1.0), Color(1.0, 0.85, 0.25), Color(1.0, 0.35, 0.3)]
const OUTLINE := Color(0.05, 0.06, 0.07, 0.95)
const MAX_MARKS := 40


## Căn cứ và điểm đến luôn chỉ hướng ở la bàn và mép bản đồ nhỏ; hai loại kia chỉ hiện khi ở gần.
static func points_the_way(kind: Kind) -> bool:
	return kind == Kind.BASE or kind == Kind.GOAL


static func draw(canvas: CanvasItem, kind: Kind, at: Vector2, radius: float) -> void:
	var shape: PackedVector2Array
	match kind:
		Kind.BASE:
			shape = [Vector2(0, -1), Vector2(1, -0.1), Vector2(0.7, -0.1), Vector2(0.7, 0.9), Vector2(-0.7, 0.9), Vector2(-0.7, -0.1), Vector2(-1, -0.1)]
		Kind.GOAL:
			shape = [Vector2(-0.55, -1), Vector2(0.9, -0.5), Vector2(-0.25, 0), Vector2(-0.25, 1), Vector2(-0.55, 1)]
		Kind.LOOT:
			for i in 10:
				shape.append(Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * (1.1 if i % 2 == 0 else 0.5))
		_:
			for i in 12:
				shape.append(Vector2.from_angle(PI / 4.0 + (i / 3) * PI / 2.0 + [-0.25, 0.25, PI / 4.0][i % 3]) * [1.1, 1.1, 0.4][i % 3])
	var placed: PackedVector2Array = []
	for point in shape:
		placed.append(at + point * radius)
	canvas.draw_colored_polygon(placed, COLORS[kind])
	placed.append(placed[0])
	canvas.draw_polyline(placed, OUTLINE, maxf(radius * 0.18, 1.0), true)
