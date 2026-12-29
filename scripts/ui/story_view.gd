class_name StoryView
extends Control
## Lời Maya nói ở nửa dưới màn hình và việc cần làm ở góc phải trên. Chỉ hiện khi có MayaStory.

const REFRESH_INTERVAL := 0.1

var _story: MayaStory
var _line := Label.new()
var _goal := Label.new()
var _refresh_left := 0.0


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_setup(_line, 19, Color(1.0, 0.86, 0.9))
	_line.anchor_left = 0.5
	_line.anchor_right = 0.5
	_line.anchor_top = 0.72
	_line.anchor_bottom = 0.72
	_line.offset_left = -330
	_line.offset_right = 330
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_setup(_goal, 16, Color(1.0, 0.85, 0.4))
	_goal.anchor_left = 1.0
	_goal.anchor_right = 1.0
	_goal.offset_left = -316
	_goal.offset_right = -16
	_goal.offset_top = 16
	_goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _setup(label: Label, font_size: int, color: Color) -> void:
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	add_child(label)


func _process(delta: float) -> void:
	_refresh_left -= delta
	if _refresh_left > 0.0:
		return
	_refresh_left = REFRESH_INTERVAL
	if not is_instance_valid(_story):
		_story = get_tree().get_first_node_in_group(MayaStory.GROUP)
	var is_talking := (get_parent() as HUD).talk_panel.visible
	_line.visible = not is_talking
	_goal.visible = not is_talking
	_line.text = "Maya: " + _story.line() if _story and _story.line() else ""
	_goal.text = "▸ " + _story.goal() if _story and _story.goal() else ""
