class_name ScopeView
extends Control
## Vòng kính khi ngắm qua ống phóng: che quanh màn hình, vẽ vạch chữ thập có chấm đo.
## Chỉ vẽ lại lúc bật lên hoặc đổi cỡ cửa sổ.

const SEGMENTS := 48
const LINE := Color(0.02, 0.02, 0.02, 0.95)

var _weapon: WeaponHolder
var _crosshair: Control


func bind(weapon: WeaponHolder, crosshair: Control) -> void:
	_weapon = weapon
	_crosshair = crosshair


func _process(_delta: float) -> void:
	if _weapon and visible != _weapon.is_scoped:
		visible = _weapon.is_scoped
		_crosshair.visible = not visible


func _draw() -> void:
	var middle := size / 2.0
	var radius := size.y * 0.46
	var outside := size.length()
	for i in SEGMENTS:
		var from := Vector2.from_angle(i * TAU / SEGMENTS)
		var to := Vector2.from_angle((i + 1) * TAU / SEGMENTS)
		draw_colored_polygon([middle + from * radius, middle + from * outside, middle + to * outside, middle + to * radius], Color.BLACK)
	# Mép kính tối dần cho có chiều sâu.
	for step in 6:
		draw_arc(middle, radius - step * 5.0, 0.0, TAU, SEGMENTS * 2, Color(0, 0, 0, 0.5 - step * 0.08), 6.0)
	for direction: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN, Vector2.UP]:
		draw_line(middle + direction * 5.0, middle + direction * radius, LINE, 1.5)
		draw_line(middle + direction * radius * 0.55, middle + direction * radius, LINE, 5.0)
		if direction != Vector2.UP:
			for dot in range(1, 5):
				draw_circle(middle + direction * radius * 0.11 * dot, 2.5, LINE)
	draw_circle(middle, 1.8, Color(0.9, 0.1, 0.08))
