extends "res://tools/make_sounds.gd"
## Âm thanh của vũ khí hạng nặng và xe cộ. Tách riêng để chạy lại mà không đổi các tiếng cũ:
##   godot --headless --path . --script res://tools/make_war_sounds.gd


func _initialize() -> void:
	_random.seed = 21
	_save("explosion", _mix(_shot(2.4, 2.6, 0.5, 48.0, 2.6), _rubble(2.0), 0.35), 1.0)
	_save("cannon", _shot(1.5, 5.0, 0.7, 55.0, 4.0), 1.0)
	_save("rocket_launch", _mix(_shot(1.4, 7.0, 0.6, 85.0, 9.0), _whoosh(1.4, 0.25, 0.6), 1.6), 0.9)
	_save("flashbang", _mix(_shot(1.8, 9.0, 0.9, 120.0, 10.0), _ring(1.8), 0.35), 1.0)
	_save("gas_hiss", _hiss(2.5, 1.2), 0.45)
	_save("gas_burst", _mix(_hiss(0.7, 6.0), _thud(0.4, 60.0, 9.0, 0.3), 0.8), 0.85)
	_save("glass_break", _glass(0.9), 0.7)
	_save("lock_on", _tones([[1400.0, 0.0], [1400.0, 0.1], [1400.0, 0.2]], 0.4), 0.35)
	_save("helicopter", _blades(1.6), 0.8, true)
	_save("tank_engine", _motor(2.0, 15.0, 42.0, 0.9), 0.7, true)
	_save("car_engine", _motor(1.5, 32.0, 88.0, 0.4), 0.45, true)
	_save("heartbeat", _heartbeat(), 0.8)
	quit()


# Hai nhịp thình-thịch, nhịp sau nhẹ hơn. Tần số đủ cao để loa nhỏ vẫn nghe được.
func _heartbeat() -> PackedFloat32Array:
	var out := _blank(0.5)
	for knock: Array in [[0.0, 1.0], [0.2, 0.65]]:
		for i in range(int(knock[0] * RATE), out.size()):
			var t := float(i) / RATE - float(knock[0])
			out[i] += sin(TAU * (62.0 * t + 1.6 * (1.0 - exp(-t * 28.0)))) * exp(-t * 17.0) * minf(t * 250.0, 1.0) * float(knock[1])
	return out


func _ring(seconds: float) -> PackedFloat32Array:
	var out := _blank(seconds)
	for i in out.size():
		var t := float(i) / RATE
		out[i] = sin(TAU * 3100.0 * t) * exp(-t * 1.6) * minf(t * 20.0, 1.0)
	return out


func _hiss(seconds: float, decay: float) -> PackedFloat32Array:
	var out := _blank(seconds)
	var low := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var noise := _noise()
		low += (noise - low) * 0.35
		out[i] = (noise - low) * exp(-t * decay) * minf(t * 80.0, 1.0)
	return out


func _glass(seconds: float) -> PackedFloat32Array:
	var out := _hiss(seconds, 16.0)
	for piece in 22:
		var start := _random.randf_range(0.0, seconds * 0.6)
		var tone := _random.randf_range(2200.0, 6500.0)
		var gain := 0.6 * (1.0 - start / seconds)
		for i in range(int(start * RATE), mini(int((start + 0.15) * RATE), out.size())):
			var t := float(i) / RATE - start
			out[i] += sin(TAU * tone * t) * exp(-t * 38.0) * gain
	return out


# Cánh quạt chém gió: tiếng phành phạch 10 nhịp mỗi giây trên nền tua-bin rít.
func _blades(seconds: float) -> PackedFloat32Array:
	var out := _blank(seconds + LOOP_BLEND)
	var low := 0.0
	for i in out.size():
		var t := float(i) / RATE
		low += (_noise() - low) * 0.09
		var beat := fposmod(t * 10.0, 1.0)
		out[i] = (low * 3.0 + sin(TAU * 60.0 * t) * 0.7) * exp(-beat * 5.0) + low * 0.5 + sin(TAU * 1250.0 * t) * 0.03
	return out


# Động cơ nổ: `rate` nhịp mỗi giây, `grit` là độ sạn của tiếng xích và ống xả.
func _motor(seconds: float, rate: float, tone: float, grit: float) -> PackedFloat32Array:
	var out := _blank(seconds + LOOP_BLEND)
	var low := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var stroke := pow(1.0 - fposmod(t * rate, 1.0), 2.0)
		low += (_noise() - low) * 0.12
		out[i] = stroke * (sin(TAU * tone * t) + low * 2.5 * grit) + 0.35 * sin(TAU * tone * 0.5 * t) + low * grit * 0.5
	return out
