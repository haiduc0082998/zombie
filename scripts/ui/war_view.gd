class_name WarView
extends Control
## Lớp hiển thị cho đồ chơi hạng nặng: lóa mắt, tối màn hình khi đi thang máy,
## loại lựu đạn đang cầm, khóa mục tiêu, tình trạng xe và thanh máu của boss.

const FADE_SECONDS := 0.45
const FLASH_SECONDS := 3.2
const REFRESH_INTERVAL := 0.1

var player: Player

var _flash := _overlay(Color(1, 1, 1, 0))
var _fade := _overlay(Color(0, 0, 0, 0))
var _grenades := _label(20)
var _lock := _label(22)
var _vehicle := _label(20)
var _energy := _label(16)
var _boss := VBoxContainer.new()
var _boss_name := _label(20)
var _boss_bar := ProgressBar.new()
var _flash_tween: Tween
var _fade_tween: Tween
var _refresh_left := 0.0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_flash)
	_put(_grenades, Vector2(1, 1), Rect2(-380, -128, 356, 30), HORIZONTAL_ALIGNMENT_RIGHT)
	_put(_vehicle, Vector2(0.5, 1), Rect2(-260, -78, 520, 30), HORIZONTAL_ALIGNMENT_CENTER)
	_put(_lock, Vector2(0.5, 0.5), Rect2(-260, 70, 520, 34), HORIZONTAL_ALIGNMENT_CENTER)
	_put(_energy, Vector2(0, 1), Rect2(20, -253, 300, 26), HORIZONTAL_ALIGNMENT_LEFT)
	_boss.mouse_filter = MOUSE_FILTER_IGNORE
	_boss.visible = false
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_bar.custom_minimum_size = Vector2(460, 16)
	_boss_bar.show_percentage = false
	_boss_bar.mouse_filter = MOUSE_FILTER_IGNORE
	for style: Array in [["background", Color(0, 0, 0, 0.6)], ["fill", Color(0.78, 0.16, 0.12)]]:
		var box := StyleBoxFlat.new()
		box.bg_color = style[1]
		_boss_bar.add_theme_stylebox_override(style[0], box)
	_boss.add_child(_boss_name)
	_boss.add_child(_boss_bar)
	_put(_boss, Vector2(0.5, 0), Rect2(-230, 84, 460, 50))
	add_child(_fade)
	_energy.modulate = Color(0.6, 1.0, 0.45)
	_vehicle.modulate = Color(1.0, 0.92, 0.75)


static func _overlay(color: Color) -> ColorRect:
	var rect := ColorRect.new()
	rect.color = color
	rect.mouse_filter = MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(PRESET_FULL_RECT)
	return rect


static func _label(size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	return label


func _put(control: Control, anchor: Vector2, area: Rect2, alignment := -1) -> void:
	control.anchor_left = anchor.x
	control.anchor_right = anchor.x
	control.anchor_top = anchor.y
	control.anchor_bottom = anchor.y
	control.offset_left = area.position.x
	control.offset_top = area.position.y
	control.offset_right = area.end.x
	control.offset_bottom = area.end.y
	if alignment >= 0:
		(control as Label).horizontal_alignment = alignment as HorizontalAlignment
	add_child(control)


## `strength` 0-1. Trắng xóa một lúc rồi rõ dần, chỉ lóe một lần.
func dazzle(strength: float) -> void:
	if _flash_tween:
		_flash_tween.kill()
	_flash.color.a = maxf(_flash.color.a, strength)
	_flash_tween = create_tween()
	_flash_tween.tween_interval(strength * 0.8)
	_flash_tween.tween_property(_flash, "color:a", 0.0, FLASH_SECONDS * strength)


func flash_alpha() -> float:
	return _flash.color.a


func is_fading() -> bool:
	return _fade_tween != null and _fade_tween.is_running()


## Tối dần, gọi `middle` lúc tối hẳn, rồi sáng lại.
func fade(middle: Callable) -> void:
	_fade_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_fade_tween.tween_property(_fade, "color:a", 1.0, FADE_SECONDS)
	_fade_tween.tween_callback(middle)
	_fade_tween.tween_interval(0.25)
	_fade_tween.tween_property(_fade, "color:a", 0.0, FADE_SECONDS)


func _process(delta: float) -> void:
	# Lớp phủ kín màn hình dù trong suốt vẫn tốn sức vẽ, nên ẩn hẳn khi không dùng.
	_flash.visible = _flash.color.a > 0.0
	_fade.visible = _fade.color.a > 0.0
	_refresh_left -= delta
	if player and _refresh_left <= 0.0:
		_refresh_left = REFRESH_INTERVAL
		refresh()


func refresh() -> void:
	var owned := player.throwables()
	if owned.is_empty():
		_grenades.text = ""
	else:
		var current: ThrowableData = player.throwable if owned.has(player.throwable) else owned[0]
		_grenades.text = "[G] %s x%d%s" % [current.display_name, player.inventory.total_of(current), "   [H] Đổi" if owned.size() > 1 else ""]
	_energy.text = "Tăng lực: %d giây" % ceili(player.stats.energy_left) if player.stats.is_energized() else ""
	_refresh_lock()
	var jeep := player.vehicle
	_vehicle.text = "%d km/h    Xăng %d%%    Máy %d%%" % [roundi(absf(jeep.speed) * 3.6), roundi(jeep.fuel),
			roundi(jeep.health / Jeep.MAX_HEALTH * 100.0)] if jeep else ""
	_refresh_boss()


func _refresh_lock() -> void:
	var weapon := player.weapon
	if weapon.equipped == null or not weapon.equipped.needs_lock or not weapon.is_aiming:
		_lock.text = ""
	elif not is_instance_valid(weapon.lock_target):
		_lock.text = "Tìm mục tiêu..."
		_lock.modulate = Color(0.9, 0.9, 0.9)
	elif weapon.is_locked():
		_lock.text = "ĐÃ KHÓA: %s" % (weapon.lock_target as WarMachine).display_name
		_lock.modulate = Color(1.0, 0.3, 0.25)
	else:
		_lock.text = "Đang khóa %d%%" % roundi(weapon.lock_progress * 100.0)
		_lock.modulate = Color(1.0, 0.85, 0.3)


## Chiếc gần nhất đang đánh người chơi.
func _refresh_boss() -> void:
	var nearest: WarMachine = null
	for machine: WarMachine in get_tree().get_nodes_in_group(WarMachine.GROUP):
		if machine.is_awake and (nearest == null or machine.global_position.distance_squared_to(player.global_position)
				< nearest.global_position.distance_squared_to(player.global_position)):
			nearest = machine
	_boss.visible = nearest != null
	if nearest:
		_boss_name.text = nearest.display_name
		_boss_bar.max_value = nearest.max_health
		_boss_bar.value = nearest.health
		return
	var mutant := get_tree().get_first_node_in_group(LabMutant.BOSS_GROUP) as LabMutant
	if mutant and mutant.is_awake and mutant.can_process():
		_boss.show()
		_boss_name.text = mutant.display_name
		_boss_bar.max_value = mutant.max_health
		_boss_bar.value = mutant.health_left()
