class_name TradePanel
extends PanelContainer
## Bảng trạm buôn: nhiệm vụ ở trên, hàng của trạm bên trái, đồ trong túi bên phải. Bấm một dòng để mua hoặc bán.

const COLUMN_SIZE := Vector2(350, 300)

var _post: TradePost
var _player: Player
var _title := Label.new()
var _mission := Label.new()
var _message := Label.new()
var _main_button := Button.new()
var _abandon_button := Button.new()
var _goods := VBoxContainer.new()
var _bag := VBoxContainer.new()


func _init() -> void:
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(0.09, 0.1, 0.11, 0.96)
	frame.set_corner_radius_all(8)
	frame.set_content_margin_all(16)
	add_theme_stylebox_override("panel", frame)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	add_child(rows)
	_title.add_theme_font_size_override("font_size", 18)
	rows.add_child(_title)
	var work := HBoxContainer.new()
	rows.add_child(work)
	_mission.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	work.add_child(_mission)
	for button: Button in [_main_button, _abandon_button]:
		button.focus_mode = Control.FOCUS_NONE
		work.add_child(button)
	_main_button.pressed.connect(_on_main_pressed)
	_abandon_button.text = "Bỏ việc này"
	_abandon_button.pressed.connect(_on_abandon_pressed)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 14)
	rows.add_child(columns)
	_add_column(columns, "Hàng của trạm (bấm để mua)", _goods)
	_add_column(columns, "Túi của bạn (bấm để bán)", _bag)
	_message.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	rows.add_child(_message)


func open(post: TradePost, player: Player) -> void:
	_post = post
	_player = player
	_message.text = ""
	_refresh()
	show()


## Nút mua của một ô hàng; null nếu ô trống.
func goods_button(slot: int) -> Button:
	return _goods.get_node_or_null("Slot%d" % slot)


func bag_button(slot: int) -> Button:
	return _bag.get_node_or_null("Slot%d" % slot)


func _add_column(parent: Control, heading: String, list: VBoxContainer) -> void:
	var column := VBoxContainer.new()
	parent.add_child(column)
	var label := Label.new()
	label.text = heading
	column.add_child(label)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = COLUMN_SIZE
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)


func _refresh() -> void:
	var missions := _post.missions
	_title.text = "Trạm buôn   |   Điểm đổi: %d   |   Uy tín: %d (giảm giá %d%%)   (Esc: đóng)" % [missions.credit, missions.trust,
			roundi(mini(missions.trust, TradePrices.MAX_TRUST) * TradePrices.TRUST_DISCOUNT * 100.0)]
	var is_idle := missions.state == Missions.State.NONE
	_mission.text = "Chưa nhận việc nào" if is_idle else missions.summary(_player)
	_main_button.text = "Xin việc" if is_idle else "Lĩnh thưởng"
	_main_button.disabled = not is_idle and not missions.can_claim(_player)
	_abandon_button.visible = missions.state == Missions.State.ACTIVE
	_fill(_goods, _post.stock, true)
	_fill(_bag, _player.inventory, false)


func _fill(list: VBoxContainer, items: Inventory, is_buying: bool) -> void:
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	for slot in items.capacity:
		var item := items.item_at(slot)
		if item == null:
			continue
		var count := TradePrices.bundle_of(item, items.count_at(slot))
		var price := (TradePrices.buy_price(item, count, _post.missions.trust) if is_buying
				else TradePrices.sell_price(item, count))
		var button := Button.new()
		button.name = "Slot%d" % slot
		button.text = "%s%s (còn %d)   %d điểm" % [item.display_name, " x%d" % count if count > 1 else "", items.count_at(slot), price]
		button.tooltip_text = item.full_text()
		button.modulate = ItemSlot.COLOR_STATES[item.state_level()]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.clip_text = true
		button.focus_mode = Control.FOCUS_NONE
		button.disabled = (is_buying and price > _post.missions.credit) or price <= 0
		button.pressed.connect(_on_item_pressed.bind(slot, is_buying))
		list.add_child(button)


func _on_item_pressed(slot: int, is_buying: bool) -> void:
	_message.text = _post.buy(slot, _player) if is_buying else _post.sell(slot, _player)
	Sfx.play(self, "coin" if _message.text.is_empty() else "wrong")
	_refresh()


func _on_main_pressed() -> void:
	var missions := _post.missions
	if missions.state == Missions.State.NONE:
		missions.offer()
		_message.text = "" if missions.state == Missions.State.ACTIVE else "Lúc này chưa có việc"
	elif missions.claim(_player):
		Sfx.play(self, "mission")
		_message.text = "Đã nhận %d điểm đổi. Cảm ơn!" % missions.reward
	_refresh()


func _on_abandon_pressed() -> void:
	_post.missions.abandon()
	_message.text = "Đã bỏ việc này"
	_refresh()
