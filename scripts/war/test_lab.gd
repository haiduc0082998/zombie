class_name TestLab
extends Node3D
## Tầng thử nghiệm dưới hầm trú ẩn: phòng khử độc có bàn chế tạo và mặt nạ, dãy phòng thí nghiệm ngập khí độc,
## rồi khoang chứa Thể đột biến. MilitaryBase đặt nó và nối thang máy; hình do tools/build_base.gd dựng.

const BOSS := "res://scenes/zombies/lab_mutant.tscn"
## Để sẵn cạnh bàn chế tạo trong lần đầu xuống: [node đánh dấu, món, số lượng].
const SUPPLIES: Array[Array] = [["Mask", "mask", 1], ["Wood", "wood", 10], ["Scrap", "scrap", 15], ["Bandage", "bandage", 3]]

var is_player_inside := false
var was_entered := false


func _ready() -> void:
	close()


## Mô hình boss nặng nên nạp trước ở luồng phụ, gọi khi người chơi mới vào hầm phía trên.
func prepare() -> void:
	if not was_entered:
		ResourceLoader.load_threaded_request(BOSS)


func open() -> void:
	is_player_inside = true
	_set_active(true)
	if was_entered:
		return
	was_entered = true
	for entry in SUPPLIES:
		Pickup.spawn(self, Recipes.item_of(entry[1]), entry[2], (get_node("Supplies/" + entry[0]) as Node3D).global_position)
	for marker: Node3D in $Spawns.get_children():
		add_zombie("res://scenes/zombies/%s.tscn" % ("runner" if marker.name.begins_with("Runner") else "zombie"), marker.transform)
	add_zombie(BOSS, ($BossSpawn as Node3D).transform)
	var player: Player = get_tree().get_first_node_in_group("player")
	if player:
		player.notified.emit("Phía trước ngập khí độc! Lấy mặt nạ trên bàn rồi đeo vào.")


func close() -> void:
	is_player_inside = false
	_set_active(false)


func add_zombie(scene: String, at: Transform3D) -> Zombie:
	var zombie: Zombie = (load(scene) as PackedScene).instantiate()
	zombie.transform = at
	add_child(zombie)
	return zombie


func zombies() -> Array[Zombie]:
	var result: Array[Zombie] = []
	for child in get_children():
		if child is Zombie and (child as Zombie).state != Zombie.State.DEAD and not child.is_queued_for_deletion():
			result.append(child)
	return result


## null nếu đã bị hạ hoặc chưa ai xuống đây.
func boss() -> LabMutant:
	for zombie in zombies():
		if zombie is LabMutant:
			return zombie
	return null


func _set_active(is_active: bool) -> void:
	visible = is_active
	process_mode = Node.PROCESS_MODE_INHERIT if is_active else Node.PROCESS_MODE_DISABLED


# --- Lưu và tải ---

## Bàn chế tạo, chỗ lục đồ. Thứ bị phá mất thì không còn trong danh sách.
func _pack_contents() -> Dictionary:
	var contents := {}
	for node in find_children("*", "", true, true):
		if node.has_method("save_state") and not node is Zombie and not node is Pickup and not node.is_queued_for_deletion():
			contents[String(get_path_to(node))] = node.save_state()
	return contents


func pack() -> Dictionary:
	return {
		"inside": is_player_inside,
		"entered": was_entered,
		"contents": _pack_contents(),
		"zombies": zombies().map(func(one: Zombie) -> Dictionary:
			return {"scene": one.scene_file_path, "transform": one.transform, "health": (one as LabMutant).health_left() if one is LabMutant else 0.0}),
	}


func unpack(state: Dictionary) -> void:
	was_entered = state["entered"]
	for path: String in _pack_contents():
		var node := get_node(path)
		if not state["contents"].has(path):
			if node is BuildingPiece:
				node.get_parent().queue_free()
		elif state["contents"][path] != null:
			node.load_state(state["contents"][path])
	for entry: Dictionary in state["zombies"]:
		var zombie := add_zombie(entry["scene"], entry["transform"])
		if zombie is LabMutant:
			(zombie as LabMutant).restore(entry["health"])
	if state["inside"]:
		open()
