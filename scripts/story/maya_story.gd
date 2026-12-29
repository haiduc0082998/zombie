class_name MayaStory
extends Node
## Câu chuyện của Maya: dạy từng bài, dựng trại hai đêm đầu, và đêm trăng máu thứ hai thì bị cắn.
## City tạo node này; lưu và tải qua pack()/unpack().

enum Phase { ALIVE, HUNTED, DYING, GONE }

const GROUP := "maya_story"
const SCENE := "res://scenes/npcs/maya.tscn"
const CHECK_INTERVAL := 0.25
const DOOM_NIGHT := BloodMoon.EVERY_NIGHTS * 2
const DOOM_HOUR := 20.0
## Quá giờ này mà cô vẫn chưa ở cạnh người chơi (dưới hầm, trên xe) thì chuyện xảy ra ngoài tầm mắt.
const DOOM_LIMIT_HOUR := 22.0
const HUNTER_DISTANCE := 13.0
const HUNTER_HEALTH := 420.0
const BITE_DISTANCE := 1.5
## Kẻ săn không tới nổi sau chừng này giây thì con khác chồm ra ngay bên cạnh.
const HUNT_SECONDS := 22.0
const DYING_SECONDS := 17.0
const LAST_WORDS: Array[String] = [
	"Á! Nó cắn mình rồi... Đừng, đừng lại gần, vết này không cứu được đâu.",
	"Cuốn sổ... mình ghi hết trong đó. Nhấn L là thấy mình cằn nhằn bạn tiếp.",
	"Bạn giỏi hơn mình nghĩ nhiều. Giữ lấy cái trại nhé... Sống thay phần mình.",
]
const GIFTS: Dictionary[String, int] = {"medkit": 1, "antibiotics": 2, "thermometer": 1, "ammo_9mm": 30}

var maya: Maya
var phase := Phase.ALIVE
var has_talked := false
var lesson := 0
## Không muốn học nữa: không hiện việc cần làm, vẫn hỏi được.
var is_silent := false

var _city: City
var _clock: WorldClock
var _spawner: ZombieSpawner
var _built: Array[int] = []
var _hunter: Zombie
var _phase_seconds := 0.0
var _check_left := 0.0
var _lines: Array[String] = []
var _line_left := 0.0
var _line := ""
var _introduced := -1
var _has_warned := false
var _saved_place := Transform3D()
var _was_waiting := false


func _init() -> void:
	name = "MayaStory"


func setup(city: City, clock: WorldClock, spawner: ZombieSpawner) -> void:
	_city = city
	_clock = clock
	_spawner = spawner


func _ready() -> void:
	add_to_group(GROUP)
	_clock.hour_passed.connect(func(_day: int, _hour: int) -> void: build_due())


# --- Cho giao diện ---

func day() -> int:
	return _clock.day


func hour() -> float:
	return _clock.hour


func is_alive() -> bool:
	return phase != Phase.GONE and is_instance_valid(maya)


## Câu đang nói; rỗng nếu im lặng.
func line() -> String:
	return _line


func goal() -> String:
	if phase != Phase.ALIVE or is_silent or lesson >= Lessons.count() or _introduced != lesson:
		return ""
	return Lessons.LIST[lesson][2]


func current_say() -> String:
	if phase == Phase.DYING:
		return LAST_WORDS[-1]
	if is_silent or lesson >= Lessons.count() or _introduced != lesson:
		return "Mình dạy hết những gì mình biết rồi. Còn thắc mắc gì thì hỏi, mình ở ngay đây." if lesson >= Lessons.count() else "Cứ làm việc của bạn đi, cần gì thì hỏi mình."
	return Lessons.LIST[lesson][1]


func say(text: String) -> void:
	_lines.append(text)


# --- Người chơi chọn trong bảng nói chuyện ---

func on_talk() -> void:
	has_talked = true


func skip_lesson() -> void:
	if lesson < Lessons.count():
		lesson += 1


func toggle_wait() -> void:
	maya.mode = Maya.Mode.FOLLOW if maya.mode == Maya.Mode.WAIT else Maya.Mode.WAIT


# --- Diễn biến ---

func _physics_process(delta: float) -> void:
	_advance_line(delta)
	if phase == Phase.HUNTED or phase == Phase.DYING:
		_phase_seconds += delta
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_INTERVAL
	var player: Player = get_tree().get_first_node_in_group("player")
	if player == null or player.stats.is_dead or phase == Phase.GONE:
		return
	match phase:
		Phase.ALIVE:
			_live(player)
		Phase.HUNTED:
			_hunt(player)
		Phase.DYING:
			if _phase_seconds >= DYING_SECONDS:
				_finish(player, maya.global_position)


func _live(player: Player) -> void:
	if not is_instance_valid(maya) and not _bring_maya(player):
		return
	if _is_doom_time():
		_begin_hunt(player)
		return
	if maya.mode != Maya.Mode.WAIT:
		var is_working := CampPlan.is_work_time(day(), hour()) and _built.size() < CampPlan.LIST.size()
		if is_working and maya.mode == Maya.Mode.FOLLOW:
			say("Tới giờ rồi, mình ra sân dựng trại đây. Bạn qua phụ hay nghỉ cũng được.")
		maya.mode = Maya.Mode.WORK if is_working else Maya.Mode.FOLLOW
		maya.work_point = camp_center()
	if day() == DOOM_NIGHT and hour() >= 17.0 and not _has_warned:
		_has_warned = true
		say("Đêm nay lại trăng máu... Nếu mình có chuyện gì, bạn cứ chạy đi, nghe chưa?")
	_teach(player)


# Đường đi nối xong ở luồng phụ mới đặt được cô ấy.
func _bring_maya(player: Player) -> bool:
	if day() > DOOM_NIGHT or _is_too_late():
		phase = Phase.GONE
		return false
	var map := player.get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		return false
	var wanted := _saved_place.origin if _saved_place.origin != Vector3.ZERO else player.global_position - player.global_basis.z * 2.2
	var spot := NavigationServer3D.map_get_closest_point(map, wanted)
	if absf(spot.y - wanted.y) > 1.5 or spot.distance_to(wanted) > 4.0:
		if _saved_place.origin != Vector3.ZERO:
			# Chỗ cũ không còn đứng được: tới cạnh người chơi.
			_saved_place = Transform3D()
		return false
	maya = (load(SCENE) as PackedScene).instantiate()
	maya.position = spot + Vector3.UP * 0.05
	_city.add_child(maya)
	if _was_waiting:
		maya.mode = Maya.Mode.WAIT
	_mark_camp(player)
	return true


func _mark_camp(player: Player) -> void:
	var center := camp_center()
	if not player.marks.any(func(mark: Dictionary) -> bool: return mark["kind"] == MapMarks.Kind.BASE):
		player.marks.append({"kind": MapMarks.Kind.BASE, "at": Vector2(center.x, center.z)})


func _teach(player: Player) -> void:
	if lesson >= Lessons.count():
		return
	var id: StringName = Lessons.LIST[lesson][0]
	if Lessons.is_done(id, player, self):
		lesson += 1
		return
	if _introduced == lesson or not Lessons.can_start(id, self):
		return
	if _line or _lines:
		return
	_introduced = lesson
	if not is_silent:
		say(Lessons.LIST[lesson][1])


## Con cảnh sát ở hành lang đã chết, hoặc người chơi đã bỏ đi nơi khác.
func is_police_down() -> bool:
	var player: Player = get_tree().get_first_node_in_group("player")
	if player.global_position.y < 6.0:
		return true
	return not get_tree().get_nodes_in_group(Zombie.GROUP).any(func(zombie: Zombie) -> bool:
		return (zombie.scene_file_path.ends_with("police_zombie.tscn") and zombie.state != Zombie.State.DEAD
				and absf(zombie.global_position.y - player.global_position.y) < 2.0
				and zombie.global_position.distance_to(player.global_position) < 20.0))


# --- Dựng trại ---

func camp_center() -> Vector3:
	return CampPlan.center(_city.layout)


func has_built(id: StringName) -> bool:
	return _built.any(func(index: int) -> bool: return CampPlan.LIST[index][2] == id)


## Đặt mọi món đã tới giờ. Chỗ đang vướng thì giờ sau thử lại. Maya chết rồi thì thôi.
func build_due() -> void:
	if phase != Phase.ALIVE:
		return
	for index in CampPlan.LIST.size():
		if not _built.has(index) and CampPlan.is_due(index, day(), hour()) and _build(index):
			_built.append(index)


func _build(index: int) -> bool:
	var row := CampPlan.LIST[index]
	var data: BuildingData = load("res://resources/buildings/%s.tres" % row[2])
	var place := CampPlan.place_of(index, _city.layout)
	if _is_blocked(data, place, row[2] in CampPlan.THIN):
		return false
	var building: Node3D = data.scene.instantiate()
	(building.get_node("BuildingPiece") as BuildingPiece).data = data
	building.transform = place
	_city.add_child(building)
	Sfx.play_at(building, "hit_hard", place.origin + Vector3.UP * 0.5)
	_stock(row[5])
	return true


func _is_blocked(data: BuildingData, place: Transform3D, is_thin: bool) -> bool:
	var box := BoxShape3D.new()
	box.size = (data.size - Vector3(0.12, 0.3, 0.12)).max(Vector3.ONE * 0.02)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.transform = place.translated_local(Vector3.UP * (data.size.y / 2.0 + 0.1))
	query.collision_mask = 1 | 2 | 8
	return _city.get_world_3d().direct_space_state.intersect_shape(query, 8).any(func(hit: Dictionary) -> bool:
		# Rào nối góc với nhau thì chồng lên chút ít.
		return not (is_thin and BuildingPiece.find_for(hit.collider)))


func _stock(supplies: Dictionary) -> void:
	var crate := _camp_crate()
	if crate == null:
		return
	for id: String in supplies:
		crate.add((load("res://resources/items/%s.tres" % id) as ItemData).make_instance(), supplies[id])


func _camp_crate() -> Inventory:
	for storage: Node3D in get_tree().get_nodes_in_group(BaseResources.STORAGE_GROUP):
		if storage.global_position.distance_to(camp_center()) < 12.0 and not storage.is_queued_for_deletion():
			return storage.get_node("Inventory")
	return null


# --- Đêm trăng máu thứ hai ---

func _is_doom_time() -> bool:
	return BloodMoon.night_of(day(), hour()) >= DOOM_NIGHT and (hour() >= DOOM_HOUR or hour() < WorldClock.DAWN or day() > DOOM_NIGHT)


func _is_too_late() -> bool:
	return _is_doom_time() and (hour() >= DOOM_LIMIT_HOUR or hour() < DOOM_HOUR)


func _begin_hunt(player: Player) -> void:
	var is_together := (maya.global_position.distance_to(player.global_position) < 20.0
			and absf(maya.global_position.y - player.global_position.y) < 3.0 and player.vehicle == null)
	if not is_together:
		maya.mode = Maya.Mode.FOLLOW
		if _is_too_late():
			_lose_out_of_sight(player)
		return
	if _spawn_hunter(HUNTER_DISTANCE):
		phase = Phase.HUNTED
		_phase_seconds = 0.0
		maya.is_doomed = true
		say("Khoan, súng mình kẹt rồi! Có con gì đó đang lao tới...")


func _spawn_hunter(distance: float) -> bool:
	var map := maya.get_world_3d().navigation_map
	var player: Player = get_tree().get_first_node_in_group("player")
	var start := randf() * TAU
	for i in 12:
		var wanted := maya.global_position + Vector3(distance, 0, 0).rotated(Vector3.UP, start + i * TAU / 12.0)
		var spot := NavigationServer3D.map_get_closest_point(map, wanted)
		var is_fair := spot.distance_to(wanted) < 3.0 and absf(spot.y - maya.global_position.y) < 1.5
		if is_fair and (i > 8 or distance < 4.0 or not player.can_see(spot + Vector3.UP)):
			_hunter = (load("res://scenes/zombies/zombie.tscn") as PackedScene).instantiate()
			_hunter.max_health = HUNTER_HEALTH
			_hunter.make_blood()
			_hunter.position = spot
			_hunter.quarry = maya
			_city.add_child(_hunter)
			return true
	return false


func _hunt(player: Player) -> void:
	var is_ready := is_instance_valid(_hunter) and _hunter.state != Zombie.State.DEAD
	if is_ready and _hunter.global_position.distance_to(maya.global_position) <= BITE_DISTANCE:
		_bite()
		return
	if _phase_seconds >= HUNT_SECONDS * 2.0:
		_bite()
	elif _phase_seconds >= HUNT_SECONDS and (not is_ready or _hunter.global_position.distance_to(maya.global_position) > 2.0):
		# Chặn được con đầu cũng không cứu nổi: một con khác chồm ra sát bên.
		if is_ready:
			_hunter.quarry = null
		_hunter = null
		_spawn_hunter(2.2)
	if is_instance_valid(_hunter) and _hunter.state != Zombie.State.DEAD:
		_hunter.join_horde(maya.global_position)


func _bite() -> void:
	phase = Phase.DYING
	_phase_seconds = 0.0
	if is_instance_valid(_hunter) and _hunter.state != Zombie.State.DEAD:
		# Nó còn cúi xuống xác cô thêm một lúc rồi mới quay sang người chơi.
		_hunter.lunge_at(maya.global_position)
	Sfx.play_at(maya, "hit_flesh", maya.global_position + Vector3.UP, 4.0)
	Sfx.play_at(maya, "hurt", maya.global_position + Vector3.UP, 2.0)
	maya.fall()
	_lines.clear()
	_line = ""
	_line_left = 0.0
	for text in LAST_WORDS:
		say(text)


func _lose_out_of_sight(player: Player) -> void:
	say("(bộ đàm rè) ...chúng tràn vào rồi... cuốn sổ, nhấn L... bạn phải sống nhé...")
	var at := camp_center()
	maya.queue_free()
	_finish(player, at)


func _finish(player: Player, at: Vector3) -> void:
	phase = Phase.GONE
	if is_instance_valid(_hunter):
		_hunter.quarry = null
	var crate := _camp_crate()
	var is_near := at.distance_to(player.global_position) < 40.0
	for id: String in GIFTS:
		var item := (load("res://resources/items/%s.tres" % id) as ItemData).make_instance()
		if is_near:
			Pickup.spawn(_city, item, GIFTS[id], at + Vector3(randf_range(-0.6, 0.6), 0.3, randf_range(-0.6, 0.6)))
		elif crate == null or crate.add(item, GIFTS[id]) > 0:
			player.give(item, GIFTS[id])
	player.notebook.add_event("Maya đã mất. Đồ của cô ấy %s." % ("nằm cạnh cô" if is_near else "ở trong rương trại"), player.time_text())
	player.notified.emit("Maya đã mất. Lời dặn của cô ấy nằm trong sổ tay (L)")
	if is_instance_valid(maya) and not maya.is_queued_for_deletion():
		create_tween().tween_callback(maya.queue_free).set_delay(60.0)
		(maya.get_node("Interactable") as Node).queue_free()


# --- Lời thoại ---

func _advance_line(delta: float) -> void:
	if _line_left > 0.0:
		_line_left -= delta
		return
	_line = "" if _lines.is_empty() else _lines.pop_front()
	if _line:
		_line_left = 1.6 + _line.length() * 0.05


# --- Lưu và tải ---

func pack() -> Dictionary:
	# Lưu giữa lúc đang bị săn thì tải lại diễn lại từ đầu; đã gục thì coi như đã mất.
	var is_gone := phase in [Phase.GONE, Phase.DYING]
	return {"gone": is_gone, "talked": has_talked, "lesson": lesson, "silent": is_silent, "built": _built.duplicate(),
			"waiting": is_instance_valid(maya) and maya.mode == Maya.Mode.WAIT,
			"place": maya.global_transform if is_instance_valid(maya) else Transform3D()}


## Bản lưu cũ chưa có Maya: `state` rỗng, cô ấy tới gặp người chơi nếu chưa qua đêm định mệnh.
func unpack(state: Dictionary) -> void:
	if state.is_empty():
		return
	phase = Phase.GONE if state["gone"] else Phase.ALIVE
	has_talked = state["talked"]
	lesson = state["lesson"]
	is_silent = state["silent"]
	_built.assign(state["built"])
	_saved_place = state["place"]
	_was_waiting = state["waiting"]


## Dùng cho test: cất Maya đi để không ảnh hưởng thứ khác.
func retire() -> void:
	phase = Phase.GONE
	_lines.clear()
	if is_instance_valid(maya):
		maya.queue_free()
