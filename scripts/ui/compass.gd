class_name Compass
extends Control
## La bàn trên cùng màn hình. Bắc là hướng -Z.

const DEGREES_VISIBLE := 130.0
const NAMES: Dictionary[int, String] = {0: "B", 45: "ĐB", 90: "Đ", 135: "ĐN", 180: "N", 225: "TN", 270: "T", 315: "TB"}

var player: Node3D

var _bearing := 0.0
var _marks_left := 0.0


func _process(delta: float) -> void:
	if player:
		# Có dấu thì khoảng cách đổi theo từng bước chân.
		_marks_left -= delta
		if _marks_left <= 0.0:
			_marks_left = 0.2
			queue_redraw()
		var bearing := fposmod(-player.global_rotation_degrees.y, 360.0)
		if not is_equal_approx(bearing, _bearing):
			_bearing = bearing
			queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	var middle := size.x / 2.0
	for degrees in range(0, 360, 15):
		var offset := wrapf(degrees - _bearing, -180.0, 180.0)
		if absf(offset) > DEGREES_VISIBLE / 2.0:
			continue
		var x := middle + offset / DEGREES_VISIBLE * size.x
		var color := Color(1, 1, 1, 1.0 - absf(offset) / (DEGREES_VISIBLE / 2.0) * 0.8)
		draw_line(Vector2(x, 0), Vector2(x, 7 if degrees % 45 == 0 else 4), color, 1.5)
		if absf(offset) > 9.0 and degrees % 45 == 0:
			_draw_centered(font, NAMES[degrees], x, 15, color)
		elif absf(offset) > 9.0 and degrees % 30 == 0:
			_draw_centered(font, str(degrees), x, 11, color * Color(1, 1, 1, 0.7))
	_draw_centered(font, "[%03d]" % (roundi(_bearing) % 360), middle, 18, Color.WHITE)
	_draw_marks(font, middle)


# Căn cứ và điểm đến: dấu và số mét, ở ngoài tầm la bàn thì nằm sát mép bên gần hơn.
func _draw_marks(font: Font, middle: float) -> void:
	if not player is Player:
		return
	for mark in (player as Player).marks:
		if not MapMarks.points_the_way(mark["kind"]):
			continue
		var to: Vector2 = mark["at"] - Vector2(player.global_position.x, player.global_position.z)
		var offset := wrapf(rad_to_deg(atan2(to.x, -to.y)) - _bearing, -180.0, 180.0)
		var x := middle + clampf(offset / DEGREES_VISIBLE, -0.5, 0.5) * size.x
		MapMarks.draw(self, mark["kind"], Vector2(x, 41), 7.0)
		_draw_centered(font, "%d m" % roundi(to.length()), x, 11, MapMarks.COLORS[mark["kind"]], 62.0)


func _draw_centered(font: Font, text: String, x: float, font_size: int, color: Color, y := 26.0) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string_outline(font, Vector2(x - width / 2.0, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color(0, 0, 0, color.a))
	draw_string(font, Vector2(x - width / 2.0, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
