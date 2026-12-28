class_name Furniture
extends StaticBody3D
## Bàn, ghế, giường có sẵn trong nhà: không lục được, nhưng dời được bằng phím C, xem Builder.

@export var display_name := "đồ đạc"


## Còn ở chỗ cũ thì không có gì để nhớ; đã dời thì SaveGame lưu cả món.
func save_state() -> Variant:
	return null


func load_state(_state: Dictionary) -> void:
	pass
