extends "res://tests/test_case.gd"
## Két khóa mã và mọi thứ có cánh, nắp, ngăn kéo. Cách chạy: xem README.md.

const CONTAINERS := "res://scenes/city/containers"

var _bench: Vector3


func _run() -> void:
	_bench = Vector3(40, 0, 40)
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(30, 1, 30)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position = _bench + Vector3(0, -0.5, 0)
	_room.add_child(floor_body)
	await _test_safe()
	await _test_containers()
	await _test_crate()


func _test_safe() -> void:
	var safe: CodeSafe = load("res://scenes/buildings/code_safe.tscn").instantiate()
	_room.add_child(safe)
	safe.global_position = _bench
	_player.position = _bench + Vector3(0, 0.05, 1.5)
	await _look_at(safe.global_position + Vector3(0, 1.0, 0.3))
	await _press_interact()
	var keypad: KeypadPanel = _player.get_node("HUD/KeypadPanel")
	_check("bấm E thì hiện bàn phím số", keypad.visible)
	for digit in "12345678":
		await _press_key(KEY_0 + digit.to_int() as Key)
	await _press_key(KEY_ENTER)
	_check("sai mã thì két vẫn đóng", keypad.visible and not safe.is_open and safe.find_children("*", "Pickup", true, false).is_empty())
	await _press_key(KEY_ESCAPE)
	_check("Esc đóng bàn phím", not keypad.visible)

	await _press_interact()
	for digit in "0511201":
		await _click(keypad.button_for(digit), MOUSE_BUTTON_LEFT)
	await _press_key(KEY_2)
	await _press_key(KEY_ENTER)
	_check("đúng mã 05112012 thì bàn phím tự đóng, két mở", not keypad.visible and safe.is_open)
	await _frames(110)
	_check("cánh két quay ra", safe.get_node("Door").rotation.y < deg_to_rad(-110.0))
	var pickup: Pickup = safe.find_children("*", "Pickup", true, false)[0]
	await _look_at((pickup.get_node("Collision") as Node3D).global_position)
	await _press_interact()
	var gun := _player.weapon.equipped
	_check("lấy được M4A1 vô hạn đạn", not is_instance_valid(pickup) and gun != null and gun.id == &"m4a1" and gun.infinite_ammo)
	safe.free()


func _test_containers() -> void:
	var broken: PackedStringArray = []
	var crowded: PackedStringArray = []
	var panel: Control = _player.get_node("HUD/InventoryPanel")
	for file in DirAccess.get_files_at(CONTAINERS):
		var id := file.trim_suffix(".remap").get_basename()
		var container: Node3D = load("%s/%s.tscn" % [CONTAINERS, id]).instantiate()
		_room.add_child(container)
		container.global_position = _bench
		# Ngoài đầu món dài nhất (xe buýt 9 m).
		_player.position = _bench + Vector3(0, 0.05, 6.0)
		await _frames(2)
		if container.find_children("*", "MeshInstance3D", true, false).size() != 1:
			crowded.append(id)
		container.get_node("Interactable").interact(_player)
		var is_waiting := not panel.visible
		await _frames(40)
		var moved := container.has_node("Opening") and container.get_node("Opening").get_children().any(func(leaf: Node3D) -> bool:
			return leaf.rotation.length() > 0.5 or _slid(container, leaf))
		if not is_waiting or not moved or not panel.visible:
			broken.append(id)
		_player._set_inventory_open(false)
		container.free()
	_check("mọi chỗ lục đồ đều có phần mở ra trước khi hiện bảng [%s]" % " ".join(broken), broken.is_empty())
	_check("lúc đóng mỗi món chỉ là một mesh [%s]" % " ".join(crowded), crowded.is_empty())


func _slid(container: Node3D, leaf: Node3D) -> bool:
	var data: OpeningData = container.get("opening_data")
	return leaf.position.distance_to(data.pivots[leaf.get_index()]) > 0.1


func _test_crate() -> void:
	var crate: Node3D = load("res://scenes/buildings/storage_crate.tscn").instantiate()
	_room.add_child(crate)
	crate.global_position = _bench
	var closed: Mesh = crate.get_node("Mesh").mesh
	crate.get_node("Interactable").interact(_player)
	await _frames(40)
	var lid: Node3D = crate.get_node("Opening").get_child(0)
	_check("nắp rương kho bật lên", lid.rotation.x < -1.0)
	await _press_key(KEY_TAB)
	await _frames(40)
	_check("đóng bảng thì nắp sập lại, về một mesh", absf(lid.rotation.x) < 0.01 and crate.get_node("Mesh").mesh == closed
			and not crate.get_node("Opening").visible)
