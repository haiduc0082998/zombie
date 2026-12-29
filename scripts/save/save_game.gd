class_name SaveGame
extends Node
## Lưu và tải game. Có hai chỗ: "manual" (F5 hoặc bảng Esc) và "auto" (6 giờ sáng mỗi ngày).
## Tải = nạp lại cảnh với `pending`; City đọc nó để dựng đúng bản đồ rồi trả từng thứ về trạng thái cũ.
## Đồ có sẵn trong ô: node nào có save_state()/load_state() thì được nhớ theo khóa "ô gốc:đường dẫn trong ô".
## save_state() trả về null = y như lúc dựng, GONE = đã mất hẳn.

const GROUP := "save_game"
const VERSION := 1
const GONE := "gone"
const MANUAL := "manual"
const AUTO := "auto"
const ITEM_PATH := "res://resources/items/%s.tres"

## Test đổi thư mục này để không đụng tới bản lưu của người chơi.
static var folder := "user://saves"
static var pending: Dictionary = {}

var _city: City
var _states: Dictionary = {}
var _tracked: Dictionary[String, Node] = {}


func _init() -> void:
	name = "SaveGame"


func _ready() -> void:
	add_to_group(GROUP)


func setup(city: City, data: Dictionary) -> void:
	_city = city
	_states = data.get("chunks", {}).duplicate()
	Pickup.spawned.clear()


# --- Gọi từ người chơi và giao diện ---

static func save_from(player: Player) -> bool:
	var save: SaveGame = player.get_tree().get_first_node_in_group(GROUP)
	if save == null:
		return false
	if player.stats.is_dead or player.grapple.is_active():
		player.notified.emit("Không lưu được lúc này")
		return false
	var ok := save.write(MANUAL)
	player.notified.emit("Đã lưu game" if ok else "Không ghi được file lưu")
	return ok


static func load_latest(player: Player) -> bool:
	var data := read_latest()
	if data.is_empty():
		player.notified.emit("Chưa có bản lưu nào")
		return false
	pending = data
	player.get_tree().paused = false
	player.get_tree().reload_current_scene()
	return true


static func has_save() -> bool:
	return not read_latest().is_empty()


## Lấy bản đang chờ nạp, chỉ dùng được một lần.
static func take_pending() -> Dictionary:
	var data := pending
	pending = {}
	return data


# --- File ---

static func path_of(slot: String) -> String:
	return "%s/%s.save" % [folder, slot]


## Ghi ra file tạm rồi mới đổi tên, bản cũ giữ làm dự phòng: máy tắt giữa chừng cũng không mất cả hai.
func write(slot: String) -> bool:
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		return false
	var path := path_of(slot)
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return false
	file.store_var(capture())
	var error := file.get_error()
	file.close()
	if error != OK:
		return false
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(path + ".tmp", path) == OK


## Rỗng nếu không có, bị hỏng hoặc của phiên bản khác. File hỏng thì thử bản dự phòng.
static func read(slot: String) -> Dictionary:
	for path: String in [path_of(slot), path_of(slot) + ".bak"]:
		if not FileAccess.file_exists(path):
			continue
		var file := FileAccess.open(path, FileAccess.READ)
		# Bốn byte đầu là độ dài; file cụt thì bỏ qua thay vì để máy báo lỗi.
		if file == null or file.get_length() < 8 or file.get_32() != file.get_length() - 4:
			continue
		file.seek(0)
		var data: Variant = file.get_var()
		if data is Dictionary and data.get("version") == VERSION:
			return data
	return {}


static func read_latest() -> Dictionary:
	var manual := read(MANUAL)
	var auto := read(AUTO)
	return auto if auto.get("saved_at", 0.0) > manual.get("saved_at", 0.0) else manual


# --- Vật phẩm ---

## Đồ thường chỉ cần id; đồ ăn, nước và kim loại nhớ thêm tình trạng, súng nhớ số đạn và phụ kiện.
static func pack_item(item: ItemData) -> Variant:
	if item == null:
		return null
	var gun := item as WeaponData
	if gun == null or gun.is_melee:
		return {"id": String(item.id), "state": item.pack_state()} if item.has_state() else String(item.id)
	var parts := {}
	for slot in gun.attachments:
		parts[int(slot)] = String(gun.attachments[slot].id)
	return {"id": String(gun.id), "rounds": gun.rounds_loaded, "endless": gun.infinite_ammo, "parts": parts, "state": gun.pack_state()}


## null nếu món này không còn trong game.
static func unpack_item(packed: Variant) -> ItemData:
	if packed == null:
		return null
	var id: String = packed["id"] if packed is Dictionary else packed
	if not ResourceLoader.exists(ITEM_PATH % id):
		return null
	var item: ItemData = (load(ITEM_PATH % id) as ItemData).make_instance()
	if packed is Dictionary:
		# Bản lưu cũ không có tình trạng.
		item.unpack_state(packed.get("state", {}))
	if packed is Dictionary and packed.has("parts"):
		var gun := item as WeaponData
		for slot: int in packed["parts"]:
			var part := unpack_item(packed["parts"][slot]) as AttachmentData
			if part:
				gun.attach(part)
		if packed["endless"]:
			gun.make_endless()
		gun.rounds_loaded = packed["rounds"]
	return item


# --- Các ô ---

## Ô vừa vào thế giới lần đầu: ghi sổ những thứ cần nhớ, và trả chúng về như trong bản lưu.
func track(chunk: Node3D) -> void:
	for node in chunk.find_children("*", "", true, false):
		if not node.has_method("save_state"):
			continue
		var key := "%s:%s" % [chunk.scene_file_path.get_file(), chunk.get_path_to(node)]
		_tracked[key] = node
		if not _states.has(key):
			continue
		var state: Variant = _states[key]
		if not is_same(typeof(state), TYPE_STRING):
			node.load_state(state)
		elif node is BuildingPiece:
			node.get_parent().queue_free()
		else:
			if node.is_in_group("nav_source"):
				get_tree().call_group(ChunkStreamer.GROUP, "rebake_at", (node as Node3D).global_position)
			node.queue_free()


func _collect_chunks() -> Dictionary:
	for key in _tracked:
		var node: Variant = _tracked[key]
		var state: Variant = GONE
		if (is_instance_valid(node) and not (node as Node).is_queued_for_deletion()
				and not (node as Node).is_in_group(Builder.MOVED)):
			state = node.save_state()
		if state == null:
			_states.erase(key)
		else:
			_states[key] = state
	return _states.duplicate()


# --- Gom và trả lại ---

func capture() -> Dictionary:
	var tree := get_tree()
	var player: Player = _city.get_node("Player")
	var clock: WorldClock = tree.get_first_node_in_group(WorldClock.GROUP)
	return {
		"version": VERSION,
		"saved_at": Time.get_unix_time_from_system(),
		"map": _city.map_seed,
		"player": player.pack(),
		"clock": clock.pack(),
		"events": (tree.get_first_node_in_group(WorldEvents.GROUP) as WorldEvents).pack(),
		"blood_moon": (tree.get_first_node_in_group(BloodMoon.GROUP) as BloodMoon).pack(),
		"missions": (tree.get_first_node_in_group(Missions.GROUP) as Missions).pack(),
		"spawner": (_city.get_node("ZombieSpawner") as ZombieSpawner).pack(),
		"base": (tree.get_first_node_in_group(MilitaryBase.GROUP) as MilitaryBase).pack(),
		"chunks": _collect_chunks(),
		"pickups": _pack_pickups(),
		"tech_crates": tree.get_nodes_in_group(TechCrate.GROUP).map(func(crate: TechCrate) -> Dictionary: return crate.pack()),
		"buildings": _pack_buildings(),
		"moved": _pack_moved(),
		"members": _pack_members(),
		"maya": (tree.get_first_node_in_group(MayaStory.GROUP) as MayaStory).pack(),
	}


## Gọi khi mọi hệ thống của City đã có mặt.
func restore(data: Dictionary) -> void:
	var tree := get_tree()
	(tree.get_first_node_in_group(WorldClock.GROUP) as WorldClock).unpack(data["clock"])
	(tree.get_first_node_in_group(WorldEvents.GROUP) as WorldEvents).unpack(data["events"])
	(tree.get_first_node_in_group(BloodMoon.GROUP) as BloodMoon).unpack(data.get("blood_moon", {}))
	(tree.get_first_node_in_group(Missions.GROUP) as Missions).unpack(data["missions"])
	(_city.get_node("ZombieSpawner") as ZombieSpawner).unpack(data["spawner"])
	_unpack_buildings(data["buildings"])
	_unpack_moved(data.get("moved", []))
	_unpack_members(data["members"])
	(tree.get_first_node_in_group(MayaStory.GROUP) as MayaStory).unpack(data.get("maya", {}))
	(tree.get_first_node_in_group(MilitaryBase.GROUP) as MilitaryBase).unpack(data["base"])
	# Bản lưu cũ chưa có hòm kỹ thuật.
	for state: Dictionary in data.get("tech_crates", []):
		TechCrate.restore(_city, state)
	for entry: Dictionary in data["pickups"]:
		var item := unpack_item(entry["item"])
		if item:
			var pickup := Pickup.spawn(_city, item, entry["count"], Vector3.ZERO)
			pickup.global_transform = entry["transform"]
	(_city.get_node("Player") as Player).unpack(data["player"])


func on_hour_passed(_day: int, hour: int) -> void:
	var player: Player = _city.get_node("Player")
	if hour == WorldClock.DAWN and not player.stats.is_dead and not player.grapple.is_active():
		if write(AUTO):
			player.notified.emit("Đã tự động lưu")


func _pack_pickups() -> Array:
	var result := []
	for pickup: Variant in Pickup.spawned:
		if is_instance_valid(pickup) and not pickup.is_queued_for_deletion():
			result.append({"item": pack_item(pickup.item), "count": pickup.count, "transform": pickup.place()})
	return result


func _pack_buildings() -> Array:
	var result := []
	for piece: BuildingPiece in get_tree().get_nodes_in_group(BuildingPiece.GROUP):
		if piece.data == null or piece.is_queued_for_deletion() or piece.health <= 0.0:
			continue
		var body: Node3D = piece.get_parent()
		result.append({"id": String(piece.data.id), "transform": body.global_transform, "health": piece.health,
				"state": body.save_state() if body.has_method("save_state") else null})
	return result


func _unpack_buildings(list: Array) -> void:
	for entry: Dictionary in list:
		var data: BuildingData = load("res://resources/buildings/%s.tres" % entry["id"])
		var building: Node3D = data.scene.instantiate()
		var piece: BuildingPiece = building.get_node("BuildingPiece")
		piece.data = data
		building.transform = entry["transform"]
		_city.add_child(building)
		piece.health = entry["health"]
		if entry["state"] != null:
			building.load_state(entry["state"])


## Tủ, bàn, két có sẵn mà người chơi đã dời đi; ở ô gốc thì chúng được ghi là GONE.
func _pack_moved() -> Array:
	return get_tree().get_nodes_in_group(Builder.MOVED).filter(
			func(body: Node) -> bool: return not body.is_queued_for_deletion()).map(func(body: Node3D) -> Dictionary:
		var table := body.get("table") as LootTable if "table" in body else null
		return {"scene": body.scene_file_path, "transform": body.global_transform, "state": body.save_state(),
				"table": table.resource_path if table else ""})


func _unpack_moved(list: Array) -> void:
	for entry: Dictionary in list:
		if not ResourceLoader.exists(entry["scene"]):
			continue
		var body: Node3D = (load(entry["scene"]) as PackedScene).instantiate()
		if entry["table"]:
			body.set("table", load(entry["table"]))
		body.transform = entry["transform"]
		_city.add_child(body)
		body.add_to_group(Builder.MOVED)
		if entry["state"] != null:
			body.load_state(entry["state"])
		get_tree().call_group(ChunkStreamer.GROUP, "rebake_at", body.global_position)


func _pack_members() -> Array:
	var members := Community.members(get_tree())
	var result := []
	for member in members:
		var entry := member.pack()
		entry["bonds"] = members.map(func(other: Survivor) -> float: return member.bond_with(other))
		result.append(entry)
	return result


# Giường thì ai tới trước nhận trước, xem Survivor._live().
func _unpack_members(list: Array) -> void:
	var members: Array[Survivor] = []
	for entry: Dictionary in list:
		var member: Survivor = load("res://scenes/npcs/survivor.tscn").instantiate()
		member.prepare(entry)
		_city.add_child(member)
		member.unpack(entry)
		members.append(member)
	for i in members.size():
		for j in members.size():
			if i != j:
				members[i].change_bond(members[j], list[i]["bonds"][j])
