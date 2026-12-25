class_name InventoryPanel
extends Control
## Bảng túi đồ, có thêm lưới kho bên cạnh khi mở rương.

signal use_requested(slot: int)
signal drop_requested(slot: int)
signal notified(text: String)

const HINT_BAG := "Chuột trái: dùng / cầm súng   |   Chuột phải: bỏ ra   |   Tab: đóng"
const HINT_STORAGE := "Chuột trái: chuyển cả ô   |   Chuột phải: chuyển 1 món   |   Tab: đóng"

var _storage: Inventory

@onready var _icons: ItemIcons = $Icons
@onready var _bag_grid: InventoryGrid = %Grid
@onready var _storage_side: Control = %StorageSide
@onready var _storage_grid: InventoryGrid = %StorageGrid
@onready var _description: Label = %Description


func bind(inventory: Inventory) -> void:
	_bag_grid.bind(inventory, _icons)
	_bag_grid.slot_pressed.connect(_on_bag_pressed)
	_bag_grid.slot_hovered.connect(_describe.bind(_bag_grid))
	_storage_grid.slot_pressed.connect(_on_storage_pressed)
	_storage_grid.slot_hovered.connect(_describe.bind(_storage_grid))


## storage = null thì chỉ mở túi.
func open(storage: Inventory = null) -> void:
	_storage = storage
	_storage_side.visible = storage != null
	if storage:
		_storage_grid.bind(storage, _icons)
	_describe(-1, _bag_grid)
	show()


func set_equipped(item: ItemData) -> void:
	_bag_grid.equipped = item


func _describe(slot: int, grid: InventoryGrid) -> void:
	var item := grid.inventory.item_at(slot) if slot >= 0 else null
	if item:
		_description.text = "%s: %s" % [item.display_name, item.description]
	else:
		_description.text = HINT_STORAGE if _storage else HINT_BAG


func _on_bag_pressed(slot: int, button: MouseButton) -> void:
	if _storage:
		_transfer(_bag_grid.inventory, _storage, slot, button)
	elif button == MOUSE_BUTTON_LEFT:
		use_requested.emit(slot)
	else:
		drop_requested.emit(slot)


func _on_storage_pressed(slot: int, button: MouseButton) -> void:
	_transfer(_storage, _bag_grid.inventory, slot, button)


func _transfer(from: Inventory, to: Inventory, slot: int, button: MouseButton) -> void:
	var amount := from.count_at(slot) if button == MOUSE_BUTTON_LEFT else 1
	if not from.move_to(slot, to, amount):
		notified.emit("Không còn chỗ trống")
