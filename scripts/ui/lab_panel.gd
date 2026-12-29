class_name LabPanel
extends PanelContainer
## Bảng của bàn thí nghiệm: chọn mẫu trong túi, chọn dụng cụ, xem số đo cạnh mẫu cùng loại đo trước đó.
## Đo không làm mất mẫu, chỉ tốn giấy thử. Mọi số đo tự chép vào LabNotebook.

const MAX_SAMPLES := 8
const HINT := "Lấy nước, thức ăn trong túi; muốn lấy đất thì ra ngoài trời, mở túi và nhấn vào một chai rỗng.\nMuốn biết một cách xử lý có tác dụng gì: đo trước, xử lý chai nước, rồi đo lại."

var _player: Player
var _sample: ItemData
var _samples := VBoxContainer.new()
var _view := MicroscopeView.new()
var _tools: Dictionary[StringName, Button] = {}
var _name: Label
var _results := GridContainer.new()
var _message: Label


func _init() -> void:
	var rows := PanelKit.frame(self)
	PanelKit.title(rows, "Bàn thí nghiệm")
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 18)
	rows.add_child(columns)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 230
	columns.add_child(left)
	PanelKit.heading(left, "Mẫu trong túi")
	left.add_child(_samples)
	var middle := VBoxContainer.new()
	middle.custom_minimum_size.x = 210
	columns.add_child(middle)
	PanelKit.heading(middle, "Dụng cụ")
	middle.add_child(_view)
	for id: StringName in LabTools.LIST:
		_tools[id] = PanelKit.button(middle, LabTools.LIST[id][0], measure.bind(id), 30.0)
		_tools[id].tooltip_text = LabTools.LIST[id][5]
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 440
	columns.add_child(right)
	_name = PanelKit.heading(right, "")
	_name.custom_minimum_size.x = 440
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_results.columns = 4
	_results.add_theme_constant_override("h_separation", 16)
	_results.add_theme_constant_override("v_separation", 6)
	right.add_child(_results)
	_message = PanelKit.label(rows, "", 15, 900)
	_message.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	PanelKit.label(rows, HINT, 14, 900).modulate.a = 0.75
	PanelKit.button(rows, "Mở sổ tay (L)", func() -> void: _player.open_notebook())
	PanelKit.label(rows, "Esc: đóng", 13).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func open(player: Player) -> void:
	_player = player
	_sample = null
	_message.text = ""
	refresh()
	show()


func samples() -> Array[ItemData]:
	var result: Array[ItemData] = []
	for slot in _player.inventory.capacity:
		var item := _player.inventory.item_at(slot)
		if item and not item.sample().is_empty() and not result.has(item) and result.size() < MAX_SAMPLES:
			result.append(item)
	return result


func choose(item: ItemData) -> void:
	_sample = item
	_message.text = ""
	refresh()


func measure(tool_id: StringName) -> void:
	if _sample == null or not samples().has(_sample) or not LabTools.fits(tool_id, _sample):
		return
	if tool_id == &"strip" and _player.inventory.take(_strips(), 1) == 0:
		_message.text = "Hết giấy thử. Tìm ở tủ thuốc, trường học hoặc trạm buôn"
		return
	var value := LabTools.measure(tool_id, _sample)
	_player.notebook.record(_sample, tool_id, value, _player.time_text())
	Sfx.play(_player, "equip", -8.0)
	_message.text = "%s: %s. Đã chép vào sổ tay" % [LabTools.LIST[tool_id][2], LabTools.text(tool_id, value)]
	refresh()


func text() -> String:
	var parts: PackedStringArray = [_name.text, _message.text]
	for cell: Label in _results.get_children():
		parts.append(cell.text)
	return "\n".join(parts)


func tool_button(id: StringName) -> Button:
	return _tools[id]


func refresh() -> void:
	var list := samples()
	if not list.has(_sample):
		_sample = list[0] if list else null
	PanelKit.clear(_samples)
	for item in list:
		var state := item.state_text()
		var button := PanelKit.button(_samples, item.display_name + ("\n" + state if state else ""), choose.bind(item))
		button.add_theme_font_size_override("font_size", 13)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.toggle_mode = true
		button.button_pressed = item == _sample
	if list.is_empty():
		PanelKit.label(_samples, "Chưa có mẫu nào", 14)
	var strips := _player.inventory.total_of(_strips())
	for id in _tools:
		_tools[id].disabled = not LabTools.fits(id, _sample)
	_tools[&"strip"].text = "Giấy thử (còn %d)" % strips
	_show_results()


func _show_results() -> void:
	PanelKit.clear(_results)
	if _sample == null:
		_name.text = "Đặt mẫu lên bàn"
		_view.show_sample(-1, 0.0)
		return
	var entry := _player.notebook.find_sample(_sample)
	var before := _player.notebook.previous_of(entry, _sample.id)
	_name.text = _sample.display_name + (": " + _sample.state_text().to_lower() if _sample.state_text() else "")
	var values: Dictionary = entry.get("values", {})
	_view.show_sample(roundi(values[&"microscope"]) if values.has(&"microscope") else -1, _sample.sample().get("turbidity", 0.0) / 100.0)
	for heading: String in ["", "Mẫu này", "Mẫu trước", "Thay đổi"]:
		PanelKit.label(_results, heading, 14).modulate.a = 0.7
	for id: StringName in LabTools.LIST:
		if not LabTools.fits(id, _sample):
			continue
		var old: Dictionary = before.get("values", {})
		PanelKit.label(_results, LabTools.LIST[id][2])
		PanelKit.label(_results, LabTools.text(id, values[id]) if values.has(id) else "chưa đo")
		PanelKit.label(_results, LabTools.text(id, old[id]) if old.has(id) else "-")
		PanelKit.label(_results, LabTools.change_text(id, old[id], values[id]) if old.has(id) and values.has(id) else "-")
	if before:
		PanelKit.label(_results, "")
		PanelKit.label(_results, "")
		PanelKit.label(_results, (before["state"] as String).to_lower(), 12, 120).modulate.a = 0.7


static func _strips() -> ItemData:
	return load("res://resources/items/test_strips.tres")
