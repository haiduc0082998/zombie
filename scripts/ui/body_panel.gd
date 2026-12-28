class_name BodyPanel
extends PanelContainer
## Bảng Cơ thể (J): mọi chỉ số, đang bị gì, vì sao và nên làm gì. Lời giải thích lấy từ BodyReport và Diagnosis.
## Bệnh thì chỉ nêu triệu chứng; muốn biết bệnh gì phải khám, xem ExamPanel.

signal exam_requested

const REFRESH_INTERVAL := 0.25
const GOOD := Color(0.45, 0.72, 0.4)
const FAIR := Color(0.88, 0.66, 0.25)
const BAD := Color(0.85, 0.3, 0.24)
const FAIR_LEVEL := 50.0
const BAD_LEVEL := 25.0
## Theo thứ tự các hàng; câu sau nói chỉ số này lên xuống vì đâu.
const ROWS: Array[Array] = [
	["Độ no", "ăn vào thì lên, chạy thì tụt nhanh"],
	["Nước", "uống vào thì lên, chạy và nóng thì tụt nhanh"],
	["Muối khoáng", "mất theo mồ hôi, bị nước lã làm loãng"],
	["Đạm", "đồ hộp, bò khô; giúp vết thương lành"],
	["Vitamin", "nước cam, viên vitamin; nuôi đề kháng"],
	["Ấm", "áo dày, mái che, đống lửa"],
	["Mát", "bóng râm, nước uống; áo dày thì nóng"],
	["Tỉnh táo", "ngủ trên giường; thiếu ngủ thì tay run"],
	["Đề kháng", "theo giấc ngủ, đạm, vitamin, no và nước"],
]

var exam_button := Button.new()
var _stats: SurvivalStats
var _bars: Array[ProgressBar] = []
var _fills: Array[StyleBoxFlat] = []
var _advice := Label.new()
var _refresh_left := 0.0


func _init() -> void:
	visible = false
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(0.08, 0.09, 0.1, 0.97)
	frame.set_corner_radius_all(8)
	frame.set_content_margin_all(18)
	add_theme_stylebox_override("panel", frame)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 10)
	add_child(rows)
	var title := Label.new()
	title.text = "Cơ thể"
	title.add_theme_font_size_override("font_size", 24)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	rows.add_child(grid)
	for row in ROWS:
		grid.add_child(_label(row[0], 16))
		grid.add_child(_make_bar())
		var hint := _label(row[1], 13)
		hint.modulate = Color(1, 1, 1, 0.65)
		grid.add_child(hint)
	rows.add_child(HSeparator.new())
	_advice.custom_minimum_size = Vector2(620, 0)
	_advice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(_advice)
	exam_button.text = "Khám"
	exam_button.custom_minimum_size.y = 36
	exam_button.focus_mode = FOCUS_NONE
	var face := StyleBoxFlat.new()
	face.bg_color = Color(0.2, 0.24, 0.27)
	face.set_corner_radius_all(5)
	exam_button.add_theme_stylebox_override("normal", face)
	exam_button.pressed.connect(exam_requested.emit)
	rows.add_child(exam_button)
	var close := _label("J hoặc Esc: đóng", 13)
	close.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(close)


func open(stats: SurvivalStats) -> void:
	_stats = stats
	refresh()
	show()


func _process(delta: float) -> void:
	_refresh_left -= delta
	if visible and _stats and _refresh_left <= 0.0:
		_refresh_left = REFRESH_INTERVAL
		refresh()


func refresh() -> void:
	var values: Array[float] = [
		_stats.hunger, _stats.thirst, _stats.hydration.salt, _stats.nutrition.protein, _stats.nutrition.vitamins,
		_stats.warmth, BodyHeat.MAX_VALUE - _stats.temperature.heat, _stats.rest.value, _stats.immunity.level,
	]
	for i in values.size():
		_bars[i].value = values[i]
		_fills[i].bg_color = BAD if values[i] < BAD_LEVEL else FAIR if values[i] < FAIR_LEVEL else GOOD
	var lines: PackedStringArray = []
	for id in _stats.illness.symptoms():
		lines.append("•  %s: %s" % [Diagnosis.symptom_name(id), Diagnosis.hint(id)])
	for id in _stats.conditions:
		lines.append("•  %s: %s" % [BodyReport.title(id), BodyReport.advice(id)])
	_advice.text = "\n".join(lines) if lines else "Cơ thể đang ổn."


func advice_text() -> String:
	return _advice.text


func _label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	return label


func _make_bar() -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(220, 18)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_theme_font_size_override("font_size", 12)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0, 0, 0, 0.5)
	bar.add_theme_stylebox_override("background", back)
	var fill := StyleBoxFlat.new()
	bar.add_theme_stylebox_override("fill", fill)
	_bars.append(bar)
	_fills.append(fill)
	return bar
