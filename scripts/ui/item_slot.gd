class_name ItemSlot
extends Panel
## Một ô đồ: icon, tên, số lượng (hoặc số đạn trong băng với súng).

signal pressed(button: MouseButton)
signal hovered(inside: bool)

const SIZE := 52.0
const COLOR_EMPTY := Color(0.13, 0.12, 0.09, 0.92)
const COLOR_HOVER := Color(0.27, 0.24, 0.17, 0.95)
const COLOR_BORDER := Color(0.33, 0.3, 0.22, 1.0)
## Màu tên món theo ItemData.state_level().
const COLOR_STATES: Array[Color] = [Color.WHITE, Color(1.0, 0.82, 0.35), Color(1.0, 0.42, 0.35)]
const COLOR_HELD := Color(0.95, 0.75, 0.3, 1.0)

## Chữ mờ hiện khi ô trống.
var placeholder := ""
## Bấm vào ô trống cũng tính, để đặt đồ đang cầm xuống.
var accepts_empty := false

var _has_item := false
var _style := StyleBoxFlat.new()
var _icon := TextureRect.new()
var _title := _make_label(HORIZONTAL_ALIGNMENT_LEFT, 10)
var _count := _make_label(HORIZONTAL_ALIGNMENT_RIGHT, 12)


func _init(slot_size := Vector2(SIZE, SIZE)) -> void:
	custom_minimum_size = slot_size
	clip_contents = true
	mouse_filter = MOUSE_FILTER_PASS
	_style.bg_color = COLOR_EMPTY
	_style.border_color = COLOR_BORDER
	_style.set_border_width_all(1)
	add_theme_stylebox_override("panel", _style)

	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_icon)
	_icon.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 3)
	_icon.offset_top = 10.0
	add_child(_title)
	_title.set_anchors_and_offsets_preset(PRESET_TOP_WIDE, PRESET_MODE_MINSIZE, 3)
	add_child(_count)
	_count.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE, PRESET_MODE_MINSIZE, 3)

	gui_input.connect(_on_gui_input)
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))


func show_item(item: ItemData, count: int, icons: ItemIcons, is_held := false) -> void:
	_has_item = item != null
	_icon.texture = icons.icon_for(item) if item else null
	_title.text = item.display_name if item else placeholder
	_title.modulate = COLOR_STATES[item.state_level()] if item else Color(1, 1, 1, 0.45)
	_style.border_color = COLOR_HELD if is_held else COLOR_BORDER
	var gun := item as WeaponData
	if gun and not gun.is_melee:
		_count.text = "∞" if gun.infinite_ammo else "%d/%d" % [gun.rounds_loaded, gun.capacity()]
	else:
		_count.text = str(count) if count > 1 else ""


static func _make_label(align: HorizontalAlignment, font_size: int) -> Label:
	var label := Label.new()
	label.horizontal_alignment = align
	label.clip_text = true
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("outline_size", 3)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	return label


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and (_has_item or accepts_empty):
		if event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			pressed.emit(event.button_index)
			hovered.emit(true)


func _on_hover(inside: bool) -> void:
	_style.bg_color = COLOR_HOVER if inside else COLOR_EMPTY
	hovered.emit(inside)
