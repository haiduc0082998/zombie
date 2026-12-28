extends SceneTree
## Tổng hợp mọi âm thanh của game vào assets/sounds/, không dùng file thu sẵn. Sửa công thức rồi chạy lại:
##   godot --headless --path . --script res://tools/make_sounds.gd
## Chỉ ghi vài tiếng: thêm `-- tên_tiếng` vào cuối.
## Mỗi tiếng là một mảng mẫu -1..1; _save() chỉnh về cùng độ lớn đỉnh rồi ghi 16 bit.

const RATE := 22050
const PATH := "res://assets/sounds/%s.res"
## Đoạn đầu và cuối trộn vào nhau để tiếng lặp không bị lụp bụp.
const LOOP_BLEND := 0.4

var _random := RandomNumberGenerator.new()


func _initialize() -> void:
	_random.seed = 7
	DirAccess.make_dir_recursive_absolute("res://assets/sounds")
	_guns()
	_impacts()
	_voices()
	_interface()
	_loops()
	# Thêm tiếng mới ở cuối để các tiếng cũ không đổi theo bộ ngẫu nhiên.
	_save("cough", _cough(), 0.6)
	quit()


func _guns() -> void:
	_save("shot_pistol", _shot(0.35, 26.0, 0.5, 150.0, 14.0), 0.85)
	_save("shot_rifle", _shot(0.5, 17.0, 0.62, 115.0, 10.0), 0.95)
	_save("shot_shotgun", _shot(0.7, 11.0, 0.4, 80.0, 7.0), 1.0)
	_save("shot_sniper", _shot(1.1, 7.0, 0.55, 70.0, 5.0), 1.0)
	_save("shot_suppressed", _shot(0.18, 38.0, 0.16, 190.0, 30.0), 0.4)
	_save("dry_fire", _clicks([0.0], 2600.0, 0.06), 0.4)
	_save("reload", _clicks([0.0, 0.28, 0.75, 0.86], 1500.0, 1.0), 0.5)


func _impacts() -> void:
	_save("swing", _whoosh(0.26, 0.1, 0.35), 0.4)
	_save("hit_flesh", _thud(0.22, 95.0, 24.0, 0.12), 0.7)
	_save("hit_hard", _thud(0.18, 210.0, 32.0, 0.4), 0.6)
	_save("door_open", _creak(0.55), 0.4)
	_save("door_bang", _thud(0.45, 70.0, 11.0, 0.25), 0.9)
	_save("smash", _rubble(0.8), 0.9)
	_save("container", _mix(_creak(0.35), _thud(0.35, 130.0, 20.0, 0.2), 0.6), 0.45)
	_save("land", _thud(0.25, 80.0, 18.0, 0.15), 0.6)
	_save("crash", _thud(0.9, 45.0, 5.0, 0.2), 1.0)
	for i in 3:
		_save("step_%d" % i, _thud(0.12, 105.0 + i * 14.0, 42.0, 0.22 + i * 0.05), 0.3)


func _voices() -> void:
	for i in 3:
		_save("groan_%d" % i, _growl(1.5 + i * 0.25, 78.0 + i * 13.0, 62.0 + i * 9.0, 0.25), 0.6)
	_save("attack", _growl(0.55, 105.0, 150.0, 0.4), 0.75)
	_save("zombie_death", _growl(1.0, 125.0, 48.0, 0.4), 0.7)
	_save("scream", _growl(1.3, 430.0, 640.0, 0.45), 0.95)
	_save("hurt", _growl(0.28, 170.0, 115.0, 0.15), 0.6)


func _interface() -> void:
	_save("pickup", _tones([[520.0, 0.0], [780.0, 0.06]], 0.18), 0.3)
	_save("coin", _tones([[1250.0, 0.0], [1680.0, 0.07]], 0.3), 0.3)
	_save("beep", _tones([[1000.0, 0.0]], 0.08), 0.25)
	_save("wrong", _tones([[220.0, 0.0], [180.0, 0.15]], 0.4), 0.4)
	_save("unlock", _mix(_tones([[700.0, 0.0], [1050.0, 0.12]], 0.4), _clicks([0.3, 0.5], 900.0, 0.8), 0.8), 0.5)
	_save("mission", _tones([[523.0, 0.0], [659.0, 0.13], [784.0, 0.26]], 0.7), 0.35)
	_save("radio", _radio(), 0.35)
	_save("eat", _clicks([0.0, 0.16, 0.33], 700.0, 0.45), 0.35)
	_save("equip", _whoosh(0.22, 0.05, 0.2), 0.35)


func _loops() -> void:
	_save("rain", _wash(4.0, 0.55, 0.12, 0.0), 0.5, true)
	_save("wind", _wash(6.0, 0.05, 0.006, 0.7), 0.6, true)
	_save("night", _crickets(4.0), 0.3, true)
	_save("fire", _crackle(3.0), 0.5, true)
	_save("generator", _engine(1.5), 0.55, true)
	_save("thunder", _thunder(), 1.0)


# --- Công thức ---

func _blank(seconds: float) -> PackedFloat32Array:
	var samples := PackedFloat32Array()
	samples.resize(int(seconds * RATE))
	return samples


func _noise() -> float:
	return _random.randf_range(-1.0, 1.0)


# Tiếng nổ: nhiễu tắt nhanh, lọc tối dần, cộng một cú dội trầm.
func _shot(seconds: float, decay: float, brightness: float, thump: float, thump_decay: float) -> PackedFloat32Array:
	var out := _blank(seconds)
	var low := 0.0
	var phase := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var open := brightness * exp(-t * decay * 0.5) + 0.03
		low += (_noise() - low) * open
		phase += TAU * thump * (0.45 + 0.55 * exp(-t * 30.0)) / RATE
		out[i] = tanh((low * exp(-t * decay) * 2.2 + sin(phase) * exp(-t * thump_decay) * 0.9) * 1.6)
	return out


func _thud(seconds: float, pitch: float, decay: float, grit: float) -> PackedFloat32Array:
	var out := _blank(seconds)
	var low := 0.0
	var phase := 0.0
	for i in out.size():
		var t := float(i) / RATE
		low += (_noise() - low) * 0.25
		phase += TAU * pitch * (0.6 + 0.4 * exp(-t * 25.0)) / RATE
		out[i] = sin(phase) * exp(-t * decay) + low * grit * 3.0 * exp(-t * decay * 1.8)
	return out


func _clicks(times: Array, pitch: float, seconds: float) -> PackedFloat32Array:
	var out := _blank(seconds)
	for start: float in times:
		var tone := pitch * _random.randf_range(0.85, 1.15)
		for i in range(int(start * RATE), out.size()):
			var t := float(i) / RATE - start
			if t > 0.09:
				break
			out[i] += (sin(TAU * tone * t) * 0.5 + _noise() * 0.6) * exp(-t * 75.0)
	return out


func _whoosh(seconds: float, from: float, to: float) -> PackedFloat32Array:
	var out := _blank(seconds)
	var low := 0.0
	var lower := 0.0
	for i in out.size():
		var part := float(i) / out.size()
		low += (_noise() - low) * lerpf(from, to, sin(part * PI))
		lower += (low - lower) * 0.05
		out[i] = (low - lower) * pow(sin(part * PI), 2.0)
	return out


func _creak(seconds: float) -> PackedFloat32Array:
	var out := _blank(seconds)
	var phase := 0.0
	for i in out.size():
		var part := float(i) / out.size()
		phase += (75.0 + 60.0 * part + 18.0 * sin(part * 31.0)) / RATE
		var pulse := pow(1.0 - fposmod(phase, 1.0), 6.0)
		out[i] = (pulse * sin(TAU * 620.0 * i / RATE) + _noise() * 0.05) * sin(part * PI)
	return out


func _rubble(seconds: float) -> PackedFloat32Array:
	var out := _thud(seconds, 60.0, 9.0, 0.5)
	for piece in 14:
		var start := _random.randf_range(0.03, seconds * 0.7)
		var tone := _random.randf_range(180.0, 700.0)
		var gain := 0.5 * (1.0 - start / seconds)
		for i in range(int(start * RATE), mini(int((start + 0.08) * RATE), out.size())):
			var t := float(i) / RATE - start
			out[i] += (sin(TAU * tone * t) * 0.6 + _noise() * 0.4) * exp(-t * 60.0) * gain
	return out


# Giọng gầm: xung cổ họng rung không đều đi qua hai dải cộng hưởng như khoang miệng.
func _growl(seconds: float, from: float, to: float, breath: float) -> PackedFloat32Array:
	var out := _blank(seconds)
	var phase := 0.0
	var wobble := 0.0
	var bands: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
	for i in out.size():
		var part := float(i) / out.size()
		var t := float(i) / RATE
		wobble += (_noise() - wobble) * 0.002
		var pitch := lerpf(from, to, part) * (1.0 + wobble * 2.5 + 0.05 * sin(TAU * 5.5 * t))
		phase = fposmod(phase + pitch / RATE, 1.0)
		var source := (1.0 - 2.0 * phase) * (0.75 + 0.25 * sin(TAU * 23.0 * t)) + _noise() * breath
		var voice := 0.0
		var centers := [lerpf(480.0, 640.0, sin(part * PI)) + from * 0.6, 1150.0 + from]
		for b in 2:
			var f := 2.0 * sin(PI * minf(centers[b], RATE / 7.0) / RATE)
			var band := bands[b]
			band.x += f * band.y
			band.y += f * (source - band.x - 0.28 * band.y)
			bands[b] = band
			voice += band.y * (1.0 if b == 0 else 0.45)
		out[i] = tanh(voice * 0.9) * minf(part * 9.0, 1.0) * pow(1.0 - part, 0.8)
	return out


## Hai tiếng ho liền nhau.
func _cough() -> PackedFloat32Array:
	var first := _growl(0.3, 210.0, 120.0, 1.6)
	var second := _growl(0.38, 190.0, 100.0, 1.8)
	var out := _blank(0.8)
	for i in first.size():
		out[i] += first[i]
	var start := int(0.36 * RATE)
	for i in second.size():
		out[start + i] += second[i] * 0.8
	return out


func _tones(notes: Array, seconds: float) -> PackedFloat32Array:
	var out := _blank(seconds)
	for note: Array in notes:
		for i in range(int(note[1] * RATE), out.size()):
			var t: float = float(i) / RATE - note[1]
			out[i] += (sin(TAU * note[0] * t) + 0.25 * sin(TAU * note[0] * 2.0 * t)) * exp(-t * 14.0) * minf(t * 400.0, 1.0)
	return out


func _radio() -> PackedFloat32Array:
	var out := _blank(0.9)
	var low := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var part := t / 0.9
		low += (_noise() - low) * 0.4
		var tone := sin(TAU * 880.0 * t) * (1.0 if fposmod(t, 0.22) < 0.1 and t < 0.44 else 0.0)
		out[i] = low * 0.5 * (1.0 - part) + tone * 0.35
	return out


# Mưa, gió: nhiễu lọc giữa hai tần số, `gust` là độ lên xuống.
func _wash(seconds: float, high: float, cut: float, gust: float) -> PackedFloat32Array:
	var out := _blank(seconds + LOOP_BLEND)
	var low := 0.0
	var lower := 0.0
	for i in out.size():
		var t := float(i) / RATE
		low += (_noise() - low) * high
		lower += (low - lower) * cut
		out[i] = (low - lower) * (1.0 - gust * (0.5 + 0.5 * sin(TAU * t / seconds * 2.0)))
	return out


func _crickets(seconds: float) -> PackedFloat32Array:
	var out := _blank(seconds + LOOP_BLEND)
	for voice in 3:
		var tone := 3900.0 + voice * 370.0
		var rate := 1.0 + voice * 0.25
		for i in out.size():
			var t := float(i) / RATE
			var chirp := fposmod(t * rate + voice * 0.31, 1.0)
			if chirp < 0.32:
				out[i] += sin(TAU * tone * t) * pow(sin(chirp / 0.32 * PI), 2.0) * maxf(sin(TAU * 28.0 * t), 0.0) / (voice + 1.5)
	return out


func _crackle(seconds: float) -> PackedFloat32Array:
	var out := _wash(seconds, 0.12, 0.02, 0.2)
	for pop in 34:
		var start := _random.randi_range(0, out.size() - 800)
		var gain := _random.randf_range(0.2, 0.9)
		for i in 500:
			out[start + i] += _noise() * exp(-i / 60.0) * gain
	return out


func _engine(seconds: float) -> PackedFloat32Array:
	var out := _blank(seconds + LOOP_BLEND)
	var low := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var stroke := pow(1.0 - fposmod(t * 24.0, 1.0), 3.0)
		low += (_noise() - low) * 0.2
		out[i] = stroke * (sin(TAU * 72.0 * t) + low * 1.5) + 0.3 * sin(TAU * 48.0 * t)
	return out


func _thunder() -> PackedFloat32Array:
	var out := _blank(3.6)
	var low := 0.0
	var lower := 0.0
	var roll := 0.0
	for i in out.size():
		var t := float(i) / RATE
		roll += (_noise() - roll) * 0.0008
		low += (_noise() - low) * (0.02 + 0.2 * exp(-t * 5.0))
		lower += (low - lower) * 0.002
		out[i] = tanh((low - lower) * (1.0 + roll * 25.0) * exp(-t * 1.1) * minf(t * 60.0, 1.0) * 5.0)
	return out


func _mix(first: PackedFloat32Array, second: PackedFloat32Array, gain: float) -> PackedFloat32Array:
	var out := first.duplicate()
	if second.size() > out.size():
		out.resize(second.size())
	for i in second.size():
		out[i] += second[i] * gain
	return out


# --- Ghi file ---

func _save(id: String, samples: PackedFloat32Array, peak: float, loops := false) -> void:
	var wanted := OS.get_cmdline_user_args()
	if not wanted.is_empty() and id not in wanted:
		return
	if loops:
		samples = _seamless(samples)
	else:
		# Tắt hẳn ở cuối để không có tiếng lụp.
		var tail := mini(400, samples.size())
		for i in tail:
			samples[samples.size() - 1 - i] *= float(i) / tail
	var highest := 0.0001
	for value in samples:
		highest = maxf(highest, absf(value))
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(samples[i] / highest * peak * 32000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	if loops:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = samples.size()
	ResourceSaver.save(stream, PATH % id, ResourceSaver.FLAG_COMPRESS)


func _seamless(samples: PackedFloat32Array) -> PackedFloat32Array:
	var blend := int(LOOP_BLEND * RATE)
	var length := samples.size() - blend
	var out := samples.slice(0, length)
	for i in blend:
		var part := float(i) / blend
		out[i] = samples[i] * sqrt(part) + samples[length + i] * sqrt(1.0 - part)
	return out
