extends StaticBody3D
## Bàn chế tạo: nhấn E để mở lưới 3 x 3, xem CraftingPanel.


func _ready() -> void:
	$Interactable.interacted.connect(_on_interacted)


func _on_interacted(by: Node3D) -> void:
	if by is Player:
		(by as Player).open_crafting()
