class_name InventoryPanel
extends Control
## Bảng đồ: trang bị, túi (túi quần, áo chiến thuật, balo) và kho khi mở rương.

signal use_requested(slot: int)
signal drop_requested(slot: int)
signal unequip_requested(slot: Equipment.Slot, storage: Inventory)
signal drop_equipped_requested(slot: Equipment.Slot)
signal notified(text: String)

const HINT_BAG := "Chuột trái: dùng / trang bị / tháo   |   Chuột phải: bỏ ra   |   Tab: đóng"
const HINT_STORAGE := "Chuột trái: chuyển cả ô   |   Chuột phải: chuyển 1 món   |   Tab: đóng"

var _inventory: Inventory
var _equipment: Equipment
var _pocket_count := 0
var _storage: Inventory

@onready var _icons: ItemIcons = $Icons
@onready var _equipment_view: EquipmentView = %EquipmentView
@onready var _pocket_grid: InventoryGrid = %Grid
@onready var _rig_grid: InventoryGrid = %RigGrid
@onready var _backpack_grid: InventoryGrid = %BackpackGrid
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
	for grid: InventoryGrid in [_pocket_grid, _rig_grid, _backpack_grid]:
		grid.slot_pressed.connect(_on_bag_pressed)
		grid.slot_hovered.connect(func(slot: int) -> void: _describe_slot(inventory, slot))
	_storage_grid.slot_pressed.connect(_on_storage_pressed)
	_storage_grid.slot_hovered.connect(func(slot: int) -> void: _describe_slot(_storage, slot))
	refresh_sections()


## storage = null thì chỉ mở đồ trên người.
func open(storage: Inventory = null) -> void:
	_storage = storage
	_storage_side.visible = storage != null
	if storage:
		_storage_grid.bind(storage, _icons, 0, storage.capacity)
	_describe(null)
	show()


func set_held(item: ItemData) -> void:
	_equipment_view.held = item


## Gọi sau khi số ô thay đổi do mặc hoặc tháo áo chiến thuật, balo.
func refresh_sections() -> void:
	var rig := _equipment.extra_slots_in(Equipment.Slot.RIG)
	var backpack := _equipment.extra_slots_in(Equipment.Slot.BACKPACK)
	_pocket_grid.bind(_inventory, _icons, 0, _pocket_count)
	_rig_grid.bind(_inventory, _icons, _pocket_count, rig)
	_backpack_grid.bind(_inventory, _icons, _pocket_count + rig, backpack)
	%RigTitle.visible = rig > 0
	%BackpackTitle.visible = backpack > 0


func _describe(item: ItemData) -> void:
	if item:
		_description.text = "%s: %s" % [item.display_name, item.description]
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
