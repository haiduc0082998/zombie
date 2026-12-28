extends "res://tests/test_case.gd"
## Bàn chế tạo: công thức, cầm đặt đồ bằng chuột, sổ công thức, trả đồ khi đóng.
## Cách chạy: xem README.md.

var _panel: CraftingPanel


func _run() -> void:
	_panel = _player.get_node("HUD/CraftingPanel")
	_test_recipes()
	await _test_table()
	await _test_mouse()
	await _test_book()
	await _test_closing()


func _item(id: StringName) -> ItemData:
	return Recipes.item_of(id)


func _cells(rows: Array) -> Array[StringName]:
	var result: Array[StringName] = []
	for row: String in rows:
		for letter in row:
			result.append(Recipes.KEYS.get(letter, &""))
	return result


func _made(rows: Array) -> StringName:
	var index := Recipes.find(_cells(rows))
	return Recipes.LIST[index][0] if index >= 0 else &""


func _test_recipes() -> void:
	var broken: PackedStringArray = []
	for i in Recipes.LIST.size():
		if not ResourceLoader.exists(Recipes.ITEM_PATH % Recipes.LIST[i][0]) or Recipes.find(Recipes.pattern_of(i)) != i:
			broken.append(str(Recipes.LIST[i][0]))
	_check("%d công thức đều có món thật, không trùng hình nhau [%s]" % [Recipes.LIST.size(), " ".join(broken)], broken.is_empty())
	_check("xếp lệch chỗ vẫn nhận ra", _made(["   ", "  S", "  W"]) == &"knife")
	_check("lật ngang vẫn nhận ra", _made(["SS ", "WS ", "W  "]) == &"axe")
	_check("sai hình thì không ra gì", _made(["S  ", " W ", "   "]) == &"" and _made(["   ", "   ", "   "]) == &"")


func _test_table() -> void:
	var table: Node3D = (load("res://scenes/buildings/crafting_table.tscn") as PackedScene).instantiate()
	_room.add_child(table)
	table.global_position = _player.global_position + Vector3(0, 0, -1.3)
	_player.rotation.y = 0.0
	await _look_at(table.global_position + Vector3.UP * 0.9)
	await _press_interact()
	_check("nhấn E mở bàn chế tạo", _panel.visible and not _player.can_open_menu())
	await _press_key(KEY_E)
	_check("nhấn E lần nữa thì đóng", not _panel.visible)
	_check("dựng được từ bảng xây", _player.builder.catalog.any(func(data: BuildingData) -> bool: return data.id == &"crafting_table"))
	table.queue_free()


func _bag_slot(slot: int) -> Control:
	return _panel._bag_view.get_child(slot)


func _grid_slot(slot: int) -> Control:
	return _panel._grid_view.get_child(slot)


func _test_mouse() -> void:
	var bag := _player.inventory
	bag.unpack([])
	bag.add(_item(&"scrap"), 5)
	bag.add(_item(&"wood"), 2)
	_player.open_crafting()
	await _frames(5)
	await _click(_bag_slot(0), MOUSE_BUTTON_LEFT)
	_check("chuột trái cầm cả chồng", _panel.held == _item(&"scrap") and _panel.held_count == 5 and bag.item_at(0) == null)
	await _click(_grid_slot(1), MOUSE_BUTTON_RIGHT)
	await _click(_grid_slot(4), MOUSE_BUTTON_RIGHT)
	_check("chuột phải đặt từng món vào lưới", _panel.held_count == 3 and _panel.grid.count_at(1) == 1 and _panel.grid.count_at(4) == 1)
	await _click(_bag_slot(0), MOUSE_BUTTON_LEFT)
	_check("đặt phần còn lại vào ô trống trong túi", _panel.held == null and bag.count_at(0) == 3)
	await _click(_bag_slot(1), MOUSE_BUTTON_RIGHT)
	_check("chuột phải cầm một nửa", _panel.held == _item(&"wood") and _panel.held_count == 1)
	await _click(_grid_slot(7), MOUSE_BUTTON_LEFT)
	_check("đủ hình thì hiện dao rựa", _panel.current() >= 0 and Recipes.LIST[_panel.current()][0] == &"machete")
	await _click(_panel._output, MOUSE_BUTTON_LEFT)
	_check("lấy món làm ra, nguyên liệu mất", _panel.held and _panel.held.id == &"machete" and _panel.grid.is_empty())
	await _click(_bag_slot(0), MOUSE_BUTTON_LEFT)
	_check("bấm lên món khác thì đổi chỗ", bag.item_at(0).id == &"machete" and _panel.held == _item(&"scrap") and _panel.held_count == 3)
	_player._close_menus()


func _test_book() -> void:
	var bag := _player.inventory
	bag.unpack([])
	bag.add(_item(&"scrap"), 10)
	bag.add(_item(&"bandage"), 3)
	_player.open_crafting()
	await _frames(5)
	var mask := range(Recipes.LIST.size()).filter(func(i: int) -> bool: return Recipes.LIST[i][0] == &"mask")[0] as int
	await _click(_panel._recipes.get_child(mask), MOUSE_BUTTON_LEFT)
	_check("bấm công thức thì tự xếp mặt nạ phòng độc", _panel.current() == mask and bag.total_of(_item(&"scrap")) == 7)
	_panel.fill(mask)
	_check("bấm lần nữa thì xếp thêm một phần", _panel.grid.count_at(0) == 2 and _panel.current() == mask)
	_panel.take_result(true)
	_check("làm hết một lượt, cất vào túi", bag.total_of(_item(&"mask")) == 2 and bag.total_of(_item(&"scrap")) == 4 and _panel.grid.is_empty())
	var sledge := range(Recipes.LIST.size()).filter(func(i: int) -> bool: return Recipes.LIST[i][0] == &"sledgehammer")[0] as int
	_panel.fill(sledge)
	_check("thiếu nguyên liệu thì không xếp, không mất đồ", _panel.grid.is_empty() and bag.total_of(_item(&"scrap")) == 4)
	_player._close_menus()
	for slot in bag.capacity:
		if bag.item_at(slot) == _item(&"mask"):
			_player.use_slot(slot)
			break
	_check("đeo mặt nạ vừa làm thì chống được khí độc", _player.has_gas_mask())


func _test_closing() -> void:
	var bag := _player.inventory
	bag.unpack([])
	bag.add(_item(&"wood"), 6)
	_player.open_crafting()
	_panel.press(bag, 0, MOUSE_BUTTON_LEFT)
	_panel.press(_panel.grid, 0, MOUSE_BUTTON_RIGHT)
	_check("đang bày dở", _panel.held_count == 5 and bag.is_empty())
	await _press_key(KEY_ESCAPE)
	_check("đóng bàn thì đồ về túi đủ", not _panel.visible and _panel.held == null and bag.total_of(_item(&"wood")) == 6)
	_player.open_crafting()
	_panel.press(bag, 0, MOUSE_BUTTON_LEFT)
	_check("lưu lúc đang cầm đồ thì đồ vẫn trong bản lưu", _player.pack()["bag"].size() == 1)
	_panel.press(bag, 0, MOUSE_BUTTON_LEFT)
	for slot in bag.capacity:
		bag.put_at(slot, _item(&"mask"), 1)
	var before := Pickup.spawned.size()
	await _press_key(KEY_ESCAPE)
	_check("túi đầy thì đồ đang cầm rơi ra sàn", Pickup.spawned.size() == before + 1 and Pickup.spawned[-1].count == 6)
