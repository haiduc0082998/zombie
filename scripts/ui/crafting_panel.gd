class_name CraftingPanel
extends PanelContainer
## Bảng chế tạo kiểu Minecraft: cầm đồ bằng chuột, xếp vào lưới 3 x 3, lấy món làm ra ở ô bên phải.
## Bên cạnh là sổ công thức, bấm vào thì tự xếp nguyên liệu.

const HINT := "Chuột trái: cầm / đặt cả chồng   |   Chuột phải: cầm nửa / đặt 1   |   Shift + trái: chuyển nhanh   |   Esc: đóng"
const BAG_COLUMNS := 9

var grid := Inventory.new()
## Chồng đồ đang cầm bằng chuột.
var held: ItemData
var held_count := 0

var _reaction := Chemistry.Reaction.NONE
var _reaction_left := 0.0
var _player: Player
var _icons: ItemIcons
var _grid_view := InventoryGrid.new()
var _bag_view := InventoryGrid.new()
var _output := ItemSlot.new(Vector2(64, 64))
var _recipes := VBoxContainer.new()
var _hint := Label.new()
var _cursor := ItemSlot.new()


func _init() -> void:
	grid.name = "CraftGrid"
	grid.capacity = Recipes.SIZE * Recipes.SIZE
	add_child(grid)
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(0.09, 0.1, 0.11, 0.96)
	frame.set_corner_radius_all(8)
	frame.set_content_margin_all(16)
	add_theme_stylebox_override("panel", frame)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 10)
	add_child(rows)
	var title := Label.new()
	title.text = "Bàn chế tạo"
	title.add_theme_font_size_override("font_size", 18)
	rows.add_child(title)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 20)
	rows.add_child(columns)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	columns.add_child(left)
	var craft := HBoxContainer.new()
	craft.alignment = BoxContainer.ALIGNMENT_CENTER
	craft.add_theme_constant_override("separation", 22)
	left.add_child(craft)
	_grid_view.columns = Recipes.SIZE
	_grid_view.accepts_empty = true
	craft.add_child(_grid_view)
	var arrow := Label.new()
	arrow.text = "→"
	arrow.add_theme_font_size_override("font_size", 38)
	craft.add_child(arrow)
	_output.size_flags_vertical = SIZE_SHRINK_CENTER
	craft.add_child(_output)
	left.add_child(_heading("Túi của bạn"))
	var bag_scroll := _scroll(Vector2(490, 220))
	left.add_child(bag_scroll)
	_bag_view.columns = BAG_COLUMNS
	_bag_view.accepts_empty = true
	bag_scroll.add_child(_bag_view)

	var right := VBoxContainer.new()
	columns.add_child(right)
	right.add_child(_heading("Công thức (bấm để tự xếp)"))
	var list_scroll := _scroll(Vector2(290, 400))
	right.add_child(list_scroll)
	_recipes.size_flags_horizontal = SIZE_EXPAND_FILL
	list_scroll.add_child(_recipes)

	_hint.add_theme_font_size_override("font_size", 13)
	_hint.text = HINT
	rows.add_child(_hint)
	_cursor.top_level = true
	_cursor.z_index = 10
	_cursor.mouse_filter = MOUSE_FILTER_IGNORE
	_cursor.self_modulate.a = 0.0
	add_child(_cursor)

	_grid_view.slot_pressed.connect(func(slot: int, button: MouseButton) -> void: press(grid, slot, button))
	_bag_view.slot_pressed.connect(func(slot: int, button: MouseButton) -> void: press(_player.inventory, slot, button))
	_grid_view.slot_hovered.connect(func(slot: int) -> void: _describe(grid.item_at(slot) if slot >= 0 else null))
	_bag_view.slot_hovered.connect(func(slot: int) -> void: _describe(_player.inventory.item_at(slot) if slot >= 0 else null))
	_output.pressed.connect(func(_button: MouseButton) -> void: take_result(Input.is_key_pressed(KEY_SHIFT)))
	grid.changed.connect(_refresh)


func bind(player: Player, icons: ItemIcons) -> void:
	_player = player
	_icons = icons
	for i in Recipes.LIST.size():
		var button := Button.new()
		button.text = Recipes.result_of(i).display_name + (" x%d" % Recipes.count_of(i) if Recipes.count_of(i) > 1 else "")
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.focus_mode = FOCUS_NONE
		button.pressed.connect(fill.bind(i))
		button.mouse_entered.connect(_describe_recipe.bind(i))
		_recipes.add_child(button)
	player.inventory.changed.connect(_refresh)


func open() -> void:
	_grid_view.bind(grid, _icons, 0, grid.capacity)
	_bag_view.bind(_player.inventory, _icons, 0, _player.inventory.capacity)
	_describe(null)
	show()
	_refresh()


func close() -> void:
	stow()
	hide()


## Trả đồ đang cầm và đồ trên lưới về túi; hết chỗ thì rơi ra sàn.
func stow() -> void:
	if held:
		var item := held
		var count := held_count
		_hold(null, 0)
		_player.give(item, count)
	for slot in grid.capacity:
		var item := grid.item_at(slot)
		if item:
			var count := grid.count_at(slot)
			grid.remove_at(slot, count)
			_player.give(item, count)


## Công thức đang khớp với lưới, -1 nếu không có.
func current() -> int:
	var cells: Array[StringName] = []
	for slot in grid.capacity:
		var item := grid.item_at(slot)
		cells.append(item.id if item else &"")
	return Recipes.find(cells)


func press(from: Inventory, slot: int, button: MouseButton) -> void:
	var item := from.item_at(slot)
	var count := from.count_at(slot)
	if from == grid and button == MOUSE_BUTTON_LEFT and Input.is_key_pressed(KEY_SHIFT):
		from.move_to(slot, _player.inventory, count)
	elif held == null:
		if item:
			var taken := count if button == MOUSE_BUTTON_LEFT else ceili(count / 2.0)
			from.remove_at(slot, taken)
			_hold(item, taken)
	elif item == null or item.can_stack(held):
		var placed := held_count if button == MOUSE_BUTTON_LEFT else 1
		_hold(held, held_count - placed + from.put_at(slot, held, placed))
	elif button == MOUSE_BUTTON_LEFT:
		from.remove_at(slot, count)
		from.put_at(slot, held, held_count)
		_hold(item, count)


## Lấy món làm ra: cầm trên chuột, hoặc `all` = làm tới khi hết nguyên liệu hay hết chỗ rồi cất vào túi.
func take_result(all := false) -> void:
	var index := current()
	if index < 0:
		return
	var count := Recipes.count_of(index)
	var made := false
	while current() == index:
		var item := Recipes.result_of(index).make_instance()
		if all:
			if not _player.inventory.has_room(item, count):
				break
			_player.inventory.add(item, count)
		elif held == null:
			_hold(item, count)
		elif held.can_stack(item) and held_count + count <= item.max_stack:
			_hold(held, held_count + count)
		else:
			break
		made = true
		for slot in grid.capacity:
			grid.remove_at(slot)
		if not all:
			break
	if made:
		Sfx.play(self, "equip")
	elif all:
		_player.notified.emit("Túi đồ đã đầy")


## Xếp nguyên liệu của một công thức lên lưới; bấm lần nữa thì xếp thêm một phần.
func fill(index: int) -> void:
	if current() != index:
		stow()
	if not _can_afford(index):
		return
	var pattern := Recipes.pattern_of(index)
	if current() == index:
		# Hình người chơi tự xếp có thể nằm lệch, nên thêm vào đúng các ô đang có đồ.
		for slot in grid.capacity:
			if grid.item_at(slot):
				_move_one(grid.item_at(slot).id, slot)
		return
	for slot in pattern.size():
		if pattern[slot]:
			_move_one(pattern[slot], slot)


func _move_one(id: StringName, slot: int) -> void:
	var item := Recipes.item_of(id)
	if grid.count_at(slot) < item.max_stack and _player.inventory.take(item, 1) == 1:
		grid.put_at(slot, item, 1)


# Chỉ tính đồ trong túi: đồ trên lưới là phần đã xếp cho lần làm này.
func _can_afford(index: int) -> bool:
	var cost := Recipes.cost_of(index)
	for id in cost:
		if _player.inventory.total_of(Recipes.item_of(id)) < cost[id]:
			return false
	return true


func _process(delta: float) -> void:
	if visible and _reaction != Chemistry.Reaction.NONE:
		_reaction_left -= delta
		_warn()
		if _reaction_left <= 0.0:
			_react()
	if held:
		_cursor.global_position = get_global_mouse_position() - _cursor.size / 2.0


## Chất kỵ nhau đang nằm chung trên lưới, xem Chemistry.
func reaction() -> Chemistry.Reaction:
	return _reaction


func _check_reaction() -> void:
	var items: Array[ItemData] = []
	for slot in grid.capacity:
		if grid.item_at(slot):
			items.append(grid.item_at(slot))
	var found := Chemistry.reaction_of(items)
	if found == _reaction:
		return
	_reaction = found
	_reaction_left = Chemistry.REACTION_SECONDS
	_hint.remove_theme_color_override("font_color")
	_hint.text = HINT
	if found != Chemistry.Reaction.NONE:
		_hint.add_theme_color_override("font_color", Color(1.0, 0.35, 0.3))
		Sfx.play(self, "wrong")
		_warn()


func _warn() -> void:
	_hint.text = "%s! Còn %d giây" % [Chemistry.WARNINGS[_reaction], ceili(maxf(_reaction_left, 0.0))]


# Các chất tham gia phản ứng mất hết, đồ khác trả về túi.
func _react() -> void:
	var happened := _reaction
	for slot in grid.capacity:
		if grid.item_at(slot) and grid.item_at(slot).hazards:
			grid.remove_at(slot, grid.count_at(slot))
	_player.close_menus()
	var is_gas := happened == Chemistry.Reaction.TOXIC_GAS
	var data: ThrowableData = load("res://resources/items/%s.tres" % ("grenade_gas" if is_gas else "molotov")).duplicate()
	data.radius = 2.5
	data.seconds = 8.0
	HazardZone.create(_player.get_parent(), _player.global_position, HazardZone.Kind.GAS if is_gas else HazardZone.Kind.FIRE, data, _player)
	_player.notified.emit("Khí độc bốc lên, chạy ra chỗ thoáng!" if happened == Chemistry.Reaction.TOXIC_GAS else "Hỗn hợp bốc cháy, lùi ra!")


func _hold(item: ItemData, count: int) -> void:
	held = item if count > 0 else null
	held_count = count if held else 0
	_cursor.visible = held != null
	if held:
		_cursor.show_item(held, held_count, _icons)
	_refresh()


func _refresh() -> void:
	_check_reaction()
	if not visible or _player == null:
		return
	var index := current()
	_output.show_item(Recipes.result_of(index) if index >= 0 else null, Recipes.count_of(index) if index >= 0 else 0, _icons, index >= 0)
	for i in _recipes.get_child_count():
		(_recipes.get_child(i) as Button).modulate.a = 1.0 if i == index or _can_afford(i) else 0.45


func _describe(item: ItemData) -> void:
	if _reaction == Chemistry.Reaction.NONE:
		_hint.text = item.full_text() if item else HINT


func _describe_recipe(index: int) -> void:
	var parts: PackedStringArray = []
	var cost := Recipes.cost_of(index)
	for id in cost:
		var item := Recipes.item_of(id)
		parts.append("%s %d/%d" % [item.display_name, _player.inventory.total_of(item), cost[id]])
	_hint.text = "%s cần: %s" % [Recipes.result_of(index).display_name, ", ".join(parts)]


static func _heading(words: String) -> Label:
	var label := Label.new()
	label.text = words
	return label


static func _scroll(area: Vector2) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = area
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	return scroll
