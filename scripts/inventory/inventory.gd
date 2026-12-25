class_name Inventory
extends Node
## Túi đồ gồm số ô cố định; mỗi ô chứa một chồng cùng loại.

signal changed

@export var capacity := 12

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
		if _items[slot] != item:
			continue
		var moved := mini(left, item.max_stack - _counts[slot])
		_counts[slot] += moved
		left -= moved
	# Đặt phần còn lại vào ô trống.
	for slot in range(capacity):
		if left <= 0:
			break
		if _items[slot] != null:
			continue
		_items[slot] = item
		_counts[slot] = mini(left, item.max_stack)
		left -= _counts[slot]
	if left != amount:
		changed.emit()
	return left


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
		if _items[slot] == item and taken < amount:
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


## Trả về null nếu ô trống.
func item_at(slot: int) -> ItemData:
	return _items[slot]


func count_at(slot: int) -> int:
	return _counts[slot]


func total_of(item: ItemData) -> int:
	var total := 0
	for slot in range(capacity):
		if _items[slot] == item:
			total += _counts[slot]
	return total
