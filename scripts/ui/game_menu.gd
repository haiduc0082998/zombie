class_name GameMenu
extends PanelContainer
## Bảng tạm dừng (Esc): chơi tiếp, lưu, tải, chơi mới, thoát. Cả thế giới đứng yên khi bảng này mở.

var player: Player

var _message := Label.new()
var _load := Button.new()
var _new_game := Button.new()
var _quality := Button.new()
var _fps := Button.new()
var _is_new_game_armed := false


func _init() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	visible = false
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(0.09, 0.1, 0.11, 0.96)
	frame.set_corner_radius_all(8)
	frame.set_content_margin_all(22)
	add_theme_stylebox_override("panel", frame)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 10)
	add_child(rows)
	var title := Label.new()
	title.text = "Tạm dừng"
	title.add_theme_font_size_override("font_size", 26)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(title)
	_add_button(rows, Button.new(), "Chơi tiếp (Esc)", close)
	_add_button(rows, Button.new(), "Lưu game (F5)", _on_save)
	_add_button(rows, _load, "Tải bản lưu (F9)", _on_load)
	_add_button(rows, Button.new(), "Toàn màn hình / cửa sổ (F11)", toggle_fullscreen)
	_add_button(rows, _quality, "", _on_quality)
	_add_button(rows, _fps, "", _on_fps)
	_add_button(rows, _new_game, "", _on_new_game)
	_add_button(rows, Button.new(), "Thoát game", func() -> void: get_tree().quit())
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	rows.add_child(_message)


func _add_button(rows: Control, button: Button, text: String, action: Callable) -> void:
	button.text = text
	button.custom_minimum_size = Vector2(260, 44)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	rows.add_child(button)


func open() -> void:
	_message.text = ""
	_load.disabled = not SaveGame.has_save()
	_arm_new_game(false)
	_refresh_graphics()
	show()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	if not visible:
		return
	hide()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.physical_keycode == KEY_F11:
		toggle_fullscreen()
		get_viewport().set_input_as_handled()
	elif visible and event.physical_keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()


func toggle_fullscreen() -> void:
	var window := get_window()
	window.mode = Window.MODE_WINDOWED if window.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN


func _on_save() -> void:
	_message.text = "Đã lưu" if SaveGame.save_from(player) else "Không lưu được lúc này"
	_load.disabled = not SaveGame.has_save()


func _on_quality() -> void:
	(get_tree().get_first_node_in_group(Graphics.GROUP) as Graphics).cycle()
	_refresh_graphics()


func _on_fps() -> void:
	var graphics: Graphics = get_tree().get_first_node_in_group(Graphics.GROUP)
	graphics.show_fps(not graphics.is_fps_shown)
	_refresh_graphics()


# Phòng thử không có City thì không có phần này.
func _refresh_graphics() -> void:
	var graphics: Graphics = get_tree().get_first_node_in_group(Graphics.GROUP)
	_quality.visible = graphics != null
	_fps.visible = graphics != null
	if graphics:
		_quality.text = "Đồ họa: " + graphics.text()
		_fps.text = "Hiện FPS: " + ("bật" if graphics.is_fps_shown else "tắt")


func _on_load() -> void:
	SaveGame.load_latest(player)


# Bấm hai lần mới chơi mới, để không lỡ tay mất đoạn chưa lưu.
func _on_new_game() -> void:
	if not _is_new_game_armed:
		_arm_new_game(true)
		return
	get_tree().paused = false
	get_tree().reload_current_scene()


func _arm_new_game(is_armed: bool) -> void:
	_is_new_game_armed = is_armed
	_new_game.text = "Chắc chưa? Bấm lần nữa" if is_armed else "Chơi mới"
