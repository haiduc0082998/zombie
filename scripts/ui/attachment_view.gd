class_name AttachmentView
extends VBoxContainer
## Hàng bốn ô phụ kiện của khẩu súng đang cầm (hoặc khẩu đầu tiên đang mang). Bấm để tháo.

signal detach_requested(gun: WeaponData, slot: AttachmentData.Slot)
## null khi chuột rời ô.
signal item_hovered(item: ItemData)

var held: ItemData:
	set(value):
		held = value
		_refresh()

var _equipment: Equipment
var _icons: ItemIcons
var _gun: WeaponData
var _title := Label.new()
var _slots: Dictionary[AttachmentData.Slot, ItemSlot] = {}


func _init() -> void:
	add_theme_constant_override("separation", 2)
	_title.add_theme_font_size_override("font_size", 13)
	_title.clip_text = true
	add_child(_title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	add_child(row)
	var width := (EquipmentView.WIDTH - 6.0) / AttachmentData.SLOT_NAMES.size()
	for slot in AttachmentData.SLOT_NAMES:
		var view := ItemSlot.new(Vector2(width, 44.0))
		view.pressed.connect(func(_button: MouseButton) -> void: detach_requested.emit(_gun, slot))
		view.hovered.connect(func(inside: bool) -> void: item_hovered.emit(item_in(slot) if inside else null))
		row.add_child(view)
		_slots[slot] = view


func bind(equipment: Equipment, icons: ItemIcons) -> void:
	_equipment = equipment
	_icons = icons
	equipment.changed.connect(_refresh)
	_refresh()


func slot_view(slot: AttachmentData.Slot) -> ItemSlot:
	return _slots[slot]


func item_in(slot: AttachmentData.Slot) -> AttachmentData:
	return _gun.attachments.get(slot) if _gun else null


func _refresh() -> void:
	if _equipment == null:
		return
	var guns := _equipment.guns(held)
	_gun = guns[0] if guns else null
	visible = _gun != null
	if _gun == null:
		return
	_title.text = "Phụ kiện: " + _gun.display_name
	for slot in _slots:
		var is_accepted := _gun.accepts & (1 << slot) != 0
		_slots[slot].placeholder = AttachmentData.SLOT_NAMES[slot] if is_accepted else "—"
		_slots[slot].show_item(item_in(slot), 1, _icons)
