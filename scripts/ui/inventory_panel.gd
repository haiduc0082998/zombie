class_name InventoryPanel
extends Control
## Bảng đồ: trang bị, túi (túi quần, áo chiến thuật, balo) và kho khi mở rương.

signal use_requested(slot: int)
signal drop_requested(slot: int)
signal unequip_requested(slot: Equipment.Slot, storage: Inventory)
signal drop_equipped_requested(slot: Equipment.Slot)
signal detach_requested(gun: WeaponData, slot: AttachmentData.Slot)
signal notified(text: String)

const HINT_BAG := "Chuột trái: dùng / trang bị / gắn / tháo   |   Chuột phải: bỏ ra   |   Tab: đóng"
const HINT_STORAGE := "Chuột trái: chuyển cả ô   |   Chuột phải: chuyển 1 món   |   Tab: đóng"

var _inventory: Inventory
var _equipment: Equipment
var _pocket_count := 0
var _storage: Inventory

@onready var _icons: ItemIcons = $Icons
@onready var _equipment_view: EquipmentView = %EquipmentView
@onready var _attachment_view: AttachmentView = %AttachmentView
@onready var _pocket_grid: InventoryGrid = %Grid
## Lưới và tiêu đề của từng món thêm ô đồ.
@onready var _gear_grids: Dictionary[Equipment.Slot, InventoryGrid] = {
	Equipment.Slot.RIG: %RigGrid,
	Equipment.Slot.BELT: %BeltGrid,
	Equipment.Slot.PANTS: %PantsGrid,
	Equipment.Slot.SLING: %SlingGrid,
	Equipment.Slot.BACKPACK: %BackpackGrid,
}
@onready var _gear_titles: Dictionary[Equipment.Slot, Label] = {
	Equipment.Slot.RIG: %RigTitle,
	Equipment.Slot.BELT: %BeltTitle,
	Equipment.Slot.PANTS: %PantsTitle,
	Equipment.Slot.SLING: %SlingTitle,
	Equipment.Slot.BACKPACK: %BackpackTitle,
}
@onready var _storage_side: Control = %StorageSide
@onready var _storage_grid: InventoryGrid = %StorageGrid
@onready var _description: Label = %Description


func bind(inventory: Inventory, equipment: Equipment) -> void:
	_inventory = inventory
	_equipment = equipment
	_pocket_count = inventory.capacity
	_equipment_view.bind(equipment, _icons)
	_equipment_view.slot_pressed.connect(_on_equipment_pressed)
	_equipment_view.slot_hovered.connect(_describe_equipment)
	_attachment_view.bind(equipment, _icons)
	_attachment_view.detach_requested.connect(detach_requested.emit)
	_attachment_view.item_hovered.connect(_describe)
	var grids: Array[InventoryGrid] = [_pocket_grid]
	grids.append_array(_gear_grids.values())
	for grid in grids:
		grid.slot_pressed.connect(_on_bag_pressed)
		grid.slot_hovered.connect(func(slot: int) -> void: _describe_slot(inventory, slot))
	_storage_grid.slot_pressed.connect(_on_storage_pressed)
	_storage_grid.slot_hovered.connect(func(slot: int) -> void: _describe_slot(_storage, slot))
	refresh_sections()


## storage = null thì chỉ mở đồ trên người.
func open(storage: Inventory = null, storage_name := "Kho") -> void:
	%StorageTitle.text = storage_name
	_storage = storage
	_storage_side.visible = storage != null
	if storage:
		_storage_grid.bind(storage, _icons, 0, storage.capacity)
	_describe(null)
	show()


func icons() -> ItemIcons:
	return _icons


func icon_for(item: ItemData) -> Texture2D:
	return _icons.icon_for(item)


func set_held(item: ItemData) -> void:
	_equipment_view.held = item
	_attachment_view.held = item


## Gọi sau khi số ô thay đổi do mặc hoặc tháo áo chiến thuật, balo.
func refresh_sections() -> void:
	_pocket_grid.bind(_inventory, _icons, 0, _pocket_count)
	var first := _pocket_count
	for slot in Equipment.CONTAINER_SLOTS:
		var count := _equipment.extra_slots_in(slot)
		_gear_grids[slot].bind(_inventory, _icons, first, count)
		_gear_titles[slot].visible = count > 0
		first += count


func _describe(item: ItemData) -> void:
	if item:
		var nutrition := item.nutrition_text()
		_description.text = "%s: %s%s" % [item.display_name, item.description, "   [%s]" % nutrition if nutrition else ""]
	else:
		_description.text = HINT_STORAGE if _storage else HINT_BAG


func _describe_slot(inventory: Inventory, slot: int) -> void:
	_describe(inventory.item_at(slot) if slot >= 0 and slot < inventory.capacity else null)


func _describe_equipment(slot: int) -> void:
	_describe(_equipment.item_in(slot) if slot >= 0 else null)


func _on_bag_pressed(slot: int, button: MouseButton) -> void:
	if _storage:
		_transfer(_inventory, _storage, slot, button)
	elif button == MOUSE_BUTTON_LEFT:
		use_requested.emit(slot)
	else:
		drop_requested.emit(slot)


func _on_equipment_pressed(slot: Equipment.Slot, button: MouseButton) -> void:
	if button == MOUSE_BUTTON_LEFT:
		unequip_requested.emit(slot, _storage)
	else:
		drop_equipped_requested.emit(slot)


func _on_storage_pressed(slot: int, button: MouseButton) -> void:
	_transfer(_storage, _inventory, slot, button)


func _transfer(from: Inventory, to: Inventory, slot: int, button: MouseButton) -> void:
	var amount := from.count_at(slot) if button == MOUSE_BUTTON_LEFT else 1
	if not from.move_to(slot, to, amount):
		notified.emit("Không còn chỗ trống")
