class_name Community
extends RefCounted
## Các phép tính chung về cộng đồng: thành viên, giường, kho lương.

const MEMBERS := "community_members"
const BEDS := "beds"
const STORAGE_RANGE := 25.0


static func members(tree: SceneTree) -> Array[Survivor]:
	var result: Array[Survivor] = []
	result.assign(tree.get_nodes_in_group(MEMBERS))
	return result


## Trả về null nếu không còn giường trống.
static func free_bed(tree: SceneTree) -> Node3D:
	var taken := members(tree).map(func(member: Survivor) -> Node3D: return member.bed)
	for bed: Node3D in tree.get_nodes_in_group(BEDS):
		if not bed.is_queued_for_deletion() and not taken.has(bed):
			return bed
	return null


static func fence_count(tree: SceneTree) -> int:
	return tree.get_nodes_in_group(BuildingPiece.GROUP).filter(func(piece: BuildingPiece) -> bool:
			return piece.data != null and piece.data.id == &"fence").size()


## Rương gần nhất quanh một điểm; null nếu không có.
static func nearest_storage(near: Node3D) -> Inventory:
	var best: Node3D = null
	for storage: Node3D in near.get_tree().get_nodes_in_group(BaseResources.STORAGE_GROUP):
		var distance := storage.global_position.distance_to(near.global_position)
		if distance <= STORAGE_RANGE and (best == null or distance < best.global_position.distance_to(near.global_position)):
			best = storage
	return best.get_node("Inventory") if best else null


## Lấy một món ăn được ra khỏi túi. Trả về null nếu không có.
static func take_food(inventory: Inventory) -> ItemData:
	if inventory == null:
		return null
	for slot in inventory.capacity:
		var item := inventory.item_at(slot)
		# Không ai ăn đồ đã hỏng.
		if item and item.hunger_restore > 0.0 and item.state_level() < 2:
			if not item.is_infinite:
				inventory.remove_at(slot)
			return item
	return null


static func food_count(inventory: Inventory) -> int:
	var total := 0
	for slot in inventory.capacity:
		if inventory.item_at(slot) and inventory.item_at(slot).hunger_restore > 0.0 and inventory.item_at(slot).state_level() < 2:
			total += inventory.count_at(slot)
	return total
