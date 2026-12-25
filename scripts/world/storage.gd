extends StaticBody3D
## Rương chứa đồ. Sức chứa đặt ở node Inventory con.

## Mỗi mục được bỏ sẵn vào rương một chồng đầy.
@export var starting_items: Array[ItemData] = []

@onready var _inventory: Inventory = $Inventory


func _ready() -> void:
	for item in starting_items:
		_inventory.add(item.make_instance(), item.max_stack)
	$Interactable.interacted.connect(_on_interacted)


func _on_interacted(by: Node3D) -> void:
	var player := by as Player
	if player:
		player.open_storage(_inventory)
