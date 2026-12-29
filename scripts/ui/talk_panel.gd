class_name TalkPanel
extends Control
## Nói chuyện với Maya (E): chữ chạy dần ở dưới màn hình, các câu trả lời là từng dòng chữ, chọn bằng phím số hoặc chuột.

const WIDTH := 760.0
const LETTERS_PER_SECOND := 45.0
const NAME_COLOR := Color(1.0, 0.68, 0.8)
const ASK_TEXT := "Ừ, hỏi đi. Bạn muốn biết chuyện gì?"

var _player: Player
var _story: MayaStory
var _speech: Label
var _choices := VBoxContainer.new()
var _shown_letters := 0.0


func _init() -> void:
	visible = false
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var shade := TextureRect.new()
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.82)])
	gradient.offsets = PackedFloat32Array([0.0, 0.4])
	var fade := GradientTexture2D.new()
	fade.gradient = gradient
	fade.fill_to = Vector2(0, 1)
	shade.texture = fade
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	shade.anchor_top = 0.42
	shade.anchor_right = 1.0
	shade.anchor_bottom = 1.0
	add_child(shade)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 6)
	rows.anchor_left = 0.5
	rows.anchor_right = 0.5
	rows.anchor_top = 1.0
	rows.anchor_bottom = 1.0
	rows.offset_left = -WIDTH / 2.0
	rows.offset_right = WIDTH / 2.0
	rows.offset_bottom = -20.0
	rows.grow_vertical = GROW_DIRECTION_BEGIN
	add_child(rows)
	PanelKit.label(rows, "Maya", 20).add_theme_color_override("font_color", NAME_COLOR)
	_speech = PanelKit.label(rows, "", 18, WIDTH)
	_speech.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_choices.add_theme_constant_override("separation", 0)
	rows.add_child(_choices)


func open(player: Player, story: MayaStory) -> void:
	_player = player
	_story = story
	var speech := story.current_say()
	story.on_talk()
	_show_main(speech)
	show()


## Hỏi một chuyện trong Lessons.TOPICS.
func ask(id: StringName) -> void:
	_say(Lessons.TOPICS[id][1])


func text() -> String:
	return _speech.text


func choices() -> Array[String]:
	var result: Array[String] = []
	for button: Button in _choices.get_children():
		result.append(button.text)
	return result


## Chọn dòng thứ `index`, tính từ 0.
func choose(index: int) -> void:
	if index < _choices.get_child_count():
		(_choices.get_child(index) as Button).pressed.emit()


func _process(delta: float) -> void:
	if not visible:
		return
	if not _story.is_alive():
		_player.close_menus()
		return
	_shown_letters += LETTERS_PER_SECOND * delta
	_speech.visible_characters = -1 if _is_typed() else int(_shown_letters)


# Phím số trong lúc nói chuyện là chọn câu, không phải dùng đồ.
func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: Key = event.physical_keycode
	if key in [KEY_SPACE, KEY_ENTER, KEY_E]:
		if _is_typed():
			_player.close_menus()
		else:
			_shown_letters = _speech.text.length()
	elif key >= KEY_1 and key <= KEY_9:
		choose(key - KEY_1)
	else:
		return
	accept_event()


func _is_typed() -> bool:
	return _shown_letters >= _speech.text.length()


func _say(speech: String) -> void:
	_speech.text = speech
	_speech.visible_characters = 0
	_shown_letters = 0.0


func _show_main(speech: String) -> void:
	_say(speech)
	PanelKit.clear(_choices)
	var is_alive := _story.phase == MayaStory.Phase.ALIVE
	if is_alive:
		_add_choice("Mình muốn hỏi vài chuyện.", _show_topics)
		if _story.lesson < Lessons.count() and not _story.is_silent:
			_add_choice("Cái này mình biết rồi, qua chuyện khác đi.", _on_skip)
		if _story.maya.mode != Maya.Mode.WORK:
			_add_choice("Đi theo mình." if _story.maya.mode == Maya.Mode.WAIT else "Đợi ở đây nhé.", _on_wait)
		_add_choice("Dạy mình tiếp đi." if _story.is_silent else "Để mình tự lo, khỏi chỉ nữa.", _on_silent)
	_add_choice("Thôi, đi tiếp.", func() -> void: _player.close_menus())


func _show_topics() -> void:
	_say(ASK_TEXT)
	PanelKit.clear(_choices)
	for id: StringName in Lessons.TOPICS:
		_add_choice(Lessons.TOPICS[id][0], ask.bind(id))
	_add_choice("Hỏi vậy đủ rồi.", func() -> void: _show_main("Ừ, nhớ kỹ nhé."), false)


func _add_choice(words: String, on_press: Callable, is_numbered := true) -> void:
	var button := Button.new()
	button.text = "%d. %s" % [_choices.get_child_count() + 1, words] if is_numbered else "    " + words
	button.flat = true
	button.focus_mode = FOCUS_NONE
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.size_flags_horizontal = SIZE_SHRINK_BEGIN
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", Color(0.8, 0.82, 0.84))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.85, 0.4))
	button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	button.pressed.connect(on_press)
	_choices.add_child(button)


func _on_skip() -> void:
	_story.skip_lesson()
	_show_main("Giỏi vậy. Được, để mình chỉ cái khác.")


func _on_wait() -> void:
	_story.toggle_wait()
	_show_main("Ừ, mình đợi ở đây. Đi cẩn thận nhé." if _story.maya.mode == Maya.Mode.WAIT else "Đi thôi, mình theo sau bạn.")


func _on_silent() -> void:
	_story.is_silent = not _story.is_silent
	_show_main("Rồi, mình im. Cần gì cứ hỏi nhé." if _story.is_silent else "Được, mình học tiếp nào.")
