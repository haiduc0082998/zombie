extends StaticBody3D
## Rương chứa đồ. Sức chứa đặt ở node Inventory con. Bị phá thì đồ bên trong rơi ra sàn.

## Mỗi mục được bỏ sẵn vào rương một chồng đầy.
@export var starting_items: Array[ItemData] = []
@export var opening_data: OpeningData

var _opening: Opening

@onready var _inventory: Inventory = $Inventory


func _ready() -> void:
	add_to_group(BaseResources.STORAGE_GROUP)
	for item in starting_items:
		_inventory.add(item.make_instance(), item.max_stack)
	$Interactable.interacted.connect(_on_interacted)
	$BuildingPiece.destroyed.connect(_spill)


func save_state() -> Variant:
	return {"items": _inventory.pack()}


func load_state(state: Dictionary) -> void:
	_inventory.unpack(state["items"])


func _on_interacted(by: Node3D) -> void:
	var player := by as Player
	if player == null:
		return
	if _opening == null:
		_opening = Opening.attach($Mesh, opening_data)
	_opening.swing(true)
	Sfx.play_at(self, "container", global_position + Vector3.UP * 0.5)
	player.open_storage(_inventory, "Kho", _opening.swing.bind(false))


func _spill() -> void:
	for slot in _inventory.capacity:
		var item := _inventory.item_at(slot)
		if item:
			var offset := Vector3(randf_range(-0.7, 0.7), 0.0, randf_range(-0.7, 0.7))
			Pickup.spawn(get_parent(), item, _inventory.count_at(slot), global_position + offset)
