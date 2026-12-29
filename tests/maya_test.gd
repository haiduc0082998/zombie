extends "res://tests/test_case.gd"
## Maya: đi theo, trò chuyện, bắn zombie cảnh sát, dựng trại hai đêm đầu, mất trong đêm trăng máu thứ hai.
## Cách chạy: xem README.md.

var _story: MayaStory
var _clock: WorldClock


func _scene_path() -> String:
	return "res://scenes/city/city.tscn"


func _wants_maya() -> bool:
	return true


func _wait_until(limit: int, is_done: Callable) -> bool:
	for i in limit:
		# Cướp và zombie quanh phố vẫn đánh người chơi đứng yên.
		_player.stats.health = 100.0
		if is_done.call():
			return true
		await physics_frame
	return is_done.call()


func _run() -> void:
	(_room.get_node("ZombieSpawner") as ZombieSpawner).set_physics_process(false)
	_player.stats.set_process(false)
	# Bầy trăng máu thật sẽ giết người chơi đứng yên trong lúc xem Maya; blood_moon_test lo phần đó.
	get_first_node_in_group(BloodMoon.GROUP).set_physics_process(false)
	_story = get_first_node_in_group(MayaStory.GROUP)
	_clock = _room.get_node("WorldClock")
	await _wait_until(900, func() -> bool: return is_instance_valid(_story.maya))
	_check("Maya có mặt trong căn hộ lúc bắt đầu", is_instance_valid(_story.maya)
			and _story.maya.global_position.distance_to(_player.global_position) < 5.0)
	var maya := _story.maya
	_check("không tính là thành viên cộng đồng", not maya.is_in_group(Survivor.GROUP) and not maya.is_member())
	await _wait_until(120, func() -> bool: return _story.line() != "")
	_check("cô ấy lên tiếng trước", "Maya" in _story.line() and _story.goal() != "")
	await _talk(maya)
	await _police(maya)
	await _follow(maya)
	await _camp(maya)
	await _doom(maya)


func _talk(maya: Maya) -> void:
	var talk: TalkPanel = _player.get_node("HUD").talk_panel
	_check("hội thoại không tự mở", not talk.visible)
	(maya.get_node("Interactable") as Interactable).interacted.emit(_player)
	await _frames(3)
	_check("nhấn E thì mở hội thoại", talk.visible and "Maya" in talk.text())
	var speech: Label = talk._speech
	_check("chữ chạy dần", speech.visible_characters >= 0 and speech.visible_characters < talk.text().length())
	await _press_key(KEY_SPACE)
	_check("nhấn một phím thì hiện hết chữ, chưa đóng", talk.visible and speech.visible_characters == -1)
	await _press_key(KEY_1)
	_check("phím số chọn câu hỏi", "Đánh nhau" in "".join(talk.choices()) and talk.choices().size() == Lessons.TOPICS.size() + 1)
	await _press_key(KEY_3)
	_check("trả lời đúng chuyện đã hỏi", talk.text() == Lessons.TOPICS[&"water"][1])
	await _press_key(KEY_SPACE)
	await _press_key(KEY_E)
	await _frames(30)
	_check("nói xong nhấn E thì đóng, không tự mở lại", not talk.visible)
	await _wait_until(60, func() -> bool: return _story.lesson > 0)
	_check("nói chuyện xong thì sang bài sau", _story.lesson == 1)
	await _wait_until(1200, func() -> bool: return _story.goal() != "")
	_check("bài sau có việc cần làm", "balo" in _story.goal())
	_player._set_equipped(Equipment.Slot.BACKPACK, (load("res://resources/items/backpack.tres") as ItemData).make_instance())
	await _wait_until(120, func() -> bool: return _story.lesson > 1)
	_check("đeo balo là xong bài", _story.lesson > 1)


func _police(maya: Maya) -> void:
	var police: Zombie = null
	for zombie: Zombie in get_nodes_in_group(Zombie.GROUP):
		if zombie.scene_file_path.ends_with("police_zombie.tscn") and zombie.global_position.distance_to(_player.global_position) < 20.0:
			police = zombie
	_check("có zombie cảnh sát ngoài hành lang", police != null and not _story.is_police_down())
	if police == null:
		return
	var map := maya.get_world_3d().navigation_map
	for angle in 16:
		var spot := NavigationServer3D.map_get_closest_point(map, police.global_position + Vector3(4, 0, 0).rotated(Vector3.UP, angle * TAU / 16.0))
		maya.global_position = spot + Vector3.UP * 0.05
		if spot.distance_to(police.global_position) > 2.0 and maya._has_clear_shot(police):
			break
	police.set_physics_process(false)
	_player.global_position = maya.global_position + Vector3.UP * 0.05
	var is_down: bool = await _wait_until(1500, func() -> bool: return not is_instance_valid(police) or police.state == Zombie.State.DEAD)
	_check("Maya bắn hạ zombie cảnh sát", is_down)
	_check("bài về cảnh sát tính là xong", _story.is_police_down())


func _follow(maya: Maya) -> void:
	for zombie in get_nodes_in_group(Zombie.GROUP):
		zombie.queue_free()
	_player.global_position = _story.camp_center() + Vector3.UP * 0.1
	var is_near: bool = await _wait_until(1500, func() -> bool:
		return maya.global_position.distance_to(_player.global_position) < 5.0)
	_check("xuống sân thì Maya xuống theo", is_near)
	_story.toggle_wait()
	_player.global_position += Vector3(0, 0, 12)
	await _frames(40)
	var stood := maya.global_position
	await _frames(300)
	_check("bảo đợi thì đứng yên", maya.global_position.distance_to(stood) < 0.5)
	_story.toggle_wait()
	_player.global_position = _story.camp_center() + Vector3.UP * 0.1


func _set_time(day: int, hour: float) -> void:
	_clock.day = day
	_clock.hour = hour
	_story.build_due()


func _camp(maya: Maya) -> void:
	_set_time(1, 17.5)
	_check("chưa tới tối thì chưa dựng gì", _story._built.is_empty())
	# Có người đứng ngay chỗ đặt bếp: giờ đó bỏ qua, giờ sau làm bù.
	_player.global_position = CampPlan.place_of(0, (_room as City).layout).origin + Vector3.UP * 0.05
	await _frames(5)
	_set_time(1, 18.0)
	_check("không dựng đè lên người chơi", not _story.has_built(&"campfire"))
	_player.global_position = _story.camp_center() + Vector3(0, 0.1, 25)
	await _frames(5)
	_set_time(1, 19.0)
	_check("giờ sau làm bù, có thêm rương", _story.has_built(&"campfire") and _story.has_built(&"storage_crate"))
	await _frames(40)
	_check("tối thì Maya ra chỗ dựng trại", maya.mode == Maya.Mode.WORK)
	_set_time(3, 1.0)
	await _frames(5)
	_check("sau hai đêm trại đủ %d món" % CampPlan.LIST.size(), _story._built.size() == CampPlan.LIST.size())
	_check("có bàn chế tạo và bàn thí nghiệm", _story.has_built(&"crafting_table") and get_nodes_in_group("lab_benches").size() == 1)
	var crate := _story._camp_crate()
	_check("rương có đồ dùng", crate != null and crate.total_of(load("res://resources/items/test_strips.tres")) > 0)
	var count := get_nodes_in_group(BuildingPiece.GROUP).size()
	_set_time(3, 9.0)
	_check("không dựng trùng", get_nodes_in_group(BuildingPiece.GROUP).size() == count)
	_story.unpack({})
	_check("bản lưu cũ không có Maya vẫn tải được", _story.phase == MayaStory.Phase.ALIVE)
	var state := bytes_to_var(var_to_bytes(_story.pack())) as Dictionary
	var other := MayaStory.new()
	other.unpack(state)
	_check("lưu nhớ bài học và trại", other.lesson == _story.lesson and other._built == _story._built)
	other.free()


func _doom(maya: Maya) -> void:
	_player.global_position = _story.camp_center() + Vector3.UP * 0.1
	_clock.day = 3
	_clock.hour = 21.0
	await _frames(60)
	_check("đêm trăng máu đầu Maya vẫn sống", _story.phase == MayaStory.Phase.ALIVE)
	_clock.day = 6
	_clock.hour = 19.0
	await _frames(60)
	_check("đêm 6 lúc 19 giờ chưa có gì", _story.phase == MayaStory.Phase.ALIVE)
	await _wait_until(900, func() -> bool: return maya.global_position.distance_to(_player.global_position) < 8.0)
	_clock.hour = 20.2
	var is_hunted: bool = await _wait_until(600, func() -> bool: return _story.phase == MayaStory.Phase.HUNTED)
	_check("20 giờ đêm 6 thì có con lao tới", is_hunted and _story._hunter != null)
	var is_bitten: bool = await _wait_until(3200, func() -> bool: return _story.phase == MayaStory.Phase.DYING)
	_check("Maya bị cắn", is_bitten and maya.is_fallen)
	_check("tải lại lúc này thì coi như đã mất", _story.pack()["gone"])
	await _wait_until(60, func() -> bool: return _story.line() != "")
	_check("có lời trăng trối", _story.line() == MayaStory.LAST_WORDS[0])
	var is_gone: bool = await _wait_until(1500, func() -> bool: return _story.phase == MayaStory.Phase.GONE)
	if is_instance_valid(_story._hunter):
		_story._hunter.queue_free()
	_check("Maya mất", is_gone and not _story.is_alive())
	_check("để lại đồ", get_nodes_in_group("pickups").size() > 0 or _room.find_children("*", "Pickup", true, false).size() >= MayaStory.GIFTS.size())
	_check("sổ tay ghi lại", "Maya" in _player.notebook.entries[-1]["text"])
	var talk: TalkPanel = _player.get_node("HUD").talk_panel
	_player.open_talk()
	_check("không nói chuyện được nữa", not talk.visible)

	# Lần khác: suốt đêm đó người chơi ở chỗ Maya không tới được.
	_story.phase = MayaStory.Phase.ALIVE
	_story.maya = null
	_story._saved_place = Transform3D()
	_clock.day = 6
	_clock.hour = 12.0
	await _wait_until(600, func() -> bool: return is_instance_valid(_story.maya))
	_story.maya.mode = Maya.Mode.WAIT
	_player.set_physics_process(false)
	_player.global_position += Vector3(0, 45, 0)
	_clock.hour = 20.5
	await _frames(60)
	_check("không tới được thì chờ thêm", _story.phase == MayaStory.Phase.ALIVE)
	_clock.hour = 22.1
	await _frames(60)
	_check("quá 22 giờ thì chuyện xảy ra ngoài tầm mắt", _story.phase == MayaStory.Phase.GONE)
