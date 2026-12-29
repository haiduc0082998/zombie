class_name Graphics
extends CanvasLayer
## Mức đồ họa: đổi độ nét khung 3D, bóng đổ và số zombie cùng lúc. Chữ và giao diện luôn nét.
## Ở chế độ tự động, máy đuối thì hạ một mức, dư sức lâu thì thử nâng lại. Lựa chọn nằm trong user://settings.cfg.
## City tạo node này.

signal changed

enum Level { LOWEST, LOW, MEDIUM, HIGH }

const GROUP := "graphics"
const AUTO := -1
const NAMES: Array[String] = ["Rất thấp", "Thấp", "Vừa", "Cao"]
## Mỗi mức: số hàng điểm ảnh tối đa của khung 3D (0 = theo màn hình), tầm bóng đổ (0 = tắt), cỡ ảnh bóng, phần số zombie được giữ.
const LEVELS: Array[Array] = [
	[540, 0.0, 1024, 0.5],
	[720, 20.0, 1024, 0.65],
	[900, 32.0, 2048, 0.8],
	[0, 45.0, 2048, 1.0],
]
const SECTION := "graphics"
## Đo từng đợt chừng này giây. Vừa vào game còn nạp nhiều thứ nên chờ một lúc rồi mới đo.
const SAMPLE_SECONDS := 2.0
const WARMUP_SECONDS := 6.0
## Khung hình lâu hơn mức này (mili giây) thì hạ, nhanh hơn mức kia suốt nhiều đợt thì nâng.
const SLOW_FRAME := 26.0
const FAST_FRAME := 17.5
const FAST_SAMPLES := 10

## Test đổi sang file khác.
static var settings_path := "user://settings.cfg"

## AUTO hoặc một Level do người chơi chọn.
var choice := AUTO
var level := Level.HIGH
var is_fps_shown := false

var _sun: DirectionalLight3D
var _spawner: ZombieSpawner
var _full_crowd := 0
var _frames: PackedFloat32Array = []
var _sample_left := SAMPLE_SECONDS
var _warmup_left := WARMUP_SECONDS
var _fast_samples := 0
## Mức cao nhất còn được thử; đã nâng lên mà đuối thì thôi.
var _ceiling := Level.HIGH
var _last_ticks := 0
var _fps := Label.new()


func setup(sun: DirectionalLight3D, spawner: ZombieSpawner) -> void:
	_sun = sun
	_spawner = spawner
	_full_crowd = spawner.max_alive if spawner else 0


func _ready() -> void:
	add_to_group(GROUP)
	layer = 5
	_fps.anchor_left = 1.0
	_fps.anchor_right = 1.0
	_fps.anchor_top = 0.5
	_fps.anchor_bottom = 0.5
	_fps.offset_left = -120.0
	_fps.offset_right = -10.0
	_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_fps.add_theme_color_override("font_outline_color", Color.BLACK)
	_fps.add_theme_constant_override("outline_size", 5)
	add_child(_fps)
	_load_settings()
	get_window().size_changed.connect(_apply)
	_apply()


## Card tích hợp thì bắt đầu ở mức thấp cho khỏi giật ngay từ đầu.
static func first_level() -> Level:
	var is_strong := RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU
	return Level.HIGH if is_strong or DisplayServer.get_name() == "headless" else Level.LOW


## Khung 3D vẽ nhỏ lại bao nhiêu lần để không quá `max_rows` hàng điểm ảnh.
static func scale_for(rows: int, max_rows: int) -> float:
	return 1.0 if max_rows <= 0 or rows <= max_rows else maxf(float(max_rows) / rows, 0.25)


func choose(new_choice: int) -> void:
	choice = new_choice
	_ceiling = Level.HIGH
	_warmup_left = 1.0
	_forget_samples()
	if choice != AUTO:
		level = choice as Level
	_apply()
	_save_settings()


## Tự động, rất thấp, thấp, vừa, cao, rồi quay lại.
func cycle() -> void:
	choose(AUTO if choice == Level.HIGH else choice + 1)


func show_fps(is_shown: bool) -> void:
	is_fps_shown = is_shown
	_save_settings()


func text() -> String:
	return "Tự động (%s)" % NAMES[level].to_lower() if choice == AUTO else NAMES[choice]


func _process(delta: float) -> void:
	_fps.visible = is_fps_shown
	if is_fps_shown:
		_fps.text = "%d FPS" % Engine.get_frames_per_second()
	# `delta` bị làm mượt nên đo bằng đồng hồ. Khung đầu sau khi tạm dừng thì bỏ.
	var now := Time.get_ticks_usec()
	var milliseconds := (now - _last_ticks) / 1000.0
	_last_ticks = now
	if choice != AUTO or DisplayServer.get_name() == "headless" or not get_window().has_focus() or milliseconds > 1000.0:
		return
	if _warmup_left > 0.0:
		_warmup_left -= delta
		return
	_frames.append(milliseconds)
	_sample_left -= delta
	if _sample_left <= 0.0:
		_frames.sort()
		# Bỏ qua vài khung khựng lẻ tẻ lúc nạp khu phố mới.
		judge(_frames[int(_frames.size() * 0.7)])
		_forget_samples()


## Xét một đợt đo: khung hình điển hình dài `milliseconds`.
func judge(milliseconds: float) -> void:
	if milliseconds > SLOW_FRAME:
		_fast_samples = 0
		if level > Level.LOWEST:
			level = (level - 1) as Level
			_ceiling = level
			_apply()
			_save_settings()
	elif milliseconds < FAST_FRAME:
		_fast_samples += 1
		if _fast_samples >= FAST_SAMPLES and level < _ceiling:
			_fast_samples = 0
			level = (level + 1) as Level
			_apply()
			_save_settings()
	else:
		_fast_samples = 0


func _forget_samples() -> void:
	_frames.clear()
	_sample_left = SAMPLE_SECONDS


func _apply() -> void:
	var look := LEVELS[level]
	get_window().scaling_3d_scale = scale_for(get_window().size.y, look[0])
	RenderingServer.directional_shadow_atlas_set_size(look[2], true)
	if _sun:
		_sun.shadow_enabled = look[1] > 0.0
		if look[1] > 0.0:
			_sun.directional_shadow_max_distance = look[1]
	if _spawner:
		_spawner.max_alive = roundi(_full_crowd * look[3])
	changed.emit()


func _load_settings() -> void:
	var file := ConfigFile.new()
	file.load(settings_path)
	choice = clampi(file.get_value(SECTION, "choice", AUTO), AUTO, Level.HIGH)
	level = clampi(file.get_value(SECTION, "level", first_level()), 0, Level.HIGH) as Level if choice == AUTO else choice as Level
	is_fps_shown = file.get_value(SECTION, "fps", false)


func _save_settings() -> void:
	var file := ConfigFile.new()
	file.load(settings_path)
	file.set_value(SECTION, "choice", choice)
	file.set_value(SECTION, "level", level)
	file.set_value(SECTION, "fps", is_fps_shown)
	file.save(settings_path)
