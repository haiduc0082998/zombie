class_name InventoryGrid
extends GridContainer
## Lưới ô vuông hiển thị một Inventory: icon, tên và số lượng.

signal slot_pressed(slot: int, button: MouseButton)
## slot = -1 khi chuột rời ô.
signal slot_hovered(slot: int)

const SLOT_SIZE := 62.0
const COLOR_EMPTY := Color(0.13, 0.12, 0.09, 0.92)
const COLOR_HOVER := Color(0.27, 0.24, 0.17, 0.95)
const COLOR_BORDER := Color(0.33, 0.3, 0.22, 1.0)
const COLOR_EQUIPPED := Color(0.95, 0.75, 0.3, 1.0)

var inventory: Inventory
## Món được viền vàng (súng đang cầm).
var equipped: ItemData:
	set(value):
		equipped = value
		_refresh()

var _icons: ItemIcons


func _init() -> void:
	add_theme_constant_override("h_separation", 1)
	add_theme_constant_override("v_separation", 1)


func bind(new_inventory: Inventory, icons: ItemIcons) -> void:
	if inventory == new_inventory:
		return
	if is_instance_valid(inventory):
		inventory.changed.disconnect(_refresh)
	for child in get_children():
		remove_child(child)
		child.queue_free()
	inventory = new_inventory
	_icons = icons
	for slot in inventory.capacity:
		add_child(_make_slot(slot))
	inventory.changed.connect(_refresh)
	_refresh()


func _make_slot(slot: int) -> Panel:
	var panel := Panel.new()
	panel.custom_minimum_size = Vector2(SLOT_SIZE, SLOT_SIZE)
	panel.clip_contents = true
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_EMPTY
	style.border_color = COLOR_BORDER
	style.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel", style)

	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.offset_top = 9.0
	icon.offset_left = 3.0
	icon.offset_right = -3.0
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(icon)

	panel.add_child(_make_label("Title", HORIZONTAL_ALIGNMENT_LEFT, Control.PRESET_TOP_WIDE, 10))
	panel.add_child(_make_label("Count", HORIZONTAL_ALIGNMENT_RIGHT, Control.PRESET_BOTTOM_WIDE, 12))

	panel.gui_input.connect(_on_slot_input.bind(slot))
	panel.mouse_entered.connect(_on_hover.bind(slot, style, true))
	panel.mouse_exited.connect(_on_hover.bind(slot, style, false))
	return panel


func _make_label(label_name: String, align: HorizontalAlignment, preset: Control.LayoutPreset, font_size: int) -> Label:
	var label := Label.new()
	label.name = label_name
	label.horizontal_alignment = align
	label.clip_text = true
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("outline_size", 3)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, 3)
	return label


func _refresh() -> void:
	if not is_instance_valid(inventory):
		return
	for slot in get_child_count():
		var item := inventory.item_at(slot)
		var count := inventory.count_at(slot)
		var panel: Panel = get_child(slot)
		var style: StyleBoxFlat = panel.get_theme_stylebox("panel")
		style.border_color = COLOR_EQUIPPED if item and item == equipped else COLOR_BORDER
		(panel.get_node("Icon") as TextureRect).texture = _icons.icon_for(item) if item else null
		(panel.get_node("Title") as Label).text = item.display_name if item else ""
		(panel.get_node("Count") as Label).text = str(count) if count > 1 else ""


func _on_slot_input(event: InputEvent, slot: int) -> void:
	if event is InputEventMouseButton and event.pressed and inventory.item_at(slot):
		if event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			slot_pressed.emit(slot, event.button_index)
			slot_hovered.emit(slot)


func _on_hover(slot: int, style: StyleBoxFlat, inside: bool) -> void:
	style.bg_color = COLOR_HOVER if inside else COLOR_EMPTY
	slot_hovered.emit(slot if inside else -1)
