class_name MicroscopeView
extends Control
## Ô nhìn của kính hiển vi: vi khuẩn bơi quanh, nước đục thì nền ngả nâu. Đếm được đúng bằng số đo.

const RADIUS := 92.0

var count := -1
var murk := 0.0

var _time := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(RADIUS * 2 + 12, RADIUS * 2 + 12)


## `new_count` < 0 = chưa đặt mẫu lên kính.
func show_sample(new_count: int, new_murk: float) -> void:
	count = new_count
	murk = clampf(new_murk, 0.0, 1.0)
	queue_redraw()


func _process(delta: float) -> void:
	if is_visible_in_tree() and count > 0:
		_time += delta
		queue_redraw()


func _draw() -> void:
	var center := size / 2.0
	draw_circle(center, RADIUS + 5.0, Color(0.03, 0.03, 0.04))
	if count < 0:
		draw_circle(center, RADIUS, Color(0.12, 0.13, 0.15))
		return
	draw_circle(center, RADIUS, Color(0.86, 0.93, 0.9).lerp(Color(0.62, 0.52, 0.34), murk))
	for i in count:
		# Góc vàng rải đều, nên không con nào che con nào.
		var spread := sqrt((i + 0.5) / maxf(count, 1.0)) * (RADIUS - 12.0)
		var angle := i * 2.39996 + sin(_time * 0.35 + i) * 0.12
		var at := center + Vector2.from_angle(angle) * spread + Vector2(sin(_time * 1.3 + i * 1.7), cos(_time * 1.1 + i * 2.3)) * 2.5
		var along := Vector2.from_angle(i * 1.9 + sin(_time * 0.8 + i) * 0.6) * 5.0
		draw_line(at - along, at + along, Color(0.16, 0.36, 0.24), 5.0, true)
		draw_circle(at - along, 2.5, Color(0.16, 0.36, 0.24))
		draw_circle(at + along, 2.5, Color(0.16, 0.36, 0.24))
