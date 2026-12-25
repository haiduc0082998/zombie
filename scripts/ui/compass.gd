class_name Compass
extends Control
## La bàn trên cùng màn hình. Bắc là hướng -Z.

const DEGREES_VISIBLE := 130.0
const NAMES: Dictionary[int, String] = {0: "B", 45: "ĐB", 90: "Đ", 135: "ĐN", 180: "N", 225: "TN", 270: "T", 315: "TB"}

var player: Node3D

var _bearing := 0.0


func _process(_delta: float) -> void:
	if player:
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


func _draw_centered(font: Font, text: String, x: float, font_size: int, color: Color) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string_outline(font, Vector2(x - width / 2.0, 26), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color(0, 0, 0, color.a))
	draw_string(font, Vector2(x - width / 2.0, 26), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
