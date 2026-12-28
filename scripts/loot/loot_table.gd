class_name LootTable
extends Resource
## Đồ có thể tìm thấy ở một loại địa điểm.

@export var entries: Array[LootEntry] = []
@export var min_rolls := 1
@export var max_rolls := 3
## Khả năng thùng trống không.
@export_range(0.0, 1.0) var empty_chance := 0.15


func fill(inventory: Inventory) -> void:
	if randf() < empty_chance:
		return
	var weights := PackedFloat32Array()
	for entry in entries:
		weights.append(entry.weight)
	var random := RandomNumberGenerator.new()
	random.randomize()
	for i in random.randi_range(min_rolls, max_rolls):
		var entry := entries[random.rand_weighted(weights)]
		var item := entry.item.make_instance()
		if item is WeaponData:
			item.set_found_rounds(random.randi_range(0, item.magazine_size))
		item.wear_as_found(random, ItemAging.hours_now())
		inventory.add(item, random.randi_range(entry.min_count, entry.max_count))
