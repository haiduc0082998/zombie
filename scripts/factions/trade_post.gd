class_name TradePost
extends StaticBody3D
## Trạm buôn của The Scavengers: mua bán bằng điểm đổi, nhận và trả nhiệm vụ. Hàng mới về mỗi sáng.

const GROUP := "trade_posts"
const TABLES: Array[String] = ["food", "medical", "guns", "hunter", "warehouse", "home"]
## Luôn có, mỗi ngày một ít.
const STAPLES: Dictionary[String, int] = {"water_bottle": 3, "canned_food": 3, "bandage": 3, "antiseptic": 1, "ammo_9mm": 30}
const MAX_STACKS := 16

var missions: Missions

@onready var stock: Inventory = $Stock


func _ready() -> void:
	add_to_group(GROUP)
	$Interactable.interacted.connect(_on_interacted)
	_add_trader()
	restock()


## Dọn hàng cũ, bày hàng mới.
func restock() -> void:
	for slot in stock.capacity:
		stock.remove_at(slot, stock.count_at(slot))
	for id in STAPLES:
		stock.add(load("res://resources/items/%s.tres" % id), STAPLES[id])
	while _stack_count() < MAX_STACKS:
		(load("res://resources/loot/%s.tres" % TABLES.pick_random()) as LootTable).fill(stock)


## Trả về lời nhắn cho người chơi, chuỗi rỗng nếu mua được.
func buy(slot: int, player: Player) -> String:
	var item := stock.item_at(slot)
	if item == null:
		return "Hết hàng rồi"
	var count := TradePrices.bundle_of(item, stock.count_at(slot))
	var price := TradePrices.buy_price(item, count, missions.trust)
	if missions.credit < price:
		return "Không đủ điểm đổi"
	var left := player.pick_up(item, count)
	if left == count:
		return "Túi đồ đã đầy"
	# Túi chỉ nhận được một phần của bó đạn thì chỉ trả tiền phần đó.
	missions.credit -= TradePrices.buy_price(item, count - left, missions.trust)
	stock.remove_at(slot, count - left)
	return ""


func sell(slot: int, player: Player) -> String:
	var item := player.inventory.item_at(slot)
	if item == null:
		return ""
	var count := TradePrices.bundle_of(item, player.inventory.count_at(slot))
	var price := TradePrices.sell_price(item, count)
	if price <= 0:
		return "Người buôn không cần món này"
	player.inventory.remove_at(slot, count)
	missions.credit += price
	# Hết chỗ bày thì người buôn cất đi.
	stock.add(item, count)
	return ""


func _on_interacted(by: Node3D) -> void:
	if by is Player:
		(by as Player).open_trade(self)


func _stack_count() -> int:
	var total := 0
	for slot in stock.capacity:
		total += 1 if stock.item_at(slot) else 0
	return total


func _add_trader() -> void:
	var model := figure(&"trader", Color(0.62, 0.38, 0.16), Color(0.25, 0.22, 0.18))
	model.position = Vector3(0.0, 0.0, -0.75)
	model.rotation.y = PI
	add_child(model)


## Hình người dùng lại từ người sống sót, không có AI.
static func figure(id: StringName, shirt: Color, pants: Color) -> Node3D:
	var donor: Node = load("res://scenes/npcs/survivor.tscn").instantiate()
	var model: Node3D = donor.get_node("Model")
	donor.remove_child(model)
	model.owner = null
	donor.free()
	CharacterLook.apply(model, [id], Color(0.76, 0.58, 0.44), shirt, pants)
	return model
