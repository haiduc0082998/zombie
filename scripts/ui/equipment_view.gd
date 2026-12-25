class_name EquipmentView
extends VBoxContainer
## Cột trang bị: hai súng chính, súng lục, dao và đồ mặc.

signal slot_pressed(slot: Equipment.Slot, button: MouseButton)
## slot = -1 khi chuột rời ô.
signal slot_hovered(slot: int)

const WIDTH := 250.0
const HEIGHT := 50.0
const ROWS: Array[Array] = [
	[Equipment.Slot.PRIMARY_1],
	[Equipment.Slot.PRIMARY_2],
	[Equipment.Slot.SIDEARM, Equipment.Slot.MELEE],
	[Equipment.Slot.HELMET, Equipment.Slot.MASK, Equipment.Slot.ARMOR],
	[Equipment.Slot.GLOVES, Equipment.Slot.PANTS, Equipment.Slot.BOOTS],
	[Equipment.Slot.SHIRT, Equipment.Slot.SLING],
	[Equipment.Slot.RIG, Equipment.Slot.BELT, Equipment.Slot.BACKPACK],
]
const PLACEHOLDERS: Dictionary[Equipment.Slot, String] = {
	Equipment.Slot.PRIMARY_1: "[1] Súng chính",
	Equipment.Slot.PRIMARY_2: "[2] Súng chính",
	Equipment.Slot.SIDEARM: "[3] Súng lục",
	Equipment.Slot.MELEE: "[4] Cận chiến",
	Equipment.Slot.HELMET: "Mũ",
	Equipment.Slot.ARMOR: "Áo giáp",
	Equipment.Slot.RIG: "Áo chiến thuật",
	Equipment.Slot.BACKPACK: "Balo",
	Equipment.Slot.MASK: "Mặt nạ",
	Equipment.Slot.GLOVES: "Găng tay",
	Equipment.Slot.PANTS: "Quần",
	Equipment.Slot.BOOTS: "Giày",
	Equipment.Slot.BELT: "Đai lưng",
	Equipment.Slot.SHIRT: "Áo",
	Equipment.Slot.SLING: "Túi đeo chéo",
}

var held: ItemData:
	set(value):
		held = value
		_refresh()

var _equipment: Equipment
var _icons: ItemIcons
var _slots: Dictionary[Equipment.Slot, ItemSlot] = {}


func _init() -> void:
	add_theme_constant_override("separation", 2)
	for row_slots in ROWS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 2)
		add_child(row)
		var slot_width := (WIDTH - 2.0 * (row_slots.size() - 1)) / row_slots.size()
		for slot: Equipment.Slot in row_slots:
			var view := ItemSlot.new(Vector2(slot_width, HEIGHT))
			view.placeholder = PLACEHOLDERS[slot]
			view.pressed.connect(func(button: MouseButton) -> void: slot_pressed.emit(slot, button))
			view.hovered.connect(func(inside: bool) -> void: slot_hovered.emit(slot if inside else -1))
			row.add_child(view)
			_slots[slot] = view


func bind(equipment: Equipment, icons: ItemIcons) -> void:
	_equipment = equipment
	_icons = icons
	equipment.changed.connect(_refresh)
	_refresh()


func slot_view(slot: Equipment.Slot) -> ItemSlot:
	return _slots[slot]


func _refresh() -> void:
	if _equipment == null:
		return
	for slot: Equipment.Slot in _slots:
		var item := _equipment.item_in(slot)
		_slots[slot].show_item(item, 1, _icons, item != null and item == held)
