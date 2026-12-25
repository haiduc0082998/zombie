extends "res://tests/test_case.gd"
## Âm thanh: file tổng hợp không méo, không lụp bụp, và các hành động có gọi tiếng. Cách chạy: xem README.md.

const SOUNDS := "res://assets/sounds"


func _scene_path() -> String:
	return "res://scenes/city/city.tscn"


func _run() -> void:
	(_room.get_node("ZombieSpawner") as ZombieSpawner).set_physics_process(false)
	# Zombie và kẻ cướp sẵn trong thành phố rên, bắn bất chợt sẽ làm sai phép đếm tiếng.
	for group: String in [Zombie.GROUP, Raider.GROUP]:
		for body in get_nodes_in_group(group):
			body.set_physics_process(false)
	_test_waves()
	_test_names()
	await _test_playback()
	_test_ambience()


func _test_waves() -> void:
	var bad: PackedStringArray = []
	var files := DirAccess.get_files_at(SOUNDS)
	for file in files:
		var stream: AudioStreamWAV = load("%s/%s" % [SOUNDS, file.trim_suffix(".remap")])
		var data := stream.data
		var count := data.size() / 2
		var peak := 0.0
		var total := 0.0
		var energy := 0.0
		var before := 0.0
		var jump := 0.0
		for i in count:
			var value := data.decode_s16(i * 2) / 32768.0
			peak = maxf(peak, absf(value))
			total += value
			energy += value * value
			jump = maxf(jump, absf(value - before))
			before = value
		var first := data.decode_s16(0) / 32768.0
		var last := data.decode_s16((count - 1) * 2) / 32768.0
		# Chỗ nối không được nhảy mạnh hơn hai mẫu liền nhau bất kỳ trong chính tiếng đó.
		var is_loop := stream.loop_mode == AudioStreamWAV.LOOP_FORWARD
		var loudness := sqrt(energy / count)
		var is_smooth := absf(first - last) <= jump if is_loop else absf(last) < 0.01
		if peak < 0.1 or peak > 0.99 or absf(total / count) > 0.03 or loudness < 0.005 or not is_smooth:
			bad.append("%s(đỉnh %.2f, lệch %.3f, to %.3f, nối %.2f)" % [file, peak, total / count, loudness, first - last])
	_check("%d tiếng: đủ to, không méo, không lệch, nối êm [%s]" % [files.size(), " ".join(bad)], files.size() >= 40 and bad.is_empty())


# Tên gọi sai thì chỉ lộ ra lúc chơi, nên dò hết trong code.
func _test_names() -> void:
	var pattern := RegEx.create_from_string("Sfx\\.(?:play|play_at|play\\.bind|loop_on)\\([\\w.]+, \"([a-z_]+)(%d)?\"")
	var missing: PackedStringArray = []
	var found := 0
	for path in _scripts("res://scripts"):
		for hit in pattern.search_all(FileAccess.get_file_as_string(path)):
			found += 1
			if not ResourceLoader.exists(Sfx.PATH % (hit.get_string(1) + ("0" if hit.get_string(2) else ""))):
				missing.append(hit.get_string(1))
	for file in DirAccess.get_files_at("res://resources/items"):
		var gun := load("res://resources/items/" + file.trim_suffix(".remap")) as WeaponData
		if gun and not ResourceLoader.exists(Sfx.PATH % Sfx.shot_id(gun)):
			missing.append(gun.id)
	_check("mọi tiếng được gọi đều có file, %d chỗ gọi [%s]" % [found, " ".join(missing)], found > 20 and missing.is_empty())


func _scripts(folder: String) -> PackedStringArray:
	var result: PackedStringArray = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			result.append(folder + "/" + file)
	for child in DirAccess.get_directories_at(folder):
		result.append_array(_scripts(folder + "/" + child))
	return result


func _is_playing(id: String) -> bool:
	for child in root.get_children():
		if (child is AudioStreamPlayer or child is AudioStreamPlayer3D) and child.get("stream") == Sfx.stream(id):
			return true
	return false


func _test_playback() -> void:
	var pistol: WeaponData = load("res://resources/items/pistol.tres").make_instance()
	pistol.rounds_loaded = 2
	_player.weapon.toggle(pistol)
	_player.weapon.try_fire()
	await process_frame
	_check("bắn thì có tiếng súng", _is_playing("shot_pistol"))
	pistol.attach(load("res://resources/items/suppressor.tres"))
	_check("gắn giảm thanh thì đổi tiếng", Sfx.shot_id(pistol) == "shot_suppressed")
	_player.stats.take_damage(1.0)
	await process_frame
	_check("bị đánh thì có tiếng", _is_playing("hurt"))
	for i in 60:
		Sfx.play(_player, "beep")
	_check("quá nhiều tiếng thì bỏ bớt", Sfx._playing <= Sfx.MAX_PLAYING)
	await _frames(150)
	_check("phát xong thì tự dọn", Sfx._playing == 0)
	Sfx.play_at(_player, "smash", _player.global_position + Vector3(200, 0, 0))
	_check("ở quá xa thì không phát", Sfx._playing == 0)


func _test_ambience() -> void:
	var clock: WorldClock = _room.get_node("WorldClock")
	var ambience: Ambience = _room.get_node("Ambience")
	clock.hour = 12.0
	clock._is_roofed = false
	_check("trưa nắng: chỉ có gió", ambience.target_db("wind") > Ambience.SILENT_DB
			and ambience.target_db("rain") == Ambience.SILENT_DB and ambience.target_db("night") == Ambience.SILENT_DB)
	clock.set_weather(WorldClock.Weather.STORM)
	clock.settle()
	var outside := ambience.target_db("rain")
	clock._is_roofed = true
	_check("bão có tiếng mưa, vào nhà thì nhỏ lại", outside > -10.0 and ambience.target_db("rain") < outside)
	clock.set_weather(WorldClock.Weather.CLEAR)
	clock.settle()
	clock.hour = 23.0
	_check("đêm quang có tiếng côn trùng", ambience.target_db("night") > Ambience.SILENT_DB)
