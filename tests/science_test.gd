extends "res://tests/test_case.gd"
## Bàn thí nghiệm: lấy mẫu đất, đo, so sánh trước và sau khi xử lý, sổ tay ghi lại và lưu được. Cách chạy: xem README.md.


func _scene_path() -> String:
	return "res://scenes/city/city.tscn"


func _item(id: String) -> ItemData:
	return (load("res://resources/items/%s.tres" % id) as ItemData).make_instance()


func _run() -> void:
	(_room.get_node("ZombieSpawner") as ZombieSpawner).set_physics_process(false)
	for zombie in get_nodes_in_group(Zombie.GROUP):
		zombie.set_physics_process(false)
	var bag := _player.inventory
	bag.set_capacity(16)
	var lab: LabPanel = _player.get_node("HUD").lab_panel
	var book := _player.notebook

	# Đất chỉ lấy được ngoài trời.
	bag.add(_item("empty_bottle"), 2)
	_check("trong nhà không lấy được đất", not _player.take_soil(0) and bag.total_of(_item("empty_bottle")) == 2)
	_player.global_position = CampPlan.center((_room as City).layout) + Vector3.UP * 0.1
	await _frames(30)
	_player.use_slot(0)
	var soils := range(bag.capacity).map(func(slot: int) -> ItemData: return bag.item_at(slot)).filter(func(item: ItemData) -> bool: return item is SoilData)
	_check("ngoài trời lấy được một lọ đất, tốn một chai", soils.size() == 1 and bag.total_of(_item("empty_bottle")) == 1)
	_check("đất trong thành phố", (soils[0] as SoilData).place == "trong thành phố")
	var copy: SoilData = SaveGame.unpack_item(SaveGame.pack_item(soils[0]))
	_check("lưu lọ đất giữ nguyên tính chất", copy.sample() == soils[0].sample())
	var wet := (_item("soil_sample") as SoilData).from_area(Vector2i.ZERO, true)
	_check("mưa làm đất ẩm hơn", wet.moisture > (soils[0] as SoilData).moisture)

	# Đo nước trước và sau khi xử lý.
	var water := WaterSource.RAW_WATER.with_quality(Vector3(80, 90, 40))
	bag.add(water, 1)
	for slot in bag.capacity:
		if bag.item_at(slot) is WaterData:
			water = bag.item_at(slot)
	bag.add(_item("test_strips"), 2)
	var bench: Node3D = load("res://scenes/buildings/lab_bench.tscn").instantiate()
	_room.add_child(bench)
	(bench.get_node("Interactable") as Interactable).interacted.emit(_player)
	_check("nhấn E mở bàn thí nghiệm", lab.visible)
	lab.choose(water)
	_check("chưa đo thì chưa có số", "chưa đo" in lab.text())
	_check("nước không cân sấy được", lab.tool_button(&"scale").disabled and not lab.tool_button(&"tube").disabled)
	for id: StringName in [&"microscope", &"tube", &"strip", &"scale"]:
		lab.measure(id)
	_check("một mẫu là một mục trong sổ", book.entries.size() == 1 and book.entries[0]["values"].size() == 3)
	_check("đo hóa chất tốn một tờ giấy", bag.total_of(_item("test_strips")) == 1)
	_check("đo không làm mất mẫu hay đổi nước", bag.total_of(water) == 1 and water.turbidity == 80.0)
	water.filter()
	water.boil()
	lab.refresh()
	for id: StringName in [&"microscope", &"tube", &"strip"]:
		lab.measure(id)
	_check("xử lý rồi là mục mới", book.entries.size() == 2)
	var first: Dictionary = book.entries[0]["values"]
	var second: Dictionary = book.entries[1]["values"]
	_check("sau khi lọc và đun: ít vi khuẩn, bớt đục", second[&"microscope"] < first[&"microscope"] and second[&"tube"] < first[&"tube"])
	_check("bảng cho so trước và sau", "giảm" in lab.text() and "chưa xử lý" in lab.text())
	water.microbes = 50.0
	lab.refresh()
	lab.measure(&"strip")
	_check("hết giấy thử thì không đo được", "Hết giấy thử" in lab.text() and book.entries.size() == 2)

	# Thức ăn ôi dần thì vi khuẩn tăng trước khi thấy bằng mắt.
	var fresh := _item("bread") as FoodData
	var old := _item("bread") as FoodData
	old.freshness = 60.0
	_check("bánh để lâu nhiều vi khuẩn hơn bánh mới", LabTools.measure(&"microscope", old) > LabTools.measure(&"microscope", fresh))
	_check("vũ khí không phải là mẫu", _item("knife").sample().is_empty())

	# Sổ tay.
	_player.close_menus()
	await _press_key(KEY_L)
	var panel: NotebookPanel = _player.get_node("HUD").notebook_panel
	_check("L mở sổ tay", panel.visible and "vi khuẩn" in panel.text())
	await _press_key(KEY_L)
	_check("L đóng sổ tay", not panel.visible)
	_player.stats.illness.worsened.emit("Đau bụng")
	_check("chuyện cơ thể tự ghi vào sổ", book.entries[-1]["kind"] == LabNotebook.Kind.EVENT and "Đau bụng" in book.entries[-1]["text"])
	book.add_note("  ", "")
	book.add_note("phải lọc trước", _player.time_text())
	_check("tự ghi được, bỏ dòng trống", book.entries.size() == 4)
	book.cycle_mark(book.entries[0])
	var saved := bytes_to_var(var_to_bytes(book.pack())) as Array
	var other := LabNotebook.new()
	other.unpack(saved)
	_check("lưu và tải sổ tay", other.entries.size() == 4 and other.entries[0]["mark"] == LabNotebook.Mark.GOOD
			and other.entries[1]["values"][&"tube"] == second[&"tube"])
	for i in 60:
		book.add_note(str(i), "")
	_check("sổ không dài vô hạn", book.entries.size() == LabNotebook.MAX_ENTRIES)
