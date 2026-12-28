extends "res://tests/test_case.gd"
## Dời tủ, bàn, két... bằng phím C: nhấc, đặt, thôi, lưu và tải. Cách chạy: xem README.md.

const HOME := Vector2i(-1, 0)
const SODA := "res://resources/items/soda.tres"

var _builder: Builder
var _tower: Node3D


func _scene_path() -> String:
	return "res://scenes/city/city.tscn"


func _map_seed() -> int:
	return 777


func _run() -> void:
	_calm()
	var chunks: ChunkStreamer = _room.get_node("Chunks")
	_tower = chunks.chunk_from(HOME).get_node("HomeTower")
	await _test_wardrobe()
	await _test_refusals()
	await _test_everything_at_home()
	await _test_street()
	await _test_save()


func _calm() -> void:
	_room.get_node("ZombieSpawner").set_physics_process(false)
	_player.stats.set_physics_process(false)
	_builder = _player.builder


## Tọa độ trong căn hộ tầng 4 đổi ra thế giới.
func _at(x: float, z: float) -> Vector3:
	return _tower.global_transform * Vector3(x, 9.65, z)


## Đứng ở `from` rồi nhìn xuống sàn chỗ `to`.
func _aim(from: Vector3, to: Vector3) -> void:
	_player.global_position = from
	_player.velocity = Vector3.ZERO
	await _frames(3)
	await _look_at(to)


func _test_wardrobe() -> void:
	var wardrobe: Node3D = _tower.get_node("Wardrobe11")
	var old_place := wardrobe.global_transform
	var stock: Inventory = wardrobe.get_node("Inventory")
	wardrobe.is_searched = true
	stock.add(load(SODA), 2)
	await _aim(_at(-4.2, 2.9), wardrobe.global_position + Vector3.UP * 1.2)
	var prompt: Label = _player.get_node("HUD/Prompt")
	_check("nhìn tủ thì HUD nhắc dời: " + prompt.text, prompt.text.contains("[E]") and prompt.text.contains("[C] Dời tủ"))
	await _press_key(KEY_C)
	_check("nhấn C thì nhấc lên, tủ cũ ẩn đi", _builder.carried == wardrobe and not wardrobe.visible)
	await _click_right()
	_check("chuột phải thì thôi, tủ hiện lại đúng chỗ", _builder.carried == null and wardrobe.visible
			and wardrobe.global_transform.is_equal_approx(old_place) and wardrobe.collision_layer == 1)

	await _look_at(wardrobe.global_position + Vector3.UP * 1.2)
	await _press_key(KEY_C)
	await _aim(_at(-3.6, 2.8), _at(-1.4, 2.8))
	await _frames(3)
	_check("chỗ trống thì đặt được", _builder.can_place and _builder.try_place())
	_check("tủ sang chỗ mới, còn nguyên đồ", _builder.current == null and wardrobe.visible and wardrobe.collision_layer == 1
			and wardrobe.global_position.distance_to(old_place.origin) > 1.5 and stock.total_of(load(SODA)) == 2)
	_check("đứng đúng mặt sàn", absf(wardrobe.global_position.y - old_place.origin.y) < 0.06)
	await _frames(5)
	await _aim(_at(-3.6, 2.8), wardrobe.global_position + Vector3.UP * 1.2)
	_check("chỗ mới vẫn mở và dời tiếp được", _player.get_node("HUD/Prompt").text.contains("[C] Dời tủ") and _player._focused != null)


func _click_right() -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = "aim"
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _test_refusals() -> void:
	var table: Node3D = _tower.get_node("HomeTable")
	_check("bàn còn đồ bên trên thì chưa dời được", not _builder.lift(table) and _builder.carried == null)
	var safe: CodeSafe = _tower.get_parent().get_node("CodeSafe")
	safe.try_code(safe.code)
	await _frames(5)
	_check("két còn đồ bên trong cũng vậy", not _builder.lift(safe))
	for node: Node in _tower.get_parent().find_children("*", "Pickup", true, false):
		node.free()
	await _frames(3)
	_check("dọn xong thì dời được", _builder.lift(table))
	# Quay vào tường: không được đặt.
	await _aim(_at(1.0, 1.9), _at(1.0, 1.2))
	await _frames(3)
	_check("không đặt xuyên tường", not _builder.can_place and not _builder.try_place() and _builder.carried == table)
	_player.stats.is_dead = true
	await _frames(3)
	_check("chết giữa chừng thì đồ về chỗ cũ", _builder.carried == null and table.visible)
	_player.stats.is_dead = false
	var car := (_room.get_node("Chunks") as Node).find_children("Car0*", "StaticBody3D", true, false)
	_check("xe hỏng thì không nhấc nổi", not car.is_empty() and Builder.movable_from(car[0]) == null)
	_check("tường nhà không dời được", Builder.movable_from(_tower.get_node("Walls")) == null and Builder.movable_from(_tower.get_node("Body")) == null)


## Mọi món trong căn hộ đều nhấc lên được, để người chơi dọn trống làm căn cứ.
func _test_everything_at_home() -> void:
	_player.global_position = _at(0, 3)
	var names: PackedStringArray = ["Wardrobe9", "Wardrobe10", "Desk4", "Box4", "Fridge4", "Counter6", "OldBed5", "HomeTable", "DiningTable", "Sofa", "PottedPlant"]
	var stuck: PackedStringArray = []
	for id in names:
		var body: Node3D = _tower.get_node(id)
		if Builder.movable_from(body) != body or not _builder.lift(body):
			stuck.append(id)
		_builder.cancel()
	if not _builder.lift(_tower.get_parent().get_node("CodeSafe")):
		stuck.append("CodeSafe")
	_builder.cancel()
	_check("dời được cả %d món trong căn hộ %s" % [names.size() + 1, stuck], stuck.is_empty())


## Mang tủ lạnh xuống đường: ô gốc bị cất đi thì nó vẫn còn đó.
func _test_street() -> void:
	var fridge: Node3D = _tower.get_node("Fridge")
	var chunks: ChunkStreamer = _room.get_node("Chunks")
	_player.global_position = _tower.global_transform * Vector3(2.5, 0.1, 9.5)
	await _frames(5)
	_check("nhấc tủ lạnh tầng trệt", _builder.lift(fridge))
	await _aim(_tower.global_transform * Vector3(2.5, 0.1, 9.5), _tower.global_transform * Vector3(2.5, 0.0, 12.0))
	for turn in 8:
		if _builder.can_place:
			break
		_player.rotate_y(TAU / 8.0)
		await _frames(3)
	_check("đặt ngoài đường", _builder.try_place())
	_check("không còn thuộc ô gốc", not chunks.is_ancestor_of(fridge) and fridge.is_in_group(Builder.MOVED))


func _test_save() -> void:
	var save: SaveGame = get_first_node_in_group(SaveGame.GROUP)
	var safe: CodeSafe = _tower.get_parent().get_node("CodeSafe")
	_player.global_position = _at(0, 3)
	_builder.lift(safe)
	await _aim(_at(-3.2, 5.4), _at(-0.8, 5.2))
	await _frames(3)
	_check("dời được két", _builder.try_place())
	# Lưu giữa lúc đang bê: món đó vẫn tính là ở chỗ cũ.
	var sofa: Node3D = _tower.get_node("Sofa")
	_builder.lift(sofa)
	var places: Dictionary[String, Vector3] = {}
	for body: Node3D in get_nodes_in_group(Builder.MOVED):
		places[body.scene_file_path] = body.global_position
	_check("lưu được", places.size() == 3 and save.write(SaveGame.MANUAL))
	SaveGame.pending = SaveGame.read_latest()
	_room.free()
	await process_frame
	_room = load(_scene_path()).instantiate()
	root.add_child(_room)
	_player = _room.get_node("Player")
	_calm()
	await _frames(40)
	_tower = (_room.get_node("Chunks") as ChunkStreamer).chunk_from(HOME).get_node("HomeTower")
	var moved := get_nodes_in_group(Builder.MOVED)
	_check("tải lại: cả ba món ở chỗ mới", moved.size() == 3 and moved.all(func(body: Node3D) -> bool:
		return body.global_position.distance_to(places[body.scene_file_path]) < 0.01))
	_check("chỗ cũ không còn bản thứ hai", not _tower.has_node("Wardrobe11") and not _tower.has_node("Fridge") and not _tower.get_parent().has_node("CodeSafe"))
	_check("món đang bê dở nằm yên chỗ cũ", _tower.has_node("Sofa") and (_tower.get_node("Sofa") as Node3D).visible)
	var ids: Array = moved.map(func(body: Node) -> String: return body.scene_file_path.get_file())
	var wardrobe: Node3D = moved[ids.find("wardrobe.tscn")]
	var fridge: Node3D = moved[ids.find("fridge.tscn")]
	var safe_again: CodeSafe = moved[ids.find("code_safe.tscn")]
	_check("tủ còn hai lon nước, tủ lạnh chưa lục vẫn có bảng đồ, két vẫn mở", wardrobe.is_searched and wardrobe.get_node("Inventory").total_of(load(SODA)) == 2
			and not fridge.is_searched and fridge.table != null and safe_again.is_open)
	save = get_first_node_in_group(SaveGame.GROUP)
	_check("lưu lần nữa vẫn đúng ba món", save.capture()["moved"].size() == 3)
	_player.global_position = wardrobe.global_position + Vector3(0, 0.1, 0)
	_check("tải xong vẫn dời tiếp được", _builder.lift(wardrobe))
	_builder.cancel()
