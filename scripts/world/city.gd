class_name City
extends Node3D
## Thế giới. Phần tĩnh do tools/build_city.gd dựng sẵn thành từng ô (xem ChunkStreamer);
## script này xếp các ô theo WorldLayout, giữ dữ liệu cho bản đồ nhỏ và chọn cửa bị kẹt.

const GROUP := "city"
const MAX_SEED := 99999
## Vật liệu đổi màu theo nửa sa mạc hay nửa đồng bằng.
const TERRAIN_MATERIALS: Array[String] = ["res://assets/city/street.tres", "res://assets/city/grass.tres"]

## Mỗi số một bản đồ. -1 = ngẫu nhiên mỗi lần chơi, 0 = đúng như lúc dựng.
## Chơi lại một bản đồ: thêm `-- map=12345` vào cuối lệnh chạy game.
@export var map_seed := -1
## Tỉ lệ cửa bị kẹt.
@export_range(0.0, 1.0) var jammed_ratio := 0.3

## Hình chữ nhật (x, z) của các tòa nhà.
@export var footprints: Array[Rect2] = []

var layout: WorldLayout


func _ready() -> void:
	add_to_group(GROUP)
	var data := SaveGame.take_pending()
	if data:
		map_seed = data["map"]
	_choose_seed()
	layout = WorldLayout.new(map_seed)
	_arrange()
	if data:
		# Các ô quanh chỗ này sẽ được mở ngay, nên phải đứng đúng chỗ trước.
		$Player.transform = data["player"]["transform"]
	var save := SaveGame.new()
	save.setup(self, data)
	add_child(save)
	var chunks := get_node_or_null("Chunks") as ChunkStreamer
	if chunks:
		chunks.chunk_created.connect(_jam_doors)
		chunks.chunk_created.connect(save.track)
		chunks.start(layout)
	_start_clock(save)
	if data:
		save.restore(data)
	print("Bản đồ số %d" % map_seed)
	_announce.call_deferred()


func _choose_seed() -> void:
	if map_seed >= 0:
		return
	map_seed = randi_range(1, MAX_SEED)
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("map="):
			map_seed = clampi(argument.trim_prefix("map=").to_int(), 0, MAX_SEED)


# Dời mọi thứ không nằm trong ô: người chơi, mặt đất từng vùng, điểm zombie, mặt bằng nhà.
func _arrange() -> void:
	for path in TERRAIN_MATERIALS:
		(load(path) as ShaderMaterial).set_shader_parameter("desert", layout.desert_direction)
	var player := get_node_or_null("Player") as Player
	if player:
		player.transform = layout.transform_of(WorldLayout.cell_of(player.position)) * player.transform
	for area in WorldLayout.RING:
		var ground := get_node_or_null("Ground/Area_%d_%d" % [area.x, area.y]) as Node3D
		if ground:
			ground.transform = layout.area_transform(area)
	for i in footprints.size():
		footprints[i] = layout.map_rect(footprints[i])
	var spawner := get_node_or_null("ZombieSpawner") as ZombieSpawner
	if spawner:
		spawner.arrange(layout, player.position if player else Vector3.ZERO)


func _start_clock(save: SaveGame) -> void:
	var clock := WorldClock.new()
	clock.setup($Sun, $Environment, layout.desert_direction)
	add_child(clock)
	var events := WorldEvents.new()
	events.setup(clock, get_node_or_null("ZombieSpawner"))
	add_child(events)
	var blood_moon := BloodMoon.new()
	blood_moon.setup(clock, get_node_or_null("ZombieSpawner"), events)
	add_child(blood_moon)
	var missions := Missions.new()
	missions.setup(clock, get_node_or_null("ZombieSpawner"), map_seed)
	add_child(missions)
	var ambience := Ambience.new()
	ambience.setup(clock)
	add_child(ambience)
	var base := MilitaryBase.new()
	base.setup(layout)
	add_child(base)
	var aging := ItemAging.new()
	aging.setup(clock)
	add_child(aging)
	WaterSource.place_all(self, layout)
	var story := MayaStory.new()
	story.setup(self, clock, get_node_or_null("ZombieSpawner"))
	add_child(story)
	var graphics := Graphics.new()
	graphics.setup($Sun, get_node_or_null("ZombieSpawner"))
	add_child(graphics)
	clock.hour_passed.connect(save.on_hour_passed)


func _announce() -> void:
	var player := get_node_or_null("Player") as Player
	if player:
		player.notified.emit("Bản đồ số %d" % map_seed)


# Chọn theo vị trí và số bản đồ, nên chơi lại cùng số thì vẫn là những cửa đó.
func _jam_doors(chunk: Node3D) -> void:
	var random := RandomNumberGenerator.new()
	for door: Node3D in get_tree().get_nodes_in_group("doors"):
		if not chunk.is_ancestor_of(door):
			continue
		random.seed = hash(Vector3i(door.global_position.round())) + map_seed
		if door.get("can_jam") and random.randf() < jammed_ratio:
			door.set("is_jammed", true)
