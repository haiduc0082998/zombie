class_name Equipment
extends Node
## Trang bị trên người: 4 ô vũ khí và 4 ô đồ mặc.

signal changed

enum Slot { PRIMARY_1, PRIMARY_2, SIDEARM, MELEE, HELMET, ARMOR, RIG, BACKPACK }

const SLOT_KINDS: Dictionary[Slot, ItemData.Kind] = {
	Slot.PRIMARY_1: ItemData.Kind.PRIMARY,
	Slot.PRIMARY_2: ItemData.Kind.PRIMARY,
	Slot.SIDEARM: ItemData.Kind.SIDEARM,
	Slot.MELEE: ItemData.Kind.MELEE,
	Slot.HELMET: ItemData.Kind.HELMET,
	Slot.ARMOR: ItemData.Kind.ARMOR,
	Slot.RIG: ItemData.Kind.RIG,
	Slot.BACKPACK: ItemData.Kind.BACKPACK,
}

var _items: Dictionary[Slot, ItemData] = {}


## Trả về null nếu ô trống.
func item_in(slot: Slot) -> ItemData:
	return _items.get(slot)


func has(item: ItemData) -> bool:
	return item != null and _items.values().has(item)


## Ô hợp với món đồ, ưu tiên ô trống. Trả về -1 nếu không mặc hay cầm được.
func slot_for(item: ItemData) -> int:
	var fallback := -1
	for slot: Slot in SLOT_KINDS:
		if SLOT_KINDS[slot] != item.kind:
			continue
		if item_in(slot) == null:
			return slot
		if fallback < 0:
			fallback = slot
	return fallback


## Đặt món đồ vào ô (null để tháo). Trả về món cũ.
func put(slot: Slot, item: ItemData) -> ItemData:
	var old := item_in(slot)
	if item:
		_items[slot] = item
	else:
		_items.erase(slot)
	changed.emit()
	return old


func extra_slots_in(slot: Slot) -> int:
	var gear := item_in(slot) as GearData
	return gear.extra_slots if gear else 0


## Tổng tỉ lệ sát thương được chặn.
func protection() -> float:
	var total := 0.0
	for item: ItemData in _items.values():
		if item is GearData:
			total += item.protection
	return minf(total, 0.9)
