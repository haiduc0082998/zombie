class_name WaterPanel
extends PanelContainer
## Bảng xử lý một chai nước tự lấy: xem nước ra sao, chọn đun, lọc, khử trùng, uống hay đổ. Mở bằng cách nhấn vào chai trong túi.

const FILTER: ItemData = preload("res://resources/items/water_filter.tres")
const TABLET: ItemData = preload("res://resources/items/water_tablets.tres")
const LESSON := "Vi khuẩn không nhìn thấy được: nước trong chưa chắc đã sạch.\nĐể yên vài giờ thì cặn lắng. Lọc bớt đục, bớt hóa chất, sót vi khuẩn. Đun diệt hết vi khuẩn, không bớt hóa chất. Viên khử trùng kém tác dụng khi nước còn đục."

var _player: Player
var _slot := -1
var _title := Label.new()
var _state := Label.new()
var _message := Label.new()
var _buttons: Dictionary[StringName, Button] = {}


func _init() -> void:
	visible = false
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(0.08, 0.09, 0.1, 0.97)
	frame.set_corner_radius_all(8)
	frame.set_content_margin_all(18)
	add_theme_stylebox_override("panel", frame)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	add_child(rows)
	_title.add_theme_font_size_override("font_size", 22)
	rows.add_child(_title)
	_state.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	rows.add_child(_state)
	var lesson := Label.new()
	lesson.text = LESSON
	lesson.custom_minimum_size.x = 560
	lesson.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lesson.add_theme_font_size_override("font_size", 14)
	rows.add_child(lesson)
	var face := StyleBoxFlat.new()
	face.bg_color = Color(0.2, 0.24, 0.27)
	face.set_corner_radius_all(5)
	for entry: Array in [[&"filter", filter], [&"boil", boil], [&"disinfect", disinfect], [&"drink", drink], [&"pour", pour]]:
		var button := Button.new()
		button.custom_minimum_size.y = 38
		button.focus_mode = FOCUS_NONE
		button.add_theme_stylebox_override("normal", face)
		button.pressed.connect(entry[1])
		rows.add_child(button)
		_buttons[entry[0]] = button
	rows.add_child(_message)
	var close := Label.new()
	close.text = "Esc: đóng"
	close.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	close.add_theme_font_size_override("font_size", 13)
	rows.add_child(close)


func open(player: Player, slot: int) -> void:
	_player = player
	_slot = slot
	_message.text = ""
	refresh()
	show()


func button(id: StringName) -> Button:
	return _buttons[id]


func water() -> WaterData:
	return _player.inventory.item_at(_slot) as WaterData if _slot >= 0 and _slot < _player.inventory.capacity else null


func refresh() -> void:
	var item := water()
	if item == null:
		_state.text = "Hết nước"
		for each: Button in _buttons.values():
			each.disabled = true
		return
	var count := _player.inventory.count_at(_slot)
	_title.text = "%s x%d" % [item.display_name, count]
	_state.text = item.state_text()
	var filters := _player.inventory.total_of(FILTER)
	var tablets := _player.inventory.total_of(TABLET)
	var fire := Campfire.near(_player)
	var cost := Campfire.BOIL_SECONDS * count
	_set_button(&"filter", "Lọc cả %d chai (lõi lọc: %d/%d)" % [count, filters, count], filters >= count)
	_set_button(&"boil", "Đun cả %d chai (%s)" % [count, "cần đứng cạnh đống lửa đang cháy" if fire == null
			else "tốn %d giây lửa, lửa còn %d" % [cost, floori(fire.fuel_seconds)]], fire != null and fire.fuel_seconds > cost)
	_set_button(&"disinfect", "Bỏ viên khử trùng (có %d/%d)" % [tablets, count], tablets >= count)
	_set_button(&"drink", "Uống một chai", true)
	_set_button(&"pour", "Đổ đi, giữ vỏ chai", true)


func filter() -> void:
	_treat(func(item: WaterData, count: int) -> void:
		_player.inventory.take(FILTER, count)
		item.filter(), "Đã lọc: nước trong hơn hẳn. Vi khuẩn chỉ bớt một phần")


func boil() -> void:
	var fire := Campfire.near(_player)
	if fire == null:
		return
	_treat(func(item: WaterData, count: int) -> void:
		fire.pass_time(Campfire.BOIL_SECONDS * count)
		item.boil(), "Đã đun sôi: hết vi khuẩn. Cặn và hóa chất thì vẫn còn")


func disinfect() -> void:
	var was_murky := water().turbidity >= WaterData.MURKY
	_treat(func(item: WaterData, count: int) -> void:
		_player.inventory.take(TABLET, count)
		item.disinfect(), "Nước đục quá, viên khử trùng chỉ diệt được một nửa. Lần sau lọc trước" if was_murky
				else "Đã khử trùng, nước có mùi thuốc nhẹ")


func drink() -> void:
	_message.text = ""
	if not _player.eat_from(_slot):
		_message.text = "Bạn chưa khát"
	refresh()


func pour() -> void:
	var count := _player.inventory.count_at(_slot)
	var leftover := water().leftover
	_player.inventory.remove_at(_slot, count)
	_player.give(leftover, count)
	refresh()


# `treat` tiêu tốn vật liệu rồi đổi tính chất của cả chồng; túi tự giữ bản sao riêng nên sửa thẳng được.
func _treat(treat: Callable, message: String) -> void:
	var item := water()
	treat.call(item, _player.inventory.count_at(_slot))
	_player.inventory.changed.emit()
	Sfx.play(_player, "equip")
	_message.text = message
	refresh()


func _set_button(id: StringName, text: String, is_enabled: bool) -> void:
	_buttons[id].text = text
	_buttons[id].disabled = not is_enabled
