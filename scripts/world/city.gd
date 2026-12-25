class_name City
extends Node3D
## Thành phố. Phần tĩnh do tools/build_city.gd dựng sẵn thành từng ô (xem ChunkStreamer);
## script này giữ dữ liệu cho bản đồ nhỏ và chọn cửa bị kẹt.

const GROUP := "city"

## Tỉ lệ cửa bị kẹt.
@export_range(0.0, 1.0) var jammed_ratio := 0.3

## Hình chữ nhật (x, z) của các tòa nhà.
@export var footprints: Array[Rect2] = []


func _ready() -> void:
	add_to_group(GROUP)
	var chunks := get_node_or_null("Chunks") as ChunkStreamer
	if chunks:
		chunks.chunk_created.connect(_jam_doors)
		chunks.start()


# Chọn theo vị trí nên lần chơi nào cũng là những cửa đó.
func _jam_doors(chunk: Node3D) -> void:
	var random := RandomNumberGenerator.new()
	for door: Node3D in get_tree().get_nodes_in_group("doors"):
		if not chunk.is_ancestor_of(door):
			continue
		random.seed = hash(Vector3i(door.global_position.round()))
		if door.get("can_jam") and random.randf() < jammed_ratio:
			door.set("is_jammed", true)
