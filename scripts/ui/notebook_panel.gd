class_name NotebookPanel
extends PanelContainer
## Sổ tay (L): xem lại số đo và chuyện đã xảy ra, đánh dấu, tự ghi thêm. Trang thứ hai là lời dặn của Maya.

const WIDTH := 760.0
const EMPTY := "Sổ còn trắng. Đo mẫu ở bàn thí nghiệm, hoặc tự ghi điều bạn nhận ra."

var _player: Player
var _is_advice := false
var _tabs: Array[Button] = []
var _list := VBoxContainer.new()
var _input_row := HBoxContainer.new()
var _input := LineEdit.new()


func _init() -> void:
	var rows := PanelKit.frame(self)
	PanelKit.title(rows, "Sổ tay")
	var tabs := HBoxContainer.new()
	rows.add_child(tabs)
	_tabs.append(PanelKit.button(tabs, "Quan sát", show_page.bind(false)))
	_tabs.append(PanelKit.button(tabs, "Lời dặn của Maya", show_page.bind(true)))
	for tab in _tabs:
		tab.toggle_mode = true
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(WIDTH + 20, 400)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rows.add_child(scroll)
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	scroll.add_child(_list)
	_input.placeholder_text = "Tự ghi điều bạn nhận ra rồi nhấn Enter"
	_input.max_length = 160
	_input.size_flags_horizontal = SIZE_EXPAND_FILL
	_input.text_submitted.connect(_on_submitted)
	_input_row.add_child(_input)
	rows.add_child(_input_row)
	PanelKit.label(rows, "L hoặc Esc: đóng", 13).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func open(player: Player) -> void:
	_player = player
	_input.clear()
	show_page(false)
	show()


func is_typing() -> bool:
	return visible and _input.has_focus()


func show_page(is_advice: bool) -> void:
	_is_advice = is_advice
	_tabs[0].set_pressed_no_signal(not is_advice)
	_tabs[1].set_pressed_no_signal(is_advice)
	_input_row.visible = not is_advice
	refresh()


func refresh() -> void:
	PanelKit.clear(_list)
	if _is_advice:
		for id: StringName in Lessons.TOPICS:
			PanelKit.heading(_list, Lessons.TOPICS[id][0])
			PanelKit.label(_list, Lessons.TOPICS[id][1], 15, WIDTH)
		return
	var entries := _player.notebook.entries
	if entries.is_empty():
		PanelKit.label(_list, EMPTY, 15, WIDTH)
	for i in range(entries.size() - 1, -1, -1):
		var row := HBoxContainer.new()
		_list.add_child(row)
		PanelKit.label(row, LabNotebook.describe(entries[i]), 15, WIDTH - 130.0)
		var mark := PanelKit.button(row, LabNotebook.MARK_NAMES[entries[i]["mark"]], _cycle.bind(entries[i]), 28.0)
		mark.size_flags_vertical = SIZE_SHRINK_BEGIN
		mark.modulate = [Color.WHITE, Color(0.6, 1.0, 0.6), Color(1.0, 0.6, 0.5)][entries[i]["mark"]]


func text() -> String:
	var parts: PackedStringArray = []
	for label: Label in _list.find_children("*", "Label", true, false):
		parts.append(label.text)
	return "\n".join(parts)


func _cycle(entry: Dictionary) -> void:
	_player.notebook.cycle_mark(entry)
	refresh()


func _on_submitted(written: String) -> void:
	_player.notebook.add_note(written, _player.time_text())
	_input.clear()
	refresh()
