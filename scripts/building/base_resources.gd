class_name BaseResources
extends RefCounted
## Tài nguyên dùng để xây: đồ trên người cộng với mọi rương ở gần.

const STORAGE_GROUP := "storages"
const STORAGE_RANGE := 15.0


static func total_of(player: Player, item: ItemData) -> int:
	var total := 0
	for source in _sources(player):
		total += source.total_of(item)
	return total


static func can_afford(player: Player, data: BuildingData) -> bool:
	for item in data.cost:
		if total_of(player, item) < data.cost[item]:
			return false
	return true


## Trừ vật liệu, lấy trên người trước rồi tới rương. Gọi sau khi can_afford() trả về true.
static func spend(player: Player, data: BuildingData) -> void:
	for item in data.cost:
		var left := data.cost[item]
		for source in _sources(player):
			left -= source.take(item, left)


static func _sources(player: Player) -> Array[Inventory]:
	var sources: Array[Inventory] = [player.inventory]
	for storage: Node3D in player.get_tree().get_nodes_in_group(STORAGE_GROUP):
		if storage.global_position.distance_to(player.global_position) <= STORAGE_RANGE:
			sources.append(storage.get_node("Inventory"))
	return sources
