class_name ExamPanel
extends PanelContainer
## Bảng khám cho mình (từ bảng Cơ thể) hoặc cư dân (từ bảng cộng đồng): thấy gì, đã xảy ra chuyện gì, sổ tay bệnh để đối chiếu
## và thuốc trong túi. Người chơi tự kết luận; game không nói đúng sai cho tới khi khỏi.

const REFRESH_INTERVAL := 0.5
const MEDICINES: Array[ItemData] = [
	preload("res://resources/items/antiseptic.tres"), preload("res://resources/items/antibiotics.tres"),
	preload("res://resources/items/cold_medicine.tres"), preload("res://resources/items/painkillers.tres"),
	preload("res://resources/items/rehydration_salts.tres"), preload("res://resources/items/bandage.tres"),
	preload("res://resources/items/medkit.tres"),
]
const THERMOMETER: ItemData = preload("res://resources/items/thermometer.tres")
const ASK := "Đối chiếu dấu hiệu rồi chọn điều bạn nghĩ đúng. Khỏi bệnh mới biết đúng hay sai."

var _player: Player
## Null là khám chính mình.
var _patient: Survivor
var _is_for_member := false
var _title := Label.new()
var _findings := Label.new()
var _notes := Label.new()
var _handbook := Label.new()
var _message := Label.new()
var _causes: Dictionary[StringName, Button] = {}
var _medicines: Array[Button] = []
var _refresh_left := 0.0


func _init() -> void:
	visible = false
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(0.08, 0.09, 0.1, 0.97)
	frame.set_corner_radius_all(8)
	frame.set_content_margin_all(16)
	add_theme_stylebox_override("panel", frame)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 7)
	add_child(rows)
	_title.add_theme_font_size_override("font_size", 22)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(_title)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 24)
	rows.add_child(columns)
	_add_column(columns, "Khám thấy", _findings, 400)
	_add_column(columns, "Nhớ lại", _notes, 380)
	rows.add_child(HSeparator.new())
	rows.add_child(_heading("Bạn nghĩ là bệnh gì?"))
	var causes := _add_grid(rows, 3)
	for id: StringName in Diagnosis.CAUSES:
		_causes[id] = _add_button(causes, Diagnosis.cause_name(id), conclude.bind(id))
		_causes[id].toggle_mode = true
	_setup_text(_handbook, 804)
	_handbook.custom_minimum_size.y = 66
	rows.add_child(_handbook)
	rows.add_child(HSeparator.new())
	rows.add_child(_heading("Dùng đồ trong túi"))
	var medicines := _add_grid(rows, 4)
	for i in MEDICINES.size():
		_medicines.append(_add_button(medicines, MEDICINES[i].display_name, use_medicine.bind(MEDICINES[i])))
	_setup_text(_message, 804)
	_message.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	rows.add_child(_message)
	var close := Label.new()
	close.text = "Esc: đóng"
	close.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	close.add_theme_font_size_override("font_size", 13)
	rows.add_child(close)


func open(player: Player, patient: Survivor = null) -> void:
	_player = player
	_patient = patient
	_is_for_member = patient != null
	_message.text = ""
	refresh()
	show()


func _process(delta: float) -> void:
	_refresh_left -= delta
	if visible and _refresh_left <= 0.0:
		_refresh_left = REFRESH_INTERVAL
		refresh()


func refresh() -> void:
	if _is_lost():
		_title.text = "Không còn khám được"
		for button: Button in _causes.values() + _medicines:
			button.disabled = true
		return
	var illness := _illness()
	var stats := _player.stats
	_title.text = "Khám %s" % (_patient.display_name if _is_for_member else "cho mình")
	var has_thermometer := _player.inventory.total_of(THERMOMETER) > 0
	var found := (Examination.findings(illness, _patient.temperature, Survivor.SHIVERING, false, has_thermometer) if _is_for_member
			else Examination.findings(illness, stats.temperature, stats.shiver_threshold, stats.is_bleeding(), has_thermometer))
	_findings.text = "\n".join(found.map(func(entry: Array) -> String: return "%s: %s" % entry))
	if not has_thermometer:
		_findings.text += "\n(có nhiệt kế trong túi thì đo được số độ)"
	var notes := illness.notes()
	_notes.text = "\n".join(notes) if notes else "Không có gì đáng nhớ"
	for id: StringName in _causes:
		_causes[id].disabled = false
		_causes[id].set_pressed_no_signal(id == illness.conclusion)
	_handbook.text = Diagnosis.handbook(illness.conclusion) if illness.conclusion else ASK
	for i in MEDICINES.size():
		var count := _player.inventory.total_of(MEDICINES[i])
		_medicines[i].text = "%s (%d)" % [MEDICINES[i].display_name, count]
		_medicines[i].disabled = count == 0


## Chọn lại lần nữa thì bỏ chọn.
func conclude(id: StringName) -> void:
	if not _is_lost():
		_illness().conclusion = &"" if _illness().conclusion == id else id
	refresh()


func use_medicine(item: ItemData) -> void:
	if _is_lost() or _player.inventory.total_of(item) == 0:
		refresh()
		return
	if not _player.is_dose_accepted(item, _illness()):
		_message.text = Player.OVERDOSE_WARNING % item.display_name.to_lower()
		return
	var is_used := false
	if _is_for_member:
		is_used = _patient.take_medicine(item)
		if is_used:
			_player.inventory.take(item, 1)
	else:
		is_used = _player.eat_from(_slot_of(item))
	_message.text = "Đã dùng %s. Theo dõi xem có đỡ không" % item.display_name.to_lower() if is_used else "Lúc này %s không giúp được gì" % item.display_name.to_lower()
	refresh()


func cause_button(id: StringName) -> Button:
	return _causes[id]


func text() -> String:
	return "\n".join([_title.text, _findings.text, _notes.text, _handbook.text, _message.text])


# Người đang khám có thể chết hoặc bỏ đi giữa chừng.
func _is_lost() -> bool:
	return _is_for_member and (not is_instance_valid(_patient) or _patient.is_dead or _patient.is_queued_for_deletion())


func _illness() -> Illness:
	return _patient.illness if _is_for_member else _player.stats.illness


func _slot_of(item: ItemData) -> int:
	for slot in _player.inventory.capacity:
		if _player.inventory.item_at(slot) == item:
			return slot
	return -1


func _add_column(parent: Node, title: String, body: Label, width: float) -> void:
	var column := VBoxContainer.new()
	parent.add_child(column)
	column.add_child(_heading(title))
	_setup_text(body, width)
	column.add_child(body)


func _setup_text(label: Label, width: float) -> void:
	label.custom_minimum_size.x = width
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 15)


func _heading(title: String) -> Label:
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", Color(0.62, 0.8, 0.88))
	return label


func _add_grid(parent: Node, columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	parent.add_child(grid)
	return grid


func _add_button(parent: Node, title: String, on_press: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size.y = 34
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = FOCUS_NONE
	for entry: Array in [["normal", Color(0.2, 0.24, 0.27)], ["pressed", Color(0.24, 0.45, 0.52)]]:
		var face := StyleBoxFlat.new()
		face.bg_color = entry[1]
		face.set_corner_radius_all(5)
		button.add_theme_stylebox_override(entry[0], face)
	button.pressed.connect(on_press)
	parent.add_child(button)
	return button
