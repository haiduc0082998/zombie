class_name InventoryGrid
extends GridContainer
## Lưới ô hiển thị một đoạn liên tiếp của Inventory (ví dụ phần balo).

## `slot` là số thứ tự trong Inventory, không phải trong lưới.
signal slot_pressed(slot: int, button: MouseButton)
## slot = -1 khi chuột rời ô.
signal slot_hovered(slot: int)

var inventory: Inventory
## Đặt trước khi bind(), xem ItemSlot.
var accepts_empty := false

var _icons: ItemIcons
var _first := 0


func _init() -> void:
	add_theme_constant_override("h_separation", 1)
	add_theme_constant_override("v_separation", 1)


func bind(new_inventory: Inventory, icons: ItemIcons, first: int, count: int) -> void:
	if inventory != new_inventory:
		if is_instance_valid(inventory):
			inventory.changed.disconnect(_refresh)
		inventory = new_inventory
		inventory.changed.connect(_refresh)
	_icons = icons
	_first = first
	while get_child_count() > count:
		var extra := get_child(-1)
		remove_child(extra)
		extra.queue_free()
	while get_child_count() < count:
		var slot := ItemSlot.new()
		slot.accepts_empty = accepts_empty
		var index := get_child_count()
		slot.pressed.connect(func(button: MouseButton) -> void: slot_pressed.emit(_first + index, button))
		slot.hovered.connect(func(inside: bool) -> void: slot_hovered.emit(_first + index if inside else -1))
		add_child(slot)
	_refresh()


func _refresh() -> void:
	# Số ô vừa đổi thì bảng túi đồ sẽ gọi bind() lại ngay sau đó.
	if not is_instance_valid(inventory) or _first + get_child_count() > inventory.capacity:
		return
	for i in get_child_count():
		(get_child(i) as ItemSlot).show_item(
				inventory.item_at(_first + i), inventory.count_at(_first + i), _icons)
