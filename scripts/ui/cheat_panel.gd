class_name CheatPanel
extends PanelContainer
## Bảng gian lận (F1) để thử game: bấm nút hoặc gõ mã. Nội dung nằm ở Cheats.

const WIDTH := 800.0
const COLUMNS := 4

var cheats: Cheats

var _input := LineEdit.new()
var _message: Label
var _groups := VBoxContainer.new()
var _items := OptionButton.new()
var _amount := SpinBox.new()
var _zombies := OptionButton.new()
## Nút công tắc -> dòng của nó trong Cheats.list.
var _switches: Dictionary[Button, Array] = {}


func _init() -> void:
	var rows := PanelKit.frame(self)
	PanelKit.title(rows, "Mã gian lận (để thử game)")
	_input.placeholder_text = "Gõ mã rồi Enter, ví dụ: batu, ammo_762 90, goi bomber 3"
	_input.text_submitted.connect(func(text: String) -> void:
		_run(text)
		_input.clear())
	rows.add_child(_input)
	_message = PanelKit.label(rows, " ", 15, WIDTH)
	_message.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(WIDTH + 20.0, 440.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rows.add_child(scroll)
	_groups.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(_groups)
	PanelKit.label(rows, "F1 hoặc Esc: đóng. Rê chuột lên nút để xem mã. Tải lại game thì các công tắc tự tắt", 13).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func open(player: Player) -> void:
	if cheats == null:
		cheats = Cheats.new(player)
		_build()
	_message.text = " "
	_input.clear()
	_refresh()
	show()
	_input.grab_focus()


func is_typing() -> bool:
	return visible and get_viewport().gui_get_focus_owner() is LineEdit


func button_for(code: String) -> Button:
	return _groups.find_child(code, true, false)


func _build() -> void:
	var group := ""
	var grid: GridContainer
	for entry in cheats.list:
		if entry[1] != group:
			group = entry[1]
			PanelKit.heading(_groups, group)
			if group == "Đồ":
				_add_item_row()
			elif group == "Zombie và sự kiện":
				_add_zombie_row()
			grid = GridContainer.new()
			grid.columns = COLUMNS
			_groups.add_child(grid)
		var button := PanelKit.button(grid, entry[2], _run.bind(entry[0]))
		button.name = entry[0]
		button.tooltip_text = "Mã: %s" % entry[0]
		button.custom_minimum_size.x = WIDTH / COLUMNS - 6.0
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if entry[4].is_valid():
			button.toggle_mode = true
			_switches[button] = entry


func _add_item_row() -> void:
	var row := HBoxContainer.new()
	_groups.add_child(row)
	for id in Cheats.item_ids():
		_items.add_item(Cheats.item_named(id).display_name)
		_items.set_item_metadata(-1, id)
	_items.size_flags_horizontal = SIZE_EXPAND_FILL
	_items.focus_mode = FOCUS_NONE
	_items.fit_to_longest_item = false
	row.add_child(_items)
	_amount.min_value = 1
	_amount.max_value = Cheats.MAX_AMOUNT
	row.add_child(_amount)
	var button := PanelKit.button(row, "Lấy món này", func() -> void:
		_amount.apply()
		_tell(cheats.give(_items.get_selected_metadata(), int(_amount.value))))
	button.name = "TakeItem"


func _add_zombie_row() -> void:
	var row := HBoxContainer.new()
	_groups.add_child(row)
	for type in Cheats.zombie_types():
		_zombies.add_item(Cheats.ZOMBIE_NAMES[type])
		_zombies.set_item_metadata(-1, type)
	_zombies.size_flags_horizontal = SIZE_EXPAND_FILL
	_zombies.focus_mode = FOCUS_NONE
	row.add_child(_zombies)
	PanelKit.button(row, "Thả con này trước mặt", func() -> void: _tell(cheats.spawn(_zombies.get_selected_metadata())))


func _run(code: String) -> void:
	_tell(cheats.run(code))


func _tell(text: String) -> void:
	_message.text = text if text else " "
	_refresh()


func _refresh() -> void:
	for button in _switches:
		var is_on: bool = _switches[button][4].call()
		button.set_pressed_no_signal(is_on)
		button.text = "%s: %s" % [_switches[button][2], "BẬT" if is_on else "TẮT"]
