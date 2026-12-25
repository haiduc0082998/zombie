extends StaticBody3D
## Rương chứa đồ. Sức chứa đặt ở node Inventory con. Bị phá thì đồ bên trong rơi ra sàn.

## Mỗi mục được bỏ sẵn vào rương một chồng đầy.
@export var starting_items: Array[ItemData] = []

@onready var _inventory: Inventory = $Inventory


func _ready() -> void:
	add_to_group(BaseResources.STORAGE_GROUP)
	for item in starting_items:
		_inventory.add(item.make_instance(), item.max_stack)
	$Interactable.interacted.connect(_on_interacted)
	$BuildingPiece.destroyed.connect(_spill)


func _on_interacted(by: Node3D) -> void:
	var player := by as Player
	if player:
		player.open_storage(_inventory)


func _spill() -> void:
	for slot in _inventory.capacity:
		var item := _inventory.item_at(slot)
		if item:
			var offset := Vector3(randf_range(-0.7, 0.7), 0.0, randf_range(-0.7, 0.7))
			Pickup.spawn(get_parent(), item, _inventory.count_at(slot), global_position + offset)
