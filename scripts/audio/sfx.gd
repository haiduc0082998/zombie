class_name Sfx
extends RefCounted
## Phát âm thanh theo tên file trong assets/sounds/ (do tools/make_sounds.gd tổng hợp).
## Tiếng động này chỉ để người chơi nghe; zombie nghe qua `hear_noise`.

const PATH := "res://assets/sounds/%s.res"
## Quá số này thì bỏ qua tiếng mới, để bầy đông không làm nặng máy.
const MAX_PLAYING := 24
const HEARING_DISTANCE := 45.0

static var _playing := 0
static var _streams: Dictionary[String, AudioStream] = {}


static func stream(id: String) -> AudioStream:
	if not _streams.has(id):
		_streams[id] = load(PATH % id)
	return _streams[id]


## Tiếng trong tai người chơi: giao diện, súng cầm tay, bước chân.
static func play(from: Node, id: String, volume_db := 0.0, pitch_range := 0.0) -> void:
	if _playing >= MAX_PLAYING or not from.is_inside_tree():
		return
	var player := AudioStreamPlayer.new()
	player.volume_db = volume_db
	_begin(from, player, id, pitch_range)


## Tiếng phát ra từ một chỗ trong thế giới, càng xa càng nhỏ.
static func play_at(from: Node, id: String, at: Vector3, volume_db := 0.0, pitch_range := 0.08, reach := HEARING_DISTANCE) -> void:
	if _playing >= MAX_PLAYING or not from.is_inside_tree():
		return
	var camera := from.get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_to(at) > reach:
		return
	var player := AudioStreamPlayer3D.new()
	player.volume_db = volume_db
	player.max_distance = reach
	player.unit_size = 6.0
	player.position = at
	_begin(from, player, id, pitch_range)


## Tiếng lặp gắn vào một vật; chủ của nó tự bật tắt bằng `playing`.
static func loop_on(parent: Node3D, id: String, volume_db: float, reach: float) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.name = "Sound"
	player.stream = stream(id)
	player.volume_db = volume_db
	player.max_distance = reach
	player.unit_size = 4.0
	parent.add_child(player)
	return player


static func shot_id(gun: WeaponData) -> String:
	if gun.blast_radius > 0.0:
		return "rocket_launch"
	if gun.hides_flash():
		return "shot_suppressed"
	if gun.pellets > 1:
		return "shot_shotgun"
	if gun.damage >= 100.0:
		return "shot_sniper"
	return "shot_pistol" if gun.damage < 30.0 or gun.kind == ItemData.Kind.SIDEARM else "shot_rifle"


# Gắn vào gốc cây cảnh để tiếng vẫn trọn vẹn khi vật phát ra nó biến mất.
static func _begin(from: Node, player: Node, id: String, pitch_range: float) -> void:
	player.set("stream", stream(id))
	var pitch := 1.0 + randf_range(-pitch_range, pitch_range)
	player.set("pitch_scale", pitch)
	player.set("autoplay", true)
	_playing += 1
	player.tree_exited.connect(func() -> void: _playing -= 1)
	# Tự dọn theo độ dài chứ không chờ `finished`: máy không có loa thì tín hiệu đó không bao giờ tới.
	var seconds := stream(id).get_length() / pitch + 0.1
	player.ready.connect(func() -> void: player.create_tween().tween_callback(player.queue_free).set_delay(seconds))
	from.get_tree().root.add_child.call_deferred(player)
