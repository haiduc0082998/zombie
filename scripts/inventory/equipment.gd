class_name Equipment
extends Node
## Trang bị trên người: 4 ô vũ khí và 11 ô đồ mặc.

signal changed

enum Slot {
	PRIMARY_1, PRIMARY_2, SIDEARM, MELEE, HELMET, ARMOR, RIG, BACKPACK,
	MASK, GLOVES, PANTS, BOOTS, BELT, SHIRT, SLING,
}

const SLOT_KINDS: Dictionary[Slot, ItemData.Kind] = {
	Slot.PRIMARY_1: ItemData.Kind.PRIMARY,
	Slot.PRIMARY_2: ItemData.Kind.PRIMARY,
	Slot.SIDEARM: ItemData.Kind.SIDEARM,
	Slot.MELEE: ItemData.Kind.MELEE,
	Slot.HELMET: ItemData.Kind.HELMET,
	Slot.ARMOR: ItemData.Kind.ARMOR,
	Slot.RIG: ItemData.Kind.RIG,
	Slot.BACKPACK: ItemData.Kind.BACKPACK,
	Slot.MASK: ItemData.Kind.MASK,
	Slot.GLOVES: ItemData.Kind.GLOVES,
	Slot.PANTS: ItemData.Kind.PANTS,
	Slot.BOOTS: ItemData.Kind.BOOTS,
	Slot.BELT: ItemData.Kind.BELT,
	Slot.SHIRT: ItemData.Kind.SHIRT,
	Slot.SLING: ItemData.Kind.SLING,
}

## Các món thêm ô đồ, theo thứ tự hiện trong túi.
const CONTAINER_SLOTS: Array[Slot] = [Slot.RIG, Slot.BELT, Slot.PANTS, Slot.SLING, Slot.BACKPACK]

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


## Các khẩu súng đang mang, `held` (nếu là súng) đứng đầu.
func guns(held: ItemData = null) -> Array[WeaponData]:
	var result: Array[WeaponData] = []
	for item: ItemData in [held, item_in(Slot.PRIMARY_1), item_in(Slot.PRIMARY_2), item_in(Slot.SIDEARM)]:
		var gun := item as WeaponData
		if gun and not gun.is_melee and not result.has(gun):
			result.append(gun)
	return result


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


func extra_slots() -> int:
	var total := 0
	for slot in CONTAINER_SLOTS:
		total += extra_slots_in(slot)
	return total


## Tổng tỉ lệ sát thương được chặn.
func protection() -> float:
	return minf(_sum(func(gear: GearData) -> float: return gear.protection), 0.8)


func speed_bonus() -> float:
	return _sum(func(gear: GearData) -> float: return gear.speed_bonus)


func reload_bonus() -> float:
	return minf(_sum(func(gear: GearData) -> float: return gear.reload_bonus), 0.8)


## Tổng tỉ lệ hơi lạnh được cản.
func warmth() -> float:
	return minf(_sum(func(gear: GearData) -> float: return gear.warmth), 0.8)


func _sum(getter: Callable) -> float:
	var total := 0.0
	for item: ItemData in _items.values():
		if item is GearData:
			total += getter.call(item)
	return total
