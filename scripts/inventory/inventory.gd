class_name Inventory
extends Node
## Túi đồ gồm số ô cố định; mỗi ô chứa một chồng cùng loại.

signal changed

@export var capacity := 12

## Đồ trong này đã được tính tuổi tới giờ nào, xem ItemAging; âm = chưa tính lần nào.
var aged_to := -1.0

var _items: Array[ItemData] = []
var _counts: Array[int] = []


func _ready() -> void:
	_items.resize(capacity)
	_counts.resize(capacity)


## Thêm vật phẩm: dồn vào chồng có sẵn trước, rồi tới ô trống. Trả về số lượng không chứa hết.
func add(item: ItemData, amount := 1) -> int:
	var left := amount
	# Dồn vào chồng cùng loại có sẵn.
	for slot in range(capacity):
		if left <= 0:
			break
		if _items[slot] == null or not _items[slot].can_stack(item):
			continue
		var moved := mini(left, item.max_stack - _counts[slot])
		if moved <= 0:
			continue
		_items[slot].blend(item, _counts[slot], moved)
		_counts[slot] += moved
		left -= moved
	# Đặt phần còn lại vào ô trống.
	for slot in range(capacity):
		if left <= 0:
			break
		if _items[slot] != null:
			continue
		_items[slot] = item.split()
		_counts[slot] = mini(left, item.max_stack)
		left -= _counts[slot]
	if left != amount:
		changed.emit()
	return left


## Đặt vào đúng một ô (trống hoặc cùng loại). Trả về số lượng không chứa hết.
func put_at(slot: int, item: ItemData, amount: int) -> int:
	if _items[slot] != null and not _items[slot].can_stack(item):
		return amount
	var moved := mini(amount, item.max_stack - _counts[slot])
	if moved > 0:
		if _items[slot]:
			_items[slot].blend(item, _counts[slot], moved)
		else:
			_items[slot] = item.split()
		_counts[slot] += moved
		changed.emit()
	return amount - moved


func has_room(item: ItemData, amount: int) -> bool:
	var room := 0
	for slot in capacity:
		if _items[slot] == null:
			room += item.max_stack
		elif _items[slot].can_stack(item):
			room += item.max_stack - _counts[slot]
	return room >= amount


func remove_at(slot: int, amount := 1) -> void:
	if _items[slot] == null:
		return
	_counts[slot] -= mini(amount, _counts[slot])
	if _counts[slot] == 0:
		_items[slot] = null
	changed.emit()


## Lấy ra tối đa `amount` món cùng loại từ mọi ô. Trả về số lượng lấy được.
func take(item: ItemData, amount: int) -> int:
	var taken := 0
	for slot in capacity:
		if taken < amount and _items[slot] and _items[slot].is_kind(item):
			var moved := mini(amount - taken, _counts[slot])
			taken += moved
			remove_at(slot, moved)
	return taken


## Chuyển đồ sang túi khác. Trả về false nếu bên kia không còn chỗ cho món nào.
func move_to(slot: int, other: Inventory, amount: int) -> bool:
	var item := _items[slot]
	if item == null:
		return false
	var wanted := mini(amount, _counts[slot])
	var moved := wanted - other.add(item, wanted)
	if moved > 0:
		remove_at(slot, moved)
	return moved > 0


## Cho đồ cũ đi tới giờ `now`; `weather` xem ItemAging.climate().
func age_to(now: float, weather: Vector2) -> void:
	var hours := now - aged_to if aged_to >= 0.0 else 0.0
	aged_to = now
	if hours <= 0.0:
		return
	var has_changed := false
	for item in _items:
		if item and item.age(hours, weather.x, weather.y):
			has_changed = true
	if has_changed:
		changed.emit()


## Đổi số ô. Đồ ở phần bị cắt được dồn vào ô trống phía trước;
## nếu không đủ chỗ thì giữ nguyên và trả về false.
func set_capacity(new_capacity: int) -> bool:
	var moving: Array[int] = []
	for slot in range(new_capacity, capacity):
		if _items[slot]:
			moving.append(slot)
	var free_slots: Array[int] = []
	for slot in mini(new_capacity, capacity):
		if _items[slot] == null:
			free_slots.append(slot)
	if moving.size() > free_slots.size():
		return false
	for i in moving.size():
		_items[free_slots[i]] = _items[moving[i]]
		_counts[free_slots[i]] = _counts[moving[i]]
	capacity = new_capacity
	_items.resize(capacity)
	_counts.resize(capacity)
	changed.emit()
	return true


func is_empty() -> bool:
	return _counts.max() == 0


## Trả về null nếu ô trống.
func item_at(slot: int) -> ItemData:
	return _items[slot]


func count_at(slot: int) -> int:
	return _counts[slot]


## Đồ trong từng ô: [ô, món, số lượng]. Xem SaveGame.
func pack() -> Array:
	var result := []
	for slot in capacity:
		if _items[slot]:
			result.append([slot, SaveGame.pack_item(_items[slot]), _counts[slot]])
	return result


func unpack(packed: Array) -> void:
	_items.fill(null)
	_counts.fill(0)
	for entry: Array in packed:
		var item := SaveGame.unpack_item(entry[1])
		if item and entry[0] < capacity:
			_items[entry[0]] = item
			_counts[entry[0]] = entry[2]
	changed.emit()


func total_of(item: ItemData) -> int:
	var total := 0
	for slot in range(capacity):
		if _items[slot] and _items[slot].is_kind(item):
			total += _counts[slot]
	return total
