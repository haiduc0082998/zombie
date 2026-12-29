class_name LabBench
extends StaticBody3D
## Bàn thí nghiệm: nhấn E để soi và đo mẫu trong túi, xem LabPanel.

const GROUP := "lab_benches"


func _ready() -> void:
	add_to_group(GROUP)
	$Interactable.interacted.connect(func(by: Node3D) -> void:
		if by is Player:
			(by as Player).open_lab())
