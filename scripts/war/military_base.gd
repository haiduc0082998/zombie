class_name MilitaryBase
extends Node3D
## Phần sống của khu quân sự: cửa thang máy, hầm trú ẩn có đặc công zombie, xe jeep và ba boss.
## City tạo node này sau khi xếp bản đồ. Tọa độ dưới đây là tọa độ lúc dựng, đổi sang bản đồ đang chơi bằng WorldLayout.

const GROUP := "military_base"
const CENTER := Vector3(-170, 0, 170)
## Giữa bãi trống cạnh trạm kiểm soát.
const ENTRANCE := Vector3(-136, 0, 102)
const JEEPS: Array[Vector3] = [Vector3(-101.7, 0, 144), Vector3(-135.7, 0, 178)]
const DEPTH := 16.0
## Tầng thử nghiệm nằm dưới hầm trú ẩn.
const LAB_DEPTH := 26.0
## Xa hơn thế này thì ba boss đứng yên và không được vẽ.
const ACTIVE_DISTANCE := 150.0
const CHECK_INTERVAL := 0.5
## Không preload: cảnh zombie dùng tới SaveGame, SaveGame lại dùng tới script này.
const COMMANDO := "res://scenes/zombies/commando_zombie.tscn"
const COMMANDO_NAME := "Commando"
const LEADER_NAME := "Leader"

var bosses: Array[WarMachine] = []
var jeeps: Array[Jeep] = []
var bunker: Node3D
var lab: TestLab
var entrance: Node3D
## Đang ở dưới đất, kể cả ở tầng thử nghiệm.
var is_player_inside := false
var was_entered := false

var _frame := Transform3D.IDENTITY
var _layout: WorldLayout
var _check_left := 0.0
var _are_active := true
var _streamer: ChunkStreamer


func _init() -> void:
	name = "MilitaryBase"


func setup(layout: WorldLayout) -> void:
	_layout = layout
	_frame = layout.transform_of(WorldLayout.cell_of(CENTER)) * Transform3D(Basis.IDENTITY, CENTER)


func _ready() -> void:
	add_to_group(GROUP)
	entrance = load("res://scenes/city/bunker_entrance.tscn").instantiate()
	entrance.transform = _place(ENTRANCE)
	add_child(entrance)
	(entrance.get_node("Lift/Interactable") as Interactable).interacted.connect(_on_lift_down)
	bunker = load("res://scenes/city/bunker.tscn").instantiate()
	bunker.transform = _place(ENTRANCE)
	bunker.position.y = -DEPTH
	add_child(bunker)
	(bunker.get_node("Lift/Interactable") as Interactable).interacted.connect(_on_lift_up)
	(bunker.get_node("LabLift/Interactable") as Interactable).interacted.connect(_on_lab_down)
	_show_bunker(false)
	lab = load("res://scenes/city/test_lab.tscn").instantiate()
	lab.transform = _place(ENTRANCE)
	lab.position.y = -LAB_DEPTH
	add_child(lab)
	(lab.get_node("Lift/Interactable") as Interactable).interacted.connect(_on_lab_up)
	for point in JEEPS:
		var jeep := Jeep.new()
		jeep.transform = _place(point)
		add_child(jeep)
		jeeps.append(jeep)
	var tank := ArmoredBoss.new(ArmoredBoss.Model.T90)
	tank.base = _frame
	tank.node = Vector2i(1, 1)
	var carrier := ArmoredBoss.new(ArmoredBoss.Model.BTR)
	carrier.base = _frame
	carrier.node = Vector2i(2, 2)
	var helicopter := EnemyHelicopter.new()
	helicopter.make_boss(_frame.origin)
	helicopter.position = _frame * Vector3(27, 24, 0)
	bosses = [tank, carrier, helicopter]
	for boss in bosses:
		add_child(boss)
		boss.destroyed.connect(_on_boss_destroyed.bind(boss))
	_streamer = get_tree().get_first_node_in_group(ChunkStreamer.GROUP)
	if _streamer:
		_streamer.chunk_created.connect(_on_chunk_created)
		if _streamer.chunk_from(WorldLayout.cell_of(ENTRANCE)):
			_streamer.rebake_at(entrance.global_position)
	_update_activity()


func _physics_process(delta: float) -> void:
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_INTERVAL
		_update_activity()


func _place(point: Vector3) -> Transform3D:
	return _layout.transform_of(WorldLayout.cell_of(point)) * Transform3D(Basis.IDENTITY, point)


# Lối đi quanh cửa hầm chỉ cần tính lại một lần, khi ô của nó mở ra.
func _on_chunk_created(chunk: Node3D) -> void:
	if chunk == _streamer.chunk_from(WorldLayout.cell_of(ENTRANCE)):
		_streamer.rebake_at(entrance.global_position)


func _update_activity() -> void:
	var player: Player = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var is_near := not is_player_inside and player.global_position.distance_to(_frame.origin) < ACTIVE_DISTANCE
	if is_near == _are_active:
		return
	_are_active = is_near
	for boss in bosses:
		if is_instance_valid(boss):
			boss.visible = is_near
			boss.process_mode = Node.PROCESS_MODE_INHERIT if is_near else Node.PROCESS_MODE_DISABLED


func bosses_left() -> int:
	return bosses.filter(func(boss: Variant) -> bool: return is_instance_valid(boss) and not boss.is_wrecked).size()


func _on_boss_destroyed(boss: WarMachine) -> void:
	var player: Player = get_tree().get_first_node_in_group("player")
	if player:
		var left := bosses_left()
		player.notified.emit("Đã hạ %s! Hòm kỹ thuật văng ra, tìm khói xanh. %s" % [boss.display_name, "Còn %d boss." % left if left else "Căn cứ sạch boss rồi."])


# --- Hầm trú ẩn ---

func _on_lift_down(by: Node3D) -> void:
	var player := by as Player
	if player:
		player.travel(_open_bunker, func() -> Transform3D: return (bunker.get_node("Arrival") as Node3D).global_transform)


func _on_lift_up(by: Node3D) -> void:
	var player := by as Player
	if player:
		player.travel(func() -> void: is_player_inside = false,
				func() -> Transform3D:
					_show_bunker.call_deferred(false)
					return (entrance.get_node("Arrival") as Node3D).global_transform)


func _open_bunker() -> void:
	is_player_inside = true
	_show_bunker(true)
	lab.prepare()
	if not was_entered:
		was_entered = true
		for marker: Node3D in bunker.get_node("Spawns").get_children():
			_add_commando(marker.transform, marker.name.begins_with(LEADER_NAME))


func _on_lab_down(by: Node3D) -> void:
	var player := by as Player
	if player:
		player.travel(func() -> void:
			_show_bunker(false)
			lab.open(),
				func() -> Transform3D: return (lab.get_node("Arrival") as Node3D).global_transform)


func _on_lab_up(by: Node3D) -> void:
	var player := by as Player
	if player:
		player.travel(func() -> void: _show_bunker(true),
				func() -> Transform3D:
					lab.close.call_deferred()
					return (bunker.get_node("LabArrival") as Node3D).global_transform)


## Mã dịch chuyển: tới thẳng hầm hoặc phòng thí nghiệm, không cần thang máy.
func bring(player: Player, to_lab: bool) -> void:
	player.travel(func() -> void:
		_open_bunker()
		_show_bunker(not to_lab)
		if to_lab:
			lab.open()
		else:
			lab.close(),
			func() -> Transform3D: return ((lab if to_lab else bunker).get_node("Arrival") as Node3D).global_transform)


## Mã dịch chuyển: người chơi rời khỏi lòng đất.
func leave_at_once() -> void:
	if not is_player_inside:
		return
	is_player_inside = false
	_show_bunker(false)
	lab.close()


func _show_bunker(is_shown: bool) -> void:
	bunker.visible = is_shown
	bunker.process_mode = Node.PROCESS_MODE_INHERIT if is_shown else Node.PROCESS_MODE_DISABLED


## Tên đội trưởng khác lính để bản lưu biết ai là ai. Đội trưởng luôn rơi dao CO2.
func _add_commando(at: Transform3D, is_leader: bool) -> void:
	var commando: Zombie = (load(COMMANDO) as PackedScene).instantiate()
	commando.transform = at
	if is_leader:
		commando.max_health *= 1.8
		commando.rare_chance = 1.0
	bunker.add_child(commando)
	commando.name = LEADER_NAME if is_leader else COMMANDO_NAME


func commandos() -> Array[Zombie]:
	var result: Array[Zombie] = []
	for child in bunker.get_children():
		if child is Zombie and (child as Zombie).state != Zombie.State.DEAD and not child.is_queued_for_deletion():
			result.append(child)
	return result


# --- Lưu và tải ---

func pack() -> Dictionary:
	var contents := {}
	for node in bunker.find_children("*", "", true, true):
		if node.has_method("save_state") and not node is Zombie:
			var state: Variant = node.save_state()
			if state != null:
				contents[String(bunker.get_path_to(node))] = state
	return {
		"inside": is_player_inside,
		"entered": was_entered,
		"lab": lab.pack(),
		"contents": contents,
		"commandos": commandos().map(func(one: Zombie) -> Dictionary:
			return {"transform": one.transform, "leader": one.name.begins_with(LEADER_NAME)}),
		"bosses": bosses.map(func(boss: WarMachine) -> Dictionary: return boss.pack()),
		"jeeps": jeeps.map(func(jeep: Jeep) -> Dictionary: return jeep.pack()),
	}


func unpack(state: Dictionary) -> void:
	was_entered = state["entered"]
	for path: String in state["contents"]:
		var node := bunker.get_node_or_null(path)
		if node:
			node.load_state(state["contents"][path])
	for entry: Dictionary in state["commandos"]:
		_add_commando(entry["transform"], entry["leader"])
	for i in bosses.size():
		bosses[i].unpack(state["bosses"][i])
	for i in jeeps.size():
		jeeps[i].unpack(state["jeeps"][i])
	# Bản lưu cũ chưa có tầng thử nghiệm.
	if state.has("lab"):
		lab.unpack(state["lab"])
	if state["inside"]:
		is_player_inside = true
		_show_bunker(not lab.is_player_inside)
	_update_activity()
