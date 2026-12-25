extends StaticBody3D
## Tủ, kệ, xe hỏng... lục được. Đồ bên trong được quyết định lúc mở lần đầu.

@export var display_name := "Tủ"
@export var table: LootTable

var is_searched := false

@onready var _inventory: Inventory = $Inventory


func _ready() -> void:
	$Interactable.prompt = "Lục " + display_name
	$Interactable.interacted.connect(_on_interacted)


func _on_interacted(by: Node3D) -> void:
	var player := by as Player
	if player == null:
		return
	if not is_searched:
		is_searched = true
		if table:
			table.fill(_inventory)
	player.open_storage(_inventory, display_name[0].to_upper() + display_name.substr(1) + (" (trống)" if _inventory.is_empty() else ""))
	$Interactable.prompt = "Mở %s (đã lục)" % display_name
