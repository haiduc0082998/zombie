class_name KeypadPanel
extends PanelContainer
## Bàn phím số của két. Bấm chuột hoặc gõ phím số; Enter để thử, Backspace để xóa.

signal solved

const MAX_DIGITS := 12
const KEYS: Array[String] = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "Xóa", "0", "Mở"]
const COLOR_IDLE := Color(0.45, 0.95, 0.55)
const COLOR_WRONG := Color(1.0, 0.35, 0.3)

var _check: Callable
var _entered := ""
var _title := Label.new()
var _display := Label.new()
var _buttons: Dictionary[String, Button] = {}


func _init() -> void:
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(0.09, 0.1, 0.11, 0.96)
	frame.border_color = Color(0.4, 0.42, 0.45)
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(8)
	frame.set_content_margin_all(18)
	add_theme_stylebox_override("panel", frame)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 10)
	add_child(rows)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(_title)
	var screen := StyleBoxFlat.new()
	screen.bg_color = Color(0.02, 0.07, 0.04)
	screen.set_corner_radius_all(4)
	screen.set_content_margin_all(8)
	_display.add_theme_stylebox_override("normal", screen)
	_display.add_theme_font_size_override("font_size", 28)
	_display.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(_display)
	var grid := GridContainer.new()
	grid.columns = 3
	rows.add_child(grid)
	for key in KEYS:
		var button := Button.new()
		button.text = key
		button.custom_minimum_size = Vector2(84, 52)
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 20)
		button.pressed.connect(press.bind(key))
		grid.add_child(button)
		_buttons[key] = button


func open(title: String, check: Callable) -> void:
	_title.text = title + "   (Esc: thôi)"
	_check = check
	_set_entered("")
	show()


func button_for(key: String) -> Button:
	return _buttons[key]


## `key` là một mục trong KEYS.
func press(key: String) -> void:
	Sfx.play(self, "beep", 0.0, 0.03)
	if key == "Xóa":
		_set_entered("")
	elif key != "Mở":
		_set_entered((_entered + key).left(MAX_DIGITS))
	elif _entered.is_empty():
		return
	elif _check.call(_entered):
		solved.emit()
	else:
		_set_entered("")
		Sfx.play(self, "wrong")
		_display.text = "SAI MÃ"
		_display.modulate = COLOR_WRONG


# Dùng mã phím vật lý để gõ được cả khi bàn phím đang ở kiểu tiếng Việt.
func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey and event.pressed and not event.echo):
		return
	var code: Key = event.physical_keycode
	if code >= KEY_0 and code <= KEY_9:
		press(str(code - KEY_0))
	elif code >= KEY_KP_0 and code <= KEY_KP_9:
		press(str(code - KEY_KP_0))
	elif code == KEY_BACKSPACE:
		_set_entered(_entered.left(-1))
	elif code in [KEY_ENTER, KEY_KP_ENTER]:
		press("Mở")
	else:
		return
	get_viewport().set_input_as_handled()


func _set_entered(value: String) -> void:
	_entered = value
	_display.text = value if value else "- - - -"
	_display.modulate = COLOR_IDLE
