class_name PanelKit
extends RefCounted
## Kiểu dáng chung cho các bảng dựng bằng code.

const TITLE := Color(0.62, 0.8, 0.88)


static func frame(panel: PanelContainer) -> VBoxContainer:
	panel.visible = false
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.08, 0.09, 0.1, 0.97)
	box.set_corner_radius_all(8)
	box.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", box)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	panel.add_child(rows)
	return rows


static func label(parent: Node, text := "", size := 15, width := 0.0) -> Label:
	var result := Label.new()
	result.text = text
	result.add_theme_font_size_override("font_size", size)
	if width > 0.0:
		result.custom_minimum_size.x = width
		result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(result)
	return result


static func heading(parent: Node, text: String) -> Label:
	var result := label(parent, text, 17)
	result.add_theme_color_override("font_color", TITLE)
	return result


static func title(parent: Node, text: String) -> Label:
	var result := label(parent, text, 22)
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return result


static func button(parent: Node, text: String, on_press: Callable, height := 34.0) -> Button:
	var result := Button.new()
	result.text = text
	result.custom_minimum_size.y = height
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result.focus_mode = Control.FOCUS_NONE
	for entry: Array in [["normal", Color(0.2, 0.24, 0.27)], ["pressed", Color(0.24, 0.45, 0.52)]]:
		var face := StyleBoxFlat.new()
		face.bg_color = entry[1]
		face.set_corner_radius_all(5)
		face.set_content_margin_all(5)
		result.add_theme_stylebox_override(entry[0], face)
	result.pressed.connect(on_press)
	parent.add_child(result)
	return result


static func clear(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
