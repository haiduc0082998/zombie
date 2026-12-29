extends SceneTree
## Dựng các mô hình tạm (low-poly ghép khối) vào assets/. Sửa số liệu rồi chạy lại:
##   godot --headless --path . --script res://tools/make_meshes.gd
## Mỗi khối: [kích thước, vị trí, góc xoay (độ, tùy chọn)]. Súng hướng nòng về -Z.

## Alpha 0.5 = kim loại, 0 = phát sáng, xem shaders/solid.gdshader.
const STEEL := Color(0.24, 0.25, 0.28, 0.5)
const GUNMETAL := Color(0.17, 0.18, 0.2, 0.62)
const SILVER := Color(0.7, 0.72, 0.75, 0.5)
const BRASS := Color(0.8, 0.6, 0.22, 0.5)
const WOOD := Color(0.42, 0.27, 0.15)
const PLANK := Color(0.55, 0.4, 0.24)
const OLIVE := Color(0.33, 0.37, 0.24)
const DARK_OLIVE := Color(0.22, 0.25, 0.16)
const BLACK := Color(0.15, 0.15, 0.165)
## Vát cạnh: phần của cạnh ngắn nhất, và mức tối đa tính bằng mét.
const BEVEL_RATIO := 0.2
const MAX_BEVEL := 0.012
const RUST := Color(0.5, 0.33, 0.22)


func _initialize() -> void:
	var solid := ShaderMaterial.new()
	solid.shader = load("res://shaders/solid.gdshader")
	ResourceSaver.save(solid, MeshMerger.MATERIAL_PATH)
	# Chỉ dựng lại thuốc: thêm `-- medicine` vào cuối.
	_medicine()
	if OS.get_cmdline_user_args().has("medicine"):
		quit()
		return
	_chemistry()
	if OS.get_cmdline_user_args().has("chemistry"):
		quit()
		return
	_items()
	_gear_items()
	_extra_weapons()
	_named_weapons()
	_attachments()
	_ammo()
	_buildings()
	_safe()
	quit()


## Thuốc: khối tiện nhiều mặt thay cho hộp.
func _medicine() -> void:
	var white := Color(0.92, 0.92, 0.9)
	var red := Color(0.8, 0.14, 0.13)
	var antiseptic := MeshMerger.new()
	antiseptic.loft([[0.0, 0.034, 0.034], [0.006, 0.038, 0.038], [0.105, 0.038, 0.038], [0.13, 0.016, 0.016], [0.142, 0.015, 0.015]], Color(0.42, 0.2, 0.08), 10)
	antiseptic.loft([[0.03, 0.0395, 0.0395], [0.088, 0.0395, 0.0395]], white, 10)
	antiseptic.loft([[0.14, 0.02, 0.02], [0.168, 0.018, 0.018]], white, 10)
	_cross(antiseptic, Vector3(0, 0.059, 0.039), 0.034, red)
	_save_merged("items/antiseptic_mesh", antiseptic)

	var antibiotics := MeshMerger.new()
	antibiotics.loft([[0.0, 0.03, 0.03], [0.005, 0.033, 0.033], [0.08, 0.033, 0.033]], Color(0.88, 0.42, 0.08), 10)
	antibiotics.loft([[0.016, 0.0345, 0.0345], [0.062, 0.0345, 0.0345]], white, 10)
	antibiotics.loft([[0.08, 0.037, 0.037], [0.104, 0.037, 0.037], [0.108, 0.033, 0.033]], white, 12)
	antibiotics.box(Vector3(0.036, 0.01, 0.004), Vector3(0, 0.049, 0.0335), Color(0.15, 0.35, 0.65))
	antibiotics.box(Vector3(0.036, 0.004, 0.004), Vector3(0, 0.034, 0.0335), BLACK)
	_save_merged("items/antibiotics_mesh", antibiotics)

	var cold := MeshMerger.new()
	cold.box(Vector3(0.115, 0.075, 0.035), Vector3(0, 0.0375, 0), white)
	cold.box(Vector3(0.1165, 0.026, 0.0365), Vector3(0, 0.018, 0), Color(0.12, 0.45, 0.6))
	_cross(cold, Vector3(0.036, 0.055, 0.0175), 0.022, Color(0.12, 0.45, 0.6))
	_save_merged("items/cold_medicine_mesh", cold)

	# Vỉ thuốc nằm phẳng, mười viên nhộng.
	var pills := MeshMerger.new()
	pills.box(Vector3(0.075, 0.003, 0.13), Vector3(0, 0.002, 0), SILVER)
	for i in 10:
		pills.loft([[0.0, 0.0105, 0.009], [0.005, 0.0095, 0.008], [0.0085, 0.005, 0.004]], red if i % 2 else white, 8,
				Transform3D(Basis.IDENTITY, Vector3(-0.018 + 0.036 * (i % 2), 0.0035, -0.048 + 0.024 * (i / 2))))
	_save_merged("items/painkillers_mesh", pills)

	# Gói bột bằng giấy bạc, phồng ở giữa, ép mép hai đầu.
	var salts := MeshMerger.new()
	var orange := Color(0.95, 0.55, 0.15)
	salts.box(Vector3(0.07, 0.012, 0.006), Vector3(0, 0.006, 0), SILVER)
	salts.loft([[0.01, 0.034, 0.003], [0.03, 0.034, 0.011], [0.075, 0.034, 0.011], [0.095, 0.034, 0.003]], white, 12)
	salts.loft([[0.03, 0.0345, 0.0118], [0.052, 0.0348, 0.0122]], orange, 12)
	salts.box(Vector3(0.07, 0.012, 0.006), Vector3(0, 0.099, 0), SILVER)
	_save_merged("items/rehydration_salts_mesh", salts)

	var vitamins := MeshMerger.new()
	var green := Color(0.2, 0.55, 0.25)
	vitamins.loft([[0.0, 0.026, 0.026], [0.004, 0.029, 0.029], [0.075, 0.029, 0.029], [0.085, 0.021, 0.021]], white, 12)
	vitamins.loft([[0.014, 0.0302, 0.0302], [0.06, 0.0302, 0.0302]], orange, 12)
	vitamins.loft([[0.084, 0.025, 0.025], [0.106, 0.025, 0.025], [0.109, 0.022, 0.022]], green, 12)
	_save_merged("items/vitamins_mesh", vitamins)


## Chai nước, lõi lọc, viên khử trùng, dầu, axit và thùng hứng mưa. Chỉ dựng riêng nhóm này: `-- chemistry`.
func _chemistry() -> void:
	var white := Color(0.92, 0.92, 0.9)
	var plastic := Color(0.72, 0.84, 0.9)
	var blue := Color(0.2, 0.42, 0.75)
	for is_full: bool in [false, true]:
		var bottle := MeshMerger.new()
		var body := plastic if not is_full else Color(0.55, 0.52, 0.34)
		bottle.loft([[0.0, 0.028, 0.028], [0.006, 0.034, 0.034], [0.06, 0.034, 0.034], [0.066, 0.031, 0.031], [0.072, 0.034, 0.034],
				[0.14, 0.034, 0.034], [0.18, 0.014, 0.014], [0.195, 0.013, 0.013]], body, 12)
		if is_full:
			bottle.loft([[0.132, 0.0345, 0.0345], [0.141, 0.0345, 0.0345], [0.181, 0.0145, 0.0145], [0.194, 0.0135, 0.0135]], plastic, 12)
		bottle.loft([[0.192, 0.017, 0.017], [0.212, 0.0165, 0.0165]], blue, 12)
		_save_merged("items/raw_water_mesh" if is_full else "items/empty_bottle_mesh", bottle)

	var filter := MeshMerger.new()
	filter.loft([[0.0, 0.03, 0.03], [0.004, 0.035, 0.035], [0.03, 0.035, 0.035]], white.darkened(0.12), 12)
	filter.loft([[0.03, 0.032, 0.032], [0.085, 0.032, 0.032]], Color(0.13, 0.13, 0.14), 12)
	filter.loft([[0.085, 0.035, 0.035], [0.112, 0.035, 0.035], [0.118, 0.012, 0.012], [0.135, 0.011, 0.011]], white.darkened(0.12), 12)
	_save_merged("items/water_filter_mesh", filter)

	# Nhiệt kế điện tử nằm phẳng: thân trắng, màn hình, đầu đo kim loại.
	var thermometer := MeshMerger.new()
	thermometer.box(Vector3(0.024, 0.011, 0.075), Vector3(0, 0.0055, 0.03), white)
	thermometer.box(Vector3(0.016, 0.0014, 0.028), Vector3(0, 0.0112, 0.026), Color(0.45, 0.55, 0.45))
	thermometer.box(Vector3(0.011, 0.0024, 0.01), Vector3(0, 0.0114, 0.055), blue)
	var lying := Basis(Vector3.RIGHT, -PI / 2.0)
	thermometer.loft([[0.0, 0.0075, 0.005], [0.03, 0.0042, 0.0042], [0.048, 0.004, 0.004]], blue, 10, Transform3D(lying, Vector3(0, 0.0055, -0.0075)))
	thermometer.loft([[0.0, 0.0042, 0.0042], [0.011, 0.0036, 0.0036], [0.014, 0.0015, 0.0015]], SILVER, 10, Transform3D(lying, Vector3(0, 0.0055, -0.0555)))
	_save_merged("items/thermometer_mesh", thermometer)

	# Vỉ bốn viên tròn, dải xanh in cảnh báo.
	var tablets := MeshMerger.new()
	tablets.box(Vector3(0.075, 0.003, 0.1), Vector3(0, 0.002, 0), SILVER)
	tablets.box(Vector3(0.075, 0.0032, 0.018), Vector3(0, 0.0025, 0.041), blue)
	for i in 4:
		tablets.loft([[0.0, 0.013, 0.013], [0.006, 0.0125, 0.0125], [0.0085, 0.009, 0.009]], white, 10,
				Transform3D(Basis.IDENTITY, Vector3(-0.018 + 0.036 * (i % 2), 0.0035, -0.03 + 0.036 * (i / 2))))
	_save_merged("items/water_tablets_mesh", tablets)

	var oil := MeshMerger.new()
	oil.loft([[0.0, 0.034, 0.02], [0.005, 0.037, 0.023], [0.1, 0.037, 0.023], [0.112, 0.02, 0.016]], Color(0.75, 0.6, 0.12), 12)
	oil.loft([[0.03, 0.0376, 0.0236], [0.075, 0.0376, 0.0236]], BLACK, 12)
	oil.loft([[0.112, 0.012, 0.012], [0.122, 0.011, 0.011], [0.16, 0.0035, 0.0035]], Color(0.75, 0.15, 0.12), 10)
	_save_merged("items/gun_oil_mesh", oil)

	var acid := MeshMerger.new()
	acid.loft([[0.0, 0.045, 0.03], [0.006, 0.05, 0.034], [0.12, 0.05, 0.034], [0.145, 0.018, 0.018], [0.155, 0.017, 0.017]], white, 12)
	acid.loft([[0.035, 0.0508, 0.0348], [0.095, 0.0508, 0.0348]], Color(0.9, 0.45, 0.1), 12)
	_turned_box(acid, Vector3(0.03, 0.03, 0.003), Vector3(0, 0.065, 0.0345), BLACK, Vector3(0, 0, 45))
	acid.loft([[0.153, 0.021, 0.021], [0.176, 0.02, 0.02]], Color(0.75, 0.15, 0.12), 12)
	_save_merged("items/rust_remover_mesh", acid)

	# Hộp giấy thử với vài tờ thò ra, mỗi tờ một nấc màu.
	var strips := MeshMerger.new()
	strips.box(Vector3(0.05, 0.07, 0.022), Vector3(0, 0.035, 0), white)
	strips.box(Vector3(0.0505, 0.02, 0.0225), Vector3(0, 0.045, 0), Color(0.55, 0.25, 0.6))
	for i in 4:
		strips.box(Vector3(0.007, 0.05, 0.002), Vector3(-0.0165 + i * 0.011, 0.075 + 0.004 * (i % 2), 0), white.darkened(0.04))
		strips.box(Vector3(0.0074, 0.012, 0.0024), Vector3(-0.0165 + i * 0.011, 0.092 + 0.004 * (i % 2), 0),
				[Color(0.9, 0.8, 0.2), Color(0.55, 0.7, 0.25), Color(0.2, 0.55, 0.5), Color(0.55, 0.2, 0.5)][i])
	_save_merged("items/test_strips_mesh", strips)
	var soil := MeshMerger.new()
	soil.loft([[0.0, 0.028, 0.028], [0.006, 0.034, 0.034], [0.095, 0.034, 0.034]], Color(0.32, 0.21, 0.12), 12)
	soil.loft([[0.094, 0.0342, 0.0342], [0.14, 0.034, 0.034], [0.18, 0.014, 0.014], [0.195, 0.013, 0.013]], plastic, 12)
	soil.loft([[0.03, 0.0348, 0.0348], [0.065, 0.0348, 0.0348]], white, 12)
	soil.loft([[0.192, 0.017, 0.017], [0.212, 0.0165, 0.0165]], Color(0.75, 0.15, 0.12), 12)
	_save_merged("items/soil_sample_mesh", soil)
	_lab_bench()

	# Thùng gỗ đai sắt, miệng hở để thấy mực nước.
	var barrel := MeshMerger.new()
	var staves := 14
	for i in staves:
		var turn := Basis(Vector3.UP, i * TAU / staves)
		var tone := PLANK.darkened(0.12 * (i % 3))
		barrel.loft([[0.0, 0.119, 0.02], [0.45, 0.123, 0.02], [0.92, 0.119, 0.02]], tone, 4,
				Transform3D(turn, turn * Vector3(0, 0.02, 0.36)))
	for height: float in [0.14, 0.76]:
		for i in 20:
			var turn := Basis(Vector3.UP, i * TAU / 20.0)
			_turned_box(barrel, Vector3(0.126, 0.05, 0.012), turn * Vector3(0, 0, 0.388) + Vector3(0, height, 0), STEEL, Vector3(0, i * 18.0, 0))
	barrel.loft([[0.03, 0.35, 0.35], [0.06, 0.35, 0.35]], PLANK.darkened(0.4), 14)
	_save_merged("buildings/rain_barrel_mesh", barrel)
	var surface := MeshMerger.new()
	surface.loft([[-0.004, 0.345, 0.345], [0.0, 0.345, 0.345]], Color(0.24, 0.4, 0.47), 14)
	_save_merged("buildings/rain_barrel_water_mesh", surface)


# Bàn thí nghiệm: mặt bàn sáng, kính hiển vi, giá ống nghiệm, bình tam giác, đèn cồn. Mặt trước hướng +Z.
func _lab_bench() -> void:
	var bench := MeshMerger.new()
	var top := Color(0.8, 0.82, 0.82)
	bench.box(Vector3(1.6, 0.05, 0.75), Vector3(0, 0.875, 0), top)
	bench.box(Vector3(1.5, 0.07, 0.65), Vector3(0, 0.815, 0), PLANK)
	bench.box(Vector3(1.44, 0.03, 0.6), Vector3(0, 0.25, 0), PLANK.darkened(0.15))
	for x: float in [-0.72, 0.72]:
		for z: float in [-0.3, 0.3]:
			bench.box(Vector3(0.07, 0.8, 0.07), Vector3(x, 0.4, z), PLANK.darkened(0.25))
	# Kính hiển vi.
	var at := Vector3(-0.45, 0.9, 0.02)
	bench.box(Vector3(0.15, 0.022, 0.2), at + Vector3(0, 0.011, 0), BLACK)
	bench.box(Vector3(0.045, 0.24, 0.04), at + Vector3(0, 0.13, -0.075), Color(0.86, 0.87, 0.88))
	bench.box(Vector3(0.12, 0.012, 0.11), at + Vector3(0, 0.1, 0.01), BLACK)
	bench.box(Vector3(0.05, 0.045, 0.11), at + Vector3(0, 0.25, -0.03), Color(0.86, 0.87, 0.88))
	bench.loft([[0.115, 0.009, 0.009], [0.14, 0.016, 0.016], [0.24, 0.018, 0.018]], SILVER, 10, Transform3D(Basis.IDENTITY, at + Vector3(0, 0, 0.015)))
	bench.loft([[0.0, 0.017, 0.017], [0.1, 0.017, 0.017], [0.125, 0.023, 0.023]], BLACK, 10, Transform3D(Basis(Vector3.RIGHT, 0.6), at + Vector3(0, 0.26, 0.0)))
	# Giá ống nghiệm, mỗi ống một màu.
	for y: float in [0.92, 0.985]:
		bench.box(Vector3(0.3, 0.012, 0.07), Vector3(0.02, y, -0.16), PLANK.lightened(0.15))
	for x: float in [-0.14, 0.18]:
		bench.box(Vector3(0.014, 0.1, 0.07), Vector3(x, 0.95, -0.16), PLANK.lightened(0.15))
	for i in 5:
		var tube := Transform3D(Basis.IDENTITY, Vector3(-0.09 + i * 0.055, 0.925, -0.16))
		bench.loft([[0.0, 0.006, 0.006], [0.008, 0.011, 0.011], [0.06, 0.011, 0.011]],
				[Color(0.75, 0.3, 0.25), Color(0.85, 0.7, 0.25), Color(0.35, 0.65, 0.35), Color(0.3, 0.5, 0.8), Color(0.5, 0.42, 0.28)][i], 8, tube)
		bench.loft([[0.06, 0.0112, 0.0112], [0.125, 0.0112, 0.0112]], Color(0.8, 0.88, 0.92), 8, tube)
	var flask := Transform3D(Basis.IDENTITY, Vector3(0.36, 0.9, 0.02))
	bench.loft([[0.0, 0.055, 0.055], [0.045, 0.043, 0.043]], Color(0.25, 0.55, 0.75), 14, flask)
	bench.loft([[0.045, 0.043, 0.043], [0.11, 0.017, 0.017], [0.15, 0.016, 0.016], [0.155, 0.02, 0.02]], Color(0.8, 0.88, 0.92), 14, flask)
	var burner := Transform3D(Basis.IDENTITY, Vector3(0.58, 0.9, -0.08))
	bench.loft([[0.0, 0.035, 0.035], [0.03, 0.045, 0.045], [0.06, 0.02, 0.02], [0.075, 0.018, 0.018]], Color(0.45, 0.4, 0.7), 12, burner)
	bench.loft([[0.075, 0.014, 0.014], [0.095, 0.007, 0.007]], SILVER, 8, burner)
	# Sổ ghi chép mở sẵn và cây bút.
	for side: float in [-1.0, 1.0]:
		_turned_box(bench, Vector3(0.11, 0.008, 0.15), Vector3(0.02 + side * 0.055, 0.905, 0.2), Color(0.93, 0.91, 0.84), Vector3(0, 0, side * 4.0))
	_turned_box(bench, Vector3(0.008, 0.008, 0.13), Vector3(0.16, 0.905, 0.2), Color(0.7, 0.2, 0.18), Vector3(0, 25, 0))
	_save_merged("buildings/lab_bench_mesh", bench)


func _turned_box(merger: MeshMerger, size: Vector3, at: Vector3, color: Color, degrees: Vector3) -> void:
	var shape := BoxMesh.new()
	shape.size = size
	merger.add(shape, Transform3D(Basis.from_euler(degrees * PI / 180.0), at), color)


func _cross(merger: MeshMerger, at: Vector3, size: float, color: Color) -> void:
	merger.box(Vector3(size, size * 0.32, 0.003), at, color)
	merger.box(Vector3(size * 0.32, size, 0.003), at, color)


func _save_merged(path: String, merger: MeshMerger) -> void:
	print(path, ": ", error_string(ResourceSaver.save(merger.commit(), "res://assets/%s.tres" % path)))


func _items() -> void:
	_save("items/rifle_mesh", {
		STEEL: [
			[Vector3(0.042, 0.06, 0.28), Vector3(0, 0, 0)],
			[Vector3(0.016, 0.016, 0.3), Vector3(0, 0.008, -0.43)],
			[Vector3(0.02, 0.018, 0.2), Vector3(0, 0.035, -0.24)],
			[Vector3(0.006, 0.05, 0.012), Vector3(0, 0.037, -0.54)],
			[Vector3(0.006, 0.02, 0.012), Vector3(0.009, 0.05, -0.1)],
			[Vector3(0.006, 0.02, 0.012), Vector3(-0.009, 0.05, -0.1)],
			[Vector3(0.026, 0.1, 0.055), Vector3(0, -0.075, -0.07), Vector3(12, 0, 0)],
			[Vector3(0.026, 0.08, 0.05), Vector3(0, -0.15, -0.095), Vector3(26, 0, 0)],
		],
		WOOD: [
			[Vector3(0.045, 0.045, 0.2), Vector3(0, 0.0, -0.24)],
			[Vector3(0.036, 0.055, 0.24), Vector3(0, -0.022, 0.25), Vector3(6, 0, 0)],
			[Vector3(0.03, 0.09, 0.04), Vector3(0, -0.07, 0.09), Vector3(-16, 0, 0)],
		],
	})
	_save("items/knife_mesh", {
		SILVER: [[Vector3(0.005, 0.028, 0.17), Vector3(0, 0, -0.12)]],
		BLACK: [
			[Vector3(0.022, 0.028, 0.11), Vector3(0, 0, 0.03)],
			[Vector3(0.014, 0.05, 0.012), Vector3(0, 0, -0.03)],
		],
	})
	var dome := SphereMesh.new()
	dome.radius = 0.145
	dome.height = 0.16
	dome.is_hemisphere = true
	dome.radial_segments = 10
	dome.rings = 4
	_save("items/helmet_mesh", {
		OLIVE: [[dome, Vector3(0, 0.05, 0)], [Vector3(0.04, 0.09, 0.14), Vector3(0.125, 0.025, 0.01)],
			[Vector3(0.04, 0.09, 0.14), Vector3(-0.125, 0.025, 0.01)]],
		DARK_OLIVE: [[Vector3(0.24, 0.02, 0.07), Vector3(0, 0.055, -0.15)]],
	})
	_save("items/armor_mesh", {
		DARK_OLIVE: [
			[Vector3(0.2, 0.4, 0.42), Vector3(0, 0.22, 0)],
			[Vector3(0.18, 0.12, 0.08), Vector3(0, 0.46, 0.13)],
			[Vector3(0.18, 0.12, 0.08), Vector3(0, 0.46, -0.13)],
		],
		STEEL: [[Vector3(0.03, 0.26, 0.28), Vector3(0.11, 0.26, 0)]],
	})
	_save("items/rig_mesh", {
		Color(0.4, 0.36, 0.26): [
			[Vector3(0.14, 0.2, 0.42), Vector3(0, 0.12, 0)],
			[Vector3(0.13, 0.2, 0.05), Vector3(0, 0.3, 0.13)],
			[Vector3(0.13, 0.2, 0.05), Vector3(0, 0.3, -0.13)],
		],
		Color(0.3, 0.27, 0.19): [
			[Vector3(0.05, 0.14, 0.1), Vector3(0.09, 0.1, -0.13)],
			[Vector3(0.05, 0.14, 0.1), Vector3(0.09, 0.1, 0)],
			[Vector3(0.05, 0.14, 0.1), Vector3(0.09, 0.1, 0.13)],
		],
	})
	_save("items/backpack_mesh", {
		OLIVE: [
			[Vector3(0.2, 0.44, 0.32), Vector3(0, 0.22, 0)],
			[Vector3(0.22, 0.08, 0.34), Vector3(0, 0.47, 0)],
		],
		DARK_OLIVE: [
			[Vector3(0.07, 0.2, 0.24), Vector3(0.13, 0.15, 0)],
			[Vector3(0.11, 0.18, 0.05), Vector3(0, 0.13, 0.18)],
			[Vector3(0.11, 0.18, 0.05), Vector3(0, 0.13, -0.18)],
		],
	})
	_save("items/long_sleeve_shirt_mesh", {
		Color(0.3, 0.4, 0.52): [
			[Vector3(0.05, 0.46, 0.34), Vector3(0, 0.23, 0)],
			[Vector3(0.045, 0.44, 0.1), Vector3(0, 0.25, 0.24), Vector3(-16, 0, 0)],
			[Vector3(0.045, 0.44, 0.1), Vector3(0, 0.25, -0.24), Vector3(16, 0, 0)],
		],
		Color(0.2, 0.27, 0.36): [
			[Vector3(0.056, 0.03, 0.14), Vector3(0, 0.455, 0)],
			[Vector3(0.056, 0.36, 0.015), Vector3(0, 0.25, 0)],
		],
	})
	_save("items/sling_bag_mesh", {
		Color(0.42, 0.3, 0.2): [[Vector3(0.09, 0.2, 0.28), Vector3(0, 0.1, 0)]],
		Color(0.32, 0.22, 0.14): [
			[Vector3(0.1, 0.11, 0.29), Vector3(0.004, 0.15, 0)],
			[Vector3(0.015, 0.36, 0.03), Vector3(0, 0.35, 0.075), Vector3(-22, 0, 0)],
			[Vector3(0.015, 0.36, 0.03), Vector3(0, 0.35, -0.075), Vector3(22, 0, 0)],
		],
		STEEL: [[Vector3(0.01, 0.03, 0.04), Vector3(0.057, 0.11, 0)]],
	})
	_save("items/wood_mesh", {
		PLANK: [
			[Vector3(0.1, 0.03, 0.6), Vector3(-0.06, 0.015, 0)],
			[Vector3(0.1, 0.03, 0.6), Vector3(0.06, 0.015, 0.02)],
			[Vector3(0.1, 0.03, 0.58), Vector3(0.0, 0.047, 0), Vector3(0, 8, 0)],
		],
	})
	_save("items/scrap_mesh", {
		RUST: [
			[Vector3(0.2, 0.02, 0.16), Vector3(0, 0.02, 0), Vector3(4, 20, 6)],
			[Vector3(0.05, 0.05, 0.22), Vector3(0.03, 0.055, 0.02), Vector3(0, -35, 0)],
		],
		Color(0.45, 0.47, 0.5): [[Vector3(0.12, 0.015, 0.12), Vector3(-0.05, 0.06, -0.04), Vector3(12, 40, -8)]],
	})
	_save("items/gas_can_mesh", {
		Color(0.7, 0.16, 0.12): [
			[Vector3(0.12, 0.24, 0.2), Vector3(0, 0.12, 0)],
			[Vector3(0.03, 0.03, 0.12), Vector3(0, 0.275, 0.02)],
		],
		BLACK: [[Vector3(0.035, 0.07, 0.035), Vector3(0, 0.265, -0.08), Vector3(25, 0, 0)]],
	})


	# Găng hở ngón, tay áo khớp áo dài tay khởi đầu. Nắm tay ở gốc, cẳng tay về +Z.
	_save("characters/arm_mesh", {
		Color(0.36, 0.3, 0.22): [
			[Vector3(0.062, 0.05, 0.075), Vector3(0, -0.008, 0.0)],
			[Vector3(0.058, 0.058, 0.08), Vector3(0, 0, 0.07)],
		],
		Color(0.78, 0.59, 0.46): [
			[Vector3(0.013, 0.022, 0.05), Vector3(-0.024, 0.022, -0.012)], [Vector3(0.013, 0.024, 0.052), Vector3(-0.009, 0.024, -0.014)],
			[Vector3(0.013, 0.024, 0.05), Vector3(0.006, 0.024, -0.013)], [Vector3(0.013, 0.022, 0.044), Vector3(0.021, 0.022, -0.01)],
			[Vector3(0.018, 0.018, 0.05), Vector3(0.036, 0.006, 0.0)], [Vector3(0.052, 0.052, 0.04), Vector3(0, 0, 0.125)],
		],
		Color(0.22, 0.29, 0.38): [[Vector3(0.076, 0.076, 0.03), Vector3(0, 0, 0.15)]],
		Color(0.3, 0.4, 0.52): [
			[Vector3(0.07, 0.07, 0.14), Vector3(0, 0, 0.22)],
			[Vector3(0.09, 0.09, 0.3), Vector3(0, 0, 0.42)],
		],
	})
	# Chân đạp: gốc ở khớp hông và khớp gối, duỗi xuống -Y, mũi giày về -Z.
	_save("characters/thigh_mesh", {
		Color(0.2, 0.21, 0.19): [[Vector3(0.16, 0.48, 0.17), Vector3(0, -0.22, 0)]],
	})
	_save("characters/shin_mesh", {
		Color(0.2, 0.21, 0.19): [[Vector3(0.13, 0.36, 0.14), Vector3(0, -0.17, 0)]],
		BLACK: [
			[Vector3(0.14, 0.16, 0.15), Vector3(0, -0.36, 0)],
			[Vector3(0.13, 0.08, 0.29), Vector3(0, -0.43, -0.07)],
		],
	})
	_save("items/shotgun_mesh", {
		STEEL: [
			[Vector3(0.04, 0.055, 0.2), Vector3(0, 0, 0)], [Vector3(0.022, 0.022, 0.46), Vector3(0, 0.014, -0.32)],
			[Vector3(0.02, 0.02, 0.38), Vector3(0, -0.012, -0.28)], [Vector3(0.006, 0.012, 0.006), Vector3(0, 0.031, -0.53)],
		],
		WOOD: [
			[Vector3(0.044, 0.044, 0.15), Vector3(0, -0.014, -0.26)],
			[Vector3(0.036, 0.06, 0.26), Vector3(0, -0.03, 0.21), Vector3(8, 0, 0)],
			[Vector3(0.03, 0.07, 0.045), Vector3(0, -0.05, 0.09), Vector3(-25, 0, 0)],
		],
	})
	_save("items/smg_mesh", {
		STEEL: [
			[Vector3(0.04, 0.055, 0.26), Vector3(0, 0, -0.04)], [Vector3(0.018, 0.018, 0.12), Vector3(0, 0, -0.22)],
			[Vector3(0.024, 0.17, 0.035), Vector3(0, -0.11, -0.1)], [Vector3(0.01, 0.035, 0.18), Vector3(0, 0.005, 0.17)],
			[Vector3(0.03, 0.09, 0.012), Vector3(0, -0.02, 0.26)], [Vector3(0.005, 0.02, 0.008), Vector3(0, 0.036, -0.16)],
		],
		BLACK: [[Vector3(0.028, 0.09, 0.04), Vector3(0, -0.07, 0.05), Vector3(-15, 0, 0)]],
	})
	_save("items/revolver_mesh", {
		STEEL: [
			[Vector3(0.026, 0.045, 0.1), Vector3(0, 0, -0.01)], [Vector3(0.016, 0.02, 0.17), Vector3(0, 0.012, -0.145)], [Vector3(0.012, 0.014, 0.13), Vector3(0, -0.006, -0.12)],
			[Vector3(0.044, 0.044, 0.055), Vector3(0, 0, -0.035)], [Vector3(0.005, 0.012, 0.008), Vector3(0, 0.028, -0.222)], [Vector3(0.01, 0.025, 0.012), Vector3(0, 0.03, 0.045), Vector3(-30, 0, 0)],
		],
		WOOD: [[Vector3(0.028, 0.1, 0.04), Vector3(0, -0.06, 0.05), Vector3(-20, 0, 0)]],
	})
	_save("items/machine_pistol_mesh", {
		STEEL: [
			[Vector3(0.042, 0.06, 0.22), Vector3(0, 0, -0.04)], [Vector3(0.018, 0.018, 0.05), Vector3(0, 0.004, -0.17)],
			[Vector3(0.024, 0.2, 0.036), Vector3(0, -0.13, 0.0)], [Vector3(0.006, 0.014, 0.008), Vector3(0, 0.036, -0.13)],
		],
		BLACK: [[Vector3(0.034, 0.1, 0.05), Vector3(0, -0.07, 0.0)], [Vector3(0.012, 0.012, 0.16), Vector3(0, 0.02, 0.13)]],
	})
	_save("items/carbine_mesh", {
		BLACK: [
			[Vector3(0.042, 0.062, 0.26), Vector3(0, 0, 0)], [Vector3(0.046, 0.05, 0.2), Vector3(0, 0.0, -0.22)], [Vector3(0.016, 0.016, 0.2), Vector3(0, 0.004, -0.42)],
			[Vector3(0.026, 0.026, 0.05), Vector3(0, 0.004, -0.53)], [Vector3(0.034, 0.075, 0.13), Vector3(0, -0.015, 0.26)], [Vector3(0.022, 0.026, 0.1), Vector3(0, 0.004, 0.17)],
			[Vector3(0.03, 0.09, 0.04), Vector3(0, -0.07, 0.09), Vector3(-16, 0, 0)],
		],
		STEEL: [
			[Vector3(0.024, 0.13, 0.055), Vector3(0, -0.09, -0.06), Vector3(8, 0, 0)], [Vector3(0.026, 0.01, 0.12), Vector3(0, 0.04, 0.0)],
			[Vector3(0.006, 0.03, 0.006), Vector3(0.014, 0.058, 0.0)], [Vector3(0.006, 0.03, 0.006), Vector3(-0.014, 0.058, 0.0)], [Vector3(0.034, 0.006, 0.006), Vector3(0, 0.09, 0.0)],
		],
	})
	_save("items/sniper_rifle_mesh", {
		OLIVE: [
			[Vector3(0.044, 0.05, 0.5), Vector3(0, -0.02, -0.08)], [Vector3(0.038, 0.09, 0.24), Vector3(0, -0.035, 0.27)], [Vector3(0.03, 0.08, 0.042), Vector3(0, -0.075, 0.1), Vector3(-18, 0, 0)],
		],
		STEEL: [
			[Vector3(0.03, 0.03, 0.26), Vector3(0, 0.012, 0.0)], [Vector3(0.02, 0.02, 0.6), Vector3(0, 0.01, -0.5)], [Vector3(0.032, 0.03, 0.07), Vector3(0, 0.01, -0.82)],
			[Vector3(0.05, 0.012, 0.012), Vector3(0.035, 0.0, 0.07), Vector3(0, 0, -25)],
		],
		BLACK: [
			[Vector3(0.006, 0.034, 0.2), Vector3(0.018, 0.075, 0.0)], [Vector3(0.006, 0.034, 0.2), Vector3(-0.018, 0.075, 0.0)],
			[Vector3(0.042, 0.006, 0.2), Vector3(0, 0.095, 0.0)], [Vector3(0.042, 0.006, 0.2), Vector3(0, 0.055, 0.0)],
			[Vector3(0.012, 0.03, 0.02), Vector3(0, 0.038, -0.06)], [Vector3(0.012, 0.03, 0.02), Vector3(0, 0.038, 0.06)],
		],
	})
	_save("items/machine_gun_mesh", {
		STEEL: [
			[Vector3(0.06, 0.08, 0.32), Vector3(0, 0, 0)], [Vector3(0.022, 0.022, 0.46), Vector3(0, 0.006, -0.38)], [Vector3(0.034, 0.034, 0.24), Vector3(0, 0.006, -0.3)],
			[Vector3(0.03, 0.03, 0.06), Vector3(0, 0.006, -0.68)], [Vector3(0.006, 0.024, 0.01), Vector3(0, 0.054, -0.6)], [Vector3(0.03, 0.012, 0.05), Vector3(0, 0.046, 0.05)],
			[Vector3(0.01, 0.17, 0.012), Vector3(0.05, -0.07, -0.55), Vector3(0, 0, 24)], [Vector3(0.01, 0.17, 0.012), Vector3(-0.05, -0.07, -0.55), Vector3(0, 0, -24)],
		],
		OLIVE: [[Vector3(0.1, 0.13, 0.12), Vector3(0, -0.1, -0.05)]],
		BLACK: [[Vector3(0.04, 0.1, 0.22), Vector3(0, -0.02, 0.27)], [Vector3(0.03, 0.09, 0.042), Vector3(0, -0.08, 0.1), Vector3(-16, 0, 0)]],
	})
	_save("items/auto_shotgun_mesh", {
		STEEL: [
			[Vector3(0.046, 0.07, 0.28), Vector3(0, 0, 0)], [Vector3(0.028, 0.028, 0.38), Vector3(0, 0.008, -0.31)], [Vector3(0.006, 0.022, 0.008), Vector3(0, 0.036, -0.46)],
			[Vector3(0.02, 0.016, 0.03), Vector3(0, 0.042, 0.06)],
		],
		BLACK: [
			[Vector3(0.05, 0.05, 0.18), Vector3(0, -0.012, -0.24)], [Vector3(0.07, 0.15, 0.08), Vector3(0, -0.1, -0.06)], [Vector3(0.036, 0.08, 0.2), Vector3(0, -0.02, 0.24)],
			[Vector3(0.03, 0.09, 0.042), Vector3(0, -0.075, 0.09), Vector3(-16, 0, 0)],
		],
	})
	_save("items/sledgehammer_mesh", {
		WOOD: [[Vector3(0.032, 0.036, 0.62), Vector3(0, 0, -0.1)]],
		STEEL: [[Vector3(0.085, 0.2, 0.085), Vector3(0, 0, -0.4)]],
		Color(0.5, 0.52, 0.55): [
			[Vector3(0.092, 0.025, 0.092), Vector3(0, 0.1, -0.4)],
			[Vector3(0.092, 0.025, 0.092), Vector3(0, -0.1, -0.4)],
		],
	})
	_save("items/axe_mesh", {
		WOOD: [[Vector3(0.028, 0.035, 0.55), Vector3(0, 0, -0.1)]],
		Color(0.62, 0.16, 0.12): [[Vector3(0.03, 0.12, 0.09), Vector3(0, -0.03, -0.34)]],
		SILVER: [[Vector3(0.016, 0.05, 0.13), Vector3(0, -0.11, -0.34)]],
	})
	_save("items/bandage_mesh", {
		Color(0.9, 0.88, 0.82): [[Vector3(0.1, 0.07, 0.12), Vector3(0, 0.035, 0)]],
		Color(0.8, 0.15, 0.15): [[Vector3(0.102, 0.045, 0.015), Vector3(0, 0.035, 0)], [Vector3(0.102, 0.015, 0.045), Vector3(0, 0.035, 0)]],
	})
	_save("items/medkit_mesh", {
		Color(0.75, 0.15, 0.14): [[Vector3(0.1, 0.18, 0.26), Vector3(0, 0.09, 0)], [Vector3(0.03, 0.03, 0.1), Vector3(0, 0.2, 0)]],
		Color(0.95, 0.95, 0.95): [[Vector3(0.104, 0.1, 0.03), Vector3(0, 0.09, 0)], [Vector3(0.104, 0.03, 0.1), Vector3(0, 0.09, 0)]],
	})
	_save("items/mask_mesh", {
		BLACK: [[Vector3(0.1, 0.13, 0.17), Vector3(0, 0.08, 0)], [Vector3(0.07, 0.06, 0.06), Vector3(0.07, 0.04, 0.05)],
			[Vector3(0.07, 0.06, 0.06), Vector3(0.07, 0.04, -0.05)]],
		Color(0.45, 0.6, 0.65): [[Vector3(0.02, 0.04, 0.06), Vector3(0.052, 0.11, 0.04)], [Vector3(0.02, 0.04, 0.06), Vector3(0.052, 0.11, -0.04)]],
	})
	_save("items/gloves_mesh", {
		BLACK: [[Vector3(0.05, 0.14, 0.09), Vector3(0, 0.07, 0.07)], [Vector3(0.05, 0.14, 0.09), Vector3(0, 0.07, -0.07)],
			[Vector3(0.04, 0.06, 0.025), Vector3(0, 0.09, 0.0)]],
	})
	_save("items/pants_mesh", {
		DARK_OLIVE: [[Vector3(0.14, 0.42, 0.13), Vector3(0, 0.21, 0.085)], [Vector3(0.14, 0.42, 0.13), Vector3(0, 0.21, -0.085)],
			[Vector3(0.15, 0.14, 0.32), Vector3(0, 0.47, 0)]],
		OLIVE: [[Vector3(0.1, 0.1, 0.03), Vector3(0, 0.27, 0.16)], [Vector3(0.1, 0.1, 0.03), Vector3(0, 0.27, -0.16)]],
	})
	_save("items/boots_mesh", {
		Color(0.25, 0.17, 0.11): [[Vector3(0.24, 0.07, 0.09), Vector3(0.03, 0.045, 0.06)], [Vector3(0.11, 0.16, 0.09), Vector3(-0.03, 0.14, 0.06)],
			[Vector3(0.24, 0.07, 0.09), Vector3(0.03, 0.045, -0.06)], [Vector3(0.11, 0.16, 0.09), Vector3(-0.03, 0.14, -0.06)]],
		BLACK: [[Vector3(0.25, 0.015, 0.095), Vector3(0.03, 0.007, 0.06)], [Vector3(0.25, 0.015, 0.095), Vector3(0.03, 0.007, -0.06)]],
	})
	_save("items/belt_mesh", {
		Color(0.28, 0.24, 0.17): [[Vector3(0.12, 0.05, 0.36), Vector3(0, 0.05, 0)], [Vector3(0.05, 0.1, 0.08), Vector3(0.08, 0.05, 0.11)],
			[Vector3(0.05, 0.1, 0.08), Vector3(0.08, 0.05, -0.11)]],
		STEEL: [[Vector3(0.02, 0.05, 0.05), Vector3(0.07, 0.05, 0)]],
	})
	# Giường (buildings/bed_mesh) do tools/build_models.gd dựng.


## Áo có hai ống tay, dùng chung cho mọi loại áo mặc ngoài.
func _shirt(path: String, cloth: Color, trim: Color) -> void:
	_save(path, {
		cloth: [
			[Vector3(0.06, 0.46, 0.34), Vector3(0, 0.23, 0)],
			[Vector3(0.055, 0.44, 0.1), Vector3(0, 0.25, 0.24), Vector3(-16, 0, 0)],
			[Vector3(0.055, 0.44, 0.1), Vector3(0, 0.25, -0.24), Vector3(16, 0, 0)],
		],
		trim: [
			[Vector3(0.068, 0.05, 0.16), Vector3(0, 0.45, 0)], [Vector3(0.068, 0.4, 0.02), Vector3(0, 0.23, 0)],
			[Vector3(0.068, 0.08, 0.09), Vector3(0, 0.14, 0.1)], [Vector3(0.068, 0.08, 0.09), Vector3(0, 0.33, -0.1)],
		],
	})


func _pants(path: String, cloth: Color, trim: Color, has_pads: bool) -> void:
	var details := [[Vector3(0.155, 0.04, 0.33), Vector3(0, 0.53, 0)]]
	if has_pads:
		details.append_array([[Vector3(0.03, 0.11, 0.1), Vector3(0.08, 0.2, 0.085)], [Vector3(0.03, 0.11, 0.1), Vector3(0.08, 0.2, -0.085)]])
	_save(path, {
		cloth: [[Vector3(0.14, 0.42, 0.13), Vector3(0, 0.21, 0.085)], [Vector3(0.14, 0.42, 0.13), Vector3(0, 0.21, -0.085)],
			[Vector3(0.15, 0.14, 0.32), Vector3(0, 0.47, 0)]],
		trim: details,
	})


func _shoes(path: String, upper: Color, sole: Color, ankle: float) -> void:
	var tops := []
	var soles := []
	for z: float in [0.06, -0.06]:
		tops.append([Vector3(0.24, 0.07, 0.09), Vector3(0.03, 0.055, z)])
		tops.append([Vector3(0.11, ankle, 0.09), Vector3(-0.03, 0.08 + ankle / 2.0, z)])
		soles.append([Vector3(0.26, 0.025, 0.1), Vector3(0.03, 0.012, z)])
		soles.append([Vector3(0.05, 0.075, 0.095), Vector3(0.135, 0.055, z)])
	_save(path, {upper: tops, sole: soles})


func _gloves(path: String, cloth: Color, trim: Color) -> void:
	_save(path, {
		cloth: [[Vector3(0.05, 0.14, 0.09), Vector3(0, 0.07, 0.07)], [Vector3(0.05, 0.14, 0.09), Vector3(0, 0.07, -0.07)],
			[Vector3(0.04, 0.06, 0.025), Vector3(0, 0.09, 0.0)]],
		trim: [[Vector3(0.058, 0.035, 0.1), Vector3(0, 0.03, 0.07)], [Vector3(0.058, 0.035, 0.1), Vector3(0, 0.03, -0.07)],
			[Vector3(0.058, 0.03, 0.08), Vector3(0, 0.1, 0.07)], [Vector3(0.058, 0.03, 0.08), Vector3(0, 0.1, -0.07)]],
	})


func _pack(path: String, size: Vector3, cloth: Color, trim: Color, extras: Array) -> void:
	_save(path, {
		cloth: [[size, Vector3(0, size.y / 2.0, 0)]],
		trim: [[Vector3(size.x + 0.02, 0.07, size.z + 0.02), Vector3(0, size.y, 0)],
			[Vector3(0.07, size.y * 0.42, size.z * 0.75), Vector3(size.x / 2.0 + 0.03, size.y * 0.32, 0)]] + extras,
	})


func _dome(radius: float, height: float) -> SphereMesh:
	var dome := SphereMesh.new()
	dome.radius = radius
	dome.height = height
	dome.is_hemisphere = true
	dome.radial_segments = 10
	dome.rings = 4
	return dome


func _gear_items() -> void:
	var red := Color(0.62, 0.16, 0.13)
	var khaki := Color(0.46, 0.4, 0.27)
	var white := Color(0.86, 0.85, 0.8)
	var visor := Color(0.4, 0.55, 0.62)
	_save("items/cap_mesh", {
		Color(0.2, 0.3, 0.48): [[_dome(0.12, 0.12), Vector3(0, 0.02, 0)]],
		red: [[Vector3(0.17, 0.014, 0.12), Vector3(0, 0.025, -0.15)], [Vector3(0.03, 0.02, 0.03), Vector3(0, 0.14, 0)]],
	})
	_save("items/hard_hat_mesh", {
		Color(0.88, 0.68, 0.14): [[_dome(0.145, 0.15), Vector3(0, 0.03, 0)], [Vector3(0.32, 0.018, 0.34), Vector3(0, 0.03, -0.01)], [Vector3(0.05, 0.03, 0.24), Vector3(0, 0.17, 0)]],
	})
	_save("items/motorcycle_helmet_mesh", {
		red: [[_dome(0.15, 0.17), Vector3(0, 0.13, 0)], [Vector3(0.27, 0.13, 0.17), Vector3(0, 0.075, 0.05)], [Vector3(0.24, 0.06, 0.12), Vector3(0, 0.035, -0.08)]],
		BLACK: [[Vector3(0.235, 0.08, 0.06), Vector3(0, 0.125, -0.11)]],
		white: [[Vector3(0.05, 0.015, 0.22), Vector3(0, 0.295, 0.01)]],
	})
	_save("items/riot_helmet_mesh", {
		Color(0.13, 0.15, 0.2): [[_dome(0.15, 0.17), Vector3(0, 0.12, 0)], [Vector3(0.28, 0.1, 0.16), Vector3(0, 0.08, 0.05)]],
		visor: [[Vector3(0.25, 0.17, 0.015), Vector3(0, 0.1, -0.16), Vector3(8, 0, 0)]],
		STEEL: [[Vector3(0.27, 0.02, 0.03), Vector3(0, 0.19, -0.14)]],
	})
	_save("items/bandana_mesh", {
		red: [[Vector3(0.05, 0.1, 0.2), Vector3(0, 0.1, 0)], [Vector3(0.045, 0.07, 0.1), Vector3(0, 0.03, 0), Vector3(45, 0, 0)]],
		white: [[Vector3(0.054, 0.015, 0.03), Vector3(0, 0.11, 0.05)], [Vector3(0.054, 0.015, 0.03), Vector3(0, 0.11, -0.05)], [Vector3(0.054, 0.015, 0.03), Vector3(0, 0.07, 0)]],
	})
	_save("items/hockey_mask_mesh", {
		white: [[Vector3(0.05, 0.2, 0.16), Vector3(0, 0.12, 0)], [Vector3(0.05, 0.05, 0.1), Vector3(0, 0.025, 0)]],
		BLACK: [[Vector3(0.056, 0.03, 0.04), Vector3(0, 0.14, 0.04)], [Vector3(0.056, 0.03, 0.04), Vector3(0, 0.14, -0.04)],
			[Vector3(0.056, 0.012, 0.012), Vector3(0, 0.08, 0.03)], [Vector3(0.056, 0.012, 0.012), Vector3(0, 0.08, -0.03)], [Vector3(0.056, 0.012, 0.012), Vector3(0, 0.05, 0)]],
		red: [[Vector3(0.056, 0.05, 0.02), Vector3(0, 0.2, 0)]],
	})
	_save("items/stab_vest_mesh", {
		Color(0.16, 0.19, 0.28): [[Vector3(0.14, 0.4, 0.38), Vector3(0, 0.2, 0)], [Vector3(0.13, 0.1, 0.07), Vector3(0, 0.43, 0.12)], [Vector3(0.13, 0.1, 0.07), Vector3(0, 0.43, -0.12)]],
		white: [[Vector3(0.012, 0.05, 0.24), Vector3(0.072, 0.3, 0)]],
	})
	_save("items/heavy_armor_mesh", {
		Color(0.26, 0.28, 0.2): [[Vector3(0.26, 0.42, 0.46), Vector3(0, 0.24, 0)], [Vector3(0.2, 0.14, 0.14), Vector3(0, 0.48, 0.24), Vector3(24, 0, 0)],
			[Vector3(0.2, 0.14, 0.14), Vector3(0, 0.48, -0.24), Vector3(-24, 0, 0)], [Vector3(0.2, 0.09, 0.26), Vector3(0, 0.49, 0)]],
		STEEL: [[Vector3(0.04, 0.3, 0.32), Vector3(0.14, 0.28, 0)], [Vector3(0.04, 0.12, 0.22), Vector3(0.14, 0.06, 0)]],
	})
	_save("items/chest_rig_mesh", {
		khaki: [[Vector3(0.08, 0.12, 0.38), Vector3(0, 0.1, 0)], [Vector3(0.03, 0.26, 0.04), Vector3(0, 0.26, 0.1), Vector3(-14, 0, 0)], [Vector3(0.03, 0.26, 0.04), Vector3(0, 0.26, -0.1), Vector3(14, 0, 0)]],
		DARK_OLIVE: [[Vector3(0.05, 0.12, 0.08), Vector3(0.05, 0.1, 0.12)], [Vector3(0.05, 0.12, 0.08), Vector3(0.05, 0.1, 0.02)], [Vector3(0.05, 0.12, 0.08), Vector3(0.05, 0.1, -0.08)]],
	})
	_save("items/assault_rig_mesh", {
		DARK_OLIVE: [[Vector3(0.17, 0.36, 0.42), Vector3(0, 0.19, 0)], [Vector3(0.15, 0.12, 0.07), Vector3(0, 0.42, 0.13)], [Vector3(0.15, 0.12, 0.07), Vector3(0, 0.42, -0.13)]],
		BLACK: [[Vector3(0.06, 0.14, 0.1), Vector3(0.1, 0.1, 0.14)], [Vector3(0.06, 0.14, 0.1), Vector3(0.1, 0.1, 0.02)], [Vector3(0.06, 0.14, 0.1), Vector3(0.1, 0.1, -0.1)],
			[Vector3(0.05, 0.08, 0.12), Vector3(0.1, 0.28, 0.1)], [Vector3(0.03, 0.16, 0.03), Vector3(0.1, 0.34, -0.14)]],
	})
	_pack("items/school_bag_mesh", Vector3(0.14, 0.34, 0.26), Color(0.2, 0.36, 0.6), Color(0.85, 0.65, 0.2), [])
	_pack("items/hiking_pack_mesh", Vector3(0.22, 0.56, 0.32), Color(0.75, 0.36, 0.14), Color(0.22, 0.24, 0.26),
			[[Vector3(0.12, 0.12, 0.42), Vector3(0, 0.66, 0)], [Vector3(0.1, 0.2, 0.06), Vector3(0, 0.18, 0.18)], [Vector3(0.1, 0.2, 0.06), Vector3(0, 0.18, -0.18)]])
	_pack("items/military_pack_mesh", Vector3(0.28, 0.58, 0.38), OLIVE, DARK_OLIVE,
			[[Vector3(0.16, 0.24, 0.08), Vector3(0, 0.2, 0.22)], [Vector3(0.16, 0.24, 0.08), Vector3(0, 0.2, -0.22)], [Vector3(0.14, 0.14, 0.46), Vector3(0, 0.68, 0)]])
	_gloves("items/tactical_gloves_mesh", BLACK, Color(0.3, 0.32, 0.24))
	_gloves("items/work_gloves_mesh", Color(0.68, 0.5, 0.28), Color(0.45, 0.28, 0.16))
	_pants("items/jeans_mesh", Color(0.22, 0.32, 0.5), Color(0.38, 0.26, 0.16), false)
	_pants("items/combat_pants_mesh", Color(0.36, 0.36, 0.25), BLACK, true)
	_shoes("items/sneakers_mesh", Color(0.8, 0.24, 0.18), white, 0.05)
	_shoes("items/work_boots_mesh", Color(0.62, 0.42, 0.2), STEEL, 0.15)
	_save("items/tool_belt_mesh", {
		Color(0.45, 0.29, 0.16): [[Vector3(0.12, 0.05, 0.36), Vector3(0, 0.1, 0)], [Vector3(0.06, 0.15, 0.1), Vector3(0.08, 0.075, 0.12)], [Vector3(0.06, 0.15, 0.1), Vector3(0.08, 0.075, -0.12)]],
		STEEL: [[Vector3(0.02, 0.16, 0.02), Vector3(0.08, 0.15, 0.12)], [Vector3(0.03, 0.03, 0.08), Vector3(0.08, 0.23, 0.12)]],
		red: [[Vector3(0.025, 0.1, 0.025), Vector3(0.08, 0.18, -0.12)]],
	})
	var shells := []
	for i in 8:
		shells.append([Vector3(0.024, 0.06, 0.022), Vector3(0.07, 0.065, -0.15 + i * 0.043)])
	_save("items/ammo_belt_mesh", {BLACK: [[Vector3(0.12, 0.05, 0.36), Vector3(0, 0.05, 0)]], Color(0.8, 0.6, 0.22): shells})
	_shirt("items/leather_jacket_mesh", Color(0.2, 0.14, 0.11), Color(0.32, 0.23, 0.17))
	_shirt("items/camo_jacket_mesh", Color(0.36, 0.4, 0.26), Color(0.24, 0.25, 0.16))
	_save("items/medic_bag_mesh", {
		white: [[Vector3(0.11, 0.22, 0.32), Vector3(0, 0.11, 0)], [Vector3(0.015, 0.34, 0.03), Vector3(0, 0.35, 0.075), Vector3(-22, 0, 0)], [Vector3(0.015, 0.34, 0.03), Vector3(0, 0.35, -0.075), Vector3(22, 0, 0)]],
		red: [[Vector3(0.118, 0.13, 0.04), Vector3(0, 0.11, 0)], [Vector3(0.118, 0.04, 0.13), Vector3(0, 0.11, 0)]],
	})


func _extra_weapons() -> void:
	var blade := SILVER
	_save("items/machete_mesh", {
		blade: [[Vector3(0.006, 0.045, 0.3), Vector3(0, 0.0, -0.2)], [Vector3(0.006, 0.06, 0.12), Vector3(0, -0.006, -0.36)]],
		WOOD: [[Vector3(0.024, 0.032, 0.13), Vector3(0, 0, 0.03)]],
		BLACK: [[Vector3(0.016, 0.055, 0.014), Vector3(0, 0, -0.045)]],
	})
	_save("items/baseball_bat_mesh", {
		Color(0.72, 0.54, 0.32): [[Vector3(0.03, 0.03, 0.3), Vector3(0, 0, 0.02)], [Vector3(0.045, 0.045, 0.2), Vector3(0, 0, -0.2)], [Vector3(0.06, 0.06, 0.32), Vector3(0, 0, -0.44)]],
		BLACK: [[Vector3(0.034, 0.034, 0.16), Vector3(0, 0, 0.1)], [Vector3(0.045, 0.045, 0.02), Vector3(0, 0, 0.19)]],
	})
	_save("items/crowbar_mesh", {
		Color(0.62, 0.16, 0.12): [[Vector3(0.024, 0.024, 0.56), Vector3(0, 0, -0.14)], [Vector3(0.024, 0.09, 0.024), Vector3(0, -0.035, -0.42), Vector3(20, 0, 0)]],
		STEEL: [[Vector3(0.036, 0.014, 0.09), Vector3(0, -0.08, -0.39), Vector3(35, 0, 0)], [Vector3(0.034, 0.014, 0.08), Vector3(0, 0.006, 0.17), Vector3(-12, 0, 0)]],
	})
	_save("items/katana_mesh", {
		Color(0.8, 0.82, 0.85, 0.5): [[Vector3(0.005, 0.028, 0.36), Vector3(0, 0, -0.26)], [Vector3(0.005, 0.026, 0.32), Vector3(0, 0.012, -0.58), Vector3(4, 0, 0)]],
		BLACK: [[Vector3(0.024, 0.03, 0.22), Vector3(0, 0, 0.05)]],
		Color(0.75, 0.58, 0.2): [[Vector3(0.055, 0.06, 0.012), Vector3(0, 0, -0.07)], [Vector3(0.028, 0.034, 0.015), Vector3(0, 0, 0.165)]],
	})
	_save("items/heavy_pistol_mesh", {
		Color(0.62, 0.64, 0.67, 0.5): [[Vector3(0.036, 0.05, 0.27), Vector3(0, 0.012, -0.09)], [Vector3(0.006, 0.012, 0.01), Vector3(0, 0.042, -0.21)], [Vector3(0.02, 0.012, 0.01), Vector3(0, 0.042, 0.03)]],
		BLACK: [[Vector3(0.03, 0.03, 0.16), Vector3(0, -0.022, -0.05)], [Vector3(0.034, 0.12, 0.052), Vector3(0, -0.075, 0.025), Vector3(-14, 0, 0)], [Vector3(0.01, 0.03, 0.05), Vector3(0, -0.05, -0.05)]],
	})
	_save("items/sawed_off_mesh", {
		STEEL: [[Vector3(0.022, 0.024, 0.28), Vector3(0.012, 0.012, -0.18)], [Vector3(0.022, 0.024, 0.28), Vector3(-0.012, 0.012, -0.18)], [Vector3(0.046, 0.05, 0.1), Vector3(0, 0, 0)], [Vector3(0.006, 0.01, 0.006), Vector3(0, 0.029, -0.31)]],
		WOOD: [[Vector3(0.046, 0.03, 0.15), Vector3(0, -0.014, -0.13)], [Vector3(0.034, 0.11, 0.045), Vector3(0, -0.05, 0.07), Vector3(-35, 0, 0)]],
	})
	_save("items/battle_rifle_mesh", {
		Color(0.4, 0.36, 0.26): [[Vector3(0.046, 0.05, 0.24), Vector3(0, -0.004, -0.27)], [Vector3(0.038, 0.09, 0.24), Vector3(0, -0.02, 0.26)], [Vector3(0.03, 0.09, 0.042), Vector3(0, -0.07, 0.09), Vector3(-16, 0, 0)]],
		STEEL: [[Vector3(0.044, 0.064, 0.3), Vector3(0, 0, 0)], [Vector3(0.018, 0.018, 0.28), Vector3(0, 0.008, -0.5)], [Vector3(0.028, 0.028, 0.06), Vector3(0, 0.008, -0.63)],
			[Vector3(0.028, 0.12, 0.075), Vector3(0, -0.09, -0.07), Vector3(5, 0, 0)], [Vector3(0.006, 0.046, 0.012), Vector3(0, 0.04, -0.56)]],
		BLACK: [[Vector3(0.006, 0.024, 0.012), Vector3(0.011, 0.054, 0.05)], [Vector3(0.006, 0.024, 0.012), Vector3(-0.011, 0.054, 0.05)], [Vector3(0.026, 0.012, 0.2), Vector3(0, 0.037, 0)]],
	})
	_save("items/lever_rifle_mesh", {
		Color(0.72, 0.55, 0.24, 0.5): [[Vector3(0.036, 0.062, 0.18), Vector3(0, 0, 0)]],
		STEEL: [[Vector3(0.02, 0.022, 0.52), Vector3(0, 0.014, -0.35)], [Vector3(0.018, 0.018, 0.42), Vector3(0, -0.01, -0.3)], [Vector3(0.006, 0.014, 0.008), Vector3(0, 0.032, -0.59)],
			[Vector3(0.022, 0.012, 0.012), Vector3(0, 0.037, 0.06)], [Vector3(0.012, 0.01, 0.12), Vector3(0, -0.085, 0.09)], [Vector3(0.012, 0.05, 0.01), Vector3(0, -0.06, 0.035)], [Vector3(0.012, 0.05, 0.01), Vector3(0, -0.06, 0.145)]],
		WOOD: [[Vector3(0.042, 0.042, 0.2), Vector3(0, -0.006, -0.2)], [Vector3(0.034, 0.062, 0.28), Vector3(0, -0.034, 0.22), Vector3(9, 0, 0)]],
	})


func _buildings() -> void:
	var planks := []
	for i in 7:
		planks.append([Vector3(0.24, 1.45 + 0.1 * (i % 2), 0.04), Vector3(-0.86 + i * 0.287, 0.78, 0.04)])
	_save("buildings/fence_mesh", {
		PLANK: planks,
		WOOD: [
			[Vector3(0.1, 1.6, 0.08), Vector3(-0.93, 0.8, -0.02)], [Vector3(0.1, 1.6, 0.08), Vector3(0.93, 0.8, -0.02)],
			[Vector3(1.96, 0.1, 0.04), Vector3(0, 0.4, 0)], [Vector3(1.96, 0.1, 0.04), Vector3(0, 1.2, 0)],
		],
	})
	_save("buildings/gate_mesh", {
		WOOD: [
			[Vector3(0.14, 2.3, 0.14), Vector3(-0.58, 1.15, 0)], [Vector3(0.14, 2.3, 0.14), Vector3(0.58, 1.15, 0)],
			[Vector3(1.3, 0.12, 0.14), Vector3(0, 2.24, 0)],
		],
	})
	_save("buildings/generator_mesh", {
		Color(0.72, 0.5, 0.14): [[Vector3(0.8, 0.5, 0.5), Vector3(0, 0.33, 0)]],
		BLACK: [
			[Vector3(0.9, 0.06, 0.06), Vector3(0, 0.05, 0.22)], [Vector3(0.9, 0.06, 0.06), Vector3(0, 0.05, -0.22)],
			[Vector3(0.3, 0.3, 0.03), Vector3(-0.18, 0.34, 0.26)], [Vector3(0.05, 0.3, 0.05), Vector3(0.3, 0.7, -0.15)],
		],
		STEEL: [[Vector3(0.4, 0.1, 0.36), Vector3(-0.08, 0.62, 0)]],
	})
	_save("buildings/stall_mesh", {
		PLANK: [
			[Vector3(2.6, 0.07, 0.8), Vector3(0, 0.97, 0)], [Vector3(2.5, 0.86, 0.05), Vector3(0, 0.5, 0.3)],
			[Vector3(0.05, 0.86, 0.6), Vector3(1.24, 0.5, 0)], [Vector3(0.05, 0.86, 0.6), Vector3(-1.24, 0.5, 0)],
			[Vector3(0.7, 0.5, 0.5), Vector3(1.0, 0.25, -1.1)], [Vector3(0.5, 0.4, 0.45), Vector3(1.05, 0.7, -1.1)],
			[Vector3(0.6, 0.45, 0.5), Vector3(-1.0, 0.23, -1.1)],
		],
		WOOD: [
			[Vector3(0.08, 2.3, 0.08), Vector3(1.32, 1.15, 0.42)], [Vector3(0.08, 2.3, 0.08), Vector3(-1.32, 1.15, 0.42)],
			[Vector3(0.08, 2.5, 0.08), Vector3(1.32, 1.25, -1.4)], [Vector3(0.08, 2.5, 0.08), Vector3(-1.32, 1.25, -1.4)],
		],
		Color(0.72, 0.42, 0.16): [
			[Vector3(0.58, 0.04, 2.3), Vector3(-1.16, 2.4, -0.45), Vector3(6, 0, 0)], [Vector3(0.58, 0.04, 2.3), Vector3(0, 2.4, -0.45), Vector3(6, 0, 0)],
			[Vector3(0.58, 0.04, 2.3), Vector3(1.16, 2.4, -0.45), Vector3(6, 0, 0)],
		],
		Color(0.86, 0.8, 0.66): [
			[Vector3(0.58, 0.04, 2.3), Vector3(-0.58, 2.4, -0.45), Vector3(6, 0, 0)], [Vector3(0.58, 0.04, 2.3), Vector3(0.58, 2.4, -0.45), Vector3(6, 0, 0)],
		],
		OLIVE: [[Vector3(0.34, 0.2, 0.24), Vector3(-0.85, 1.1, 0.05)]],
		STEEL: [[Vector3(0.12, 0.16, 0.12), Vector3(0.8, 1.08, 0.1)], [Vector3(0.12, 0.16, 0.12), Vector3(0.95, 1.08, 0)], [Vector3(0.26, 0.2, 0.14), Vector3(0.45, 1.1, -0.1)]],
	})
	_save("buildings/campfire_mesh", {
		WOOD: [
			[Vector3(0.1, 0.1, 0.7), Vector3(0.08, 0.08, 0)], [Vector3(0.1, 0.1, 0.7), Vector3(-0.1, 0.09, 0.02)],
			[Vector3(0.7, 0.1, 0.1), Vector3(0, 0.17, 0.09)], [Vector3(0.7, 0.1, 0.1), Vector3(0.02, 0.17, -0.1)],
		],
		Color(0.42, 0.41, 0.4): [
			[Vector3(0.2, 0.14, 0.18), Vector3(0.42, 0.07, 0)], [Vector3(0.2, 0.13, 0.18), Vector3(-0.42, 0.06, 0.03)],
			[Vector3(0.18, 0.14, 0.2), Vector3(0.02, 0.07, 0.42)], [Vector3(0.18, 0.12, 0.2), Vector3(-0.02, 0.06, -0.42)],
			[Vector3(0.19, 0.12, 0.19), Vector3(0.3, 0.06, 0.3)], [Vector3(0.18, 0.13, 0.18), Vector3(-0.3, 0.06, 0.3)],
			[Vector3(0.18, 0.13, 0.19), Vector3(0.3, 0.06, -0.3)], [Vector3(0.19, 0.12, 0.18), Vector3(-0.3, 0.06, -0.3)],
		],
	})
	# Bàn chế tạo: lưới 3 x 3 trên mặt, cưa và búa treo hai bên.
	var lines: Array = []
	for at: float in [-0.33, -0.11, 0.11, 0.33]:
		lines.append([Vector3(0.7, 0.012, 0.03), Vector3(0, 0.952, at)])
		lines.append([Vector3(0.03, 0.012, 0.7), Vector3(at, 0.952, 0)])
	_save("buildings/crafting_table_mesh", {
		PLANK: [[Vector3(1.0, 0.12, 1.0), Vector3(0, 0.89, 0)], [Vector3(0.84, 0.7, 0.84), Vector3(0, 0.45, 0)]],
		WOOD: lines + [
			[Vector3(0.12, 0.83, 0.12), Vector3(0.43, 0.415, 0.43)], [Vector3(0.12, 0.83, 0.12), Vector3(-0.43, 0.415, 0.43)],
			[Vector3(0.12, 0.83, 0.12), Vector3(0.43, 0.415, -0.43)], [Vector3(0.12, 0.83, 0.12), Vector3(-0.43, 0.415, -0.43)],
			[Vector3(0.96, 0.1, 0.96), Vector3(0, 0.08, 0)],
			[Vector3(0.04, 0.34, 0.03), Vector3(0.12, 0.42, 0.44), Vector3(0, 0, 12)],
			[Vector3(0.12, 0.09, 0.03), Vector3(-0.27, 0.6, 0.44)], [Vector3(0.03, 0.34, 0.04), Vector3(0.44, 0.42, 0)],
		],
		STEEL: [
			[Vector3(0.18, 0.08, 0.05), Vector3(0.085, 0.6, 0.45), Vector3(0, 0, 12)],
			[Vector3(0.05, 0.36, 0.012), Vector3(-0.27, 0.38, 0.435)], [Vector3(0.05, 0.08, 0.2), Vector3(0.45, 0.6, 0)],
		],
	})
	_save("buildings/lamp_mesh", {
		WOOD: [[Vector3(0.09, 2.5, 0.09), Vector3(0, 1.25, 0)], [Vector3(0.4, 0.06, 0.4), Vector3(0, 0.03, 0)]],
		STEEL: [[Vector3(0.05, 0.05, 0.45), Vector3(0, 2.45, 0.2)], [Vector3(0.22, 0.06, 0.22), Vector3(0, 2.42, 0.4)]],
	})
	_crate()
	_save("buildings/door_mesh", {
		Color(0.42, 0.27, 0.16): [[Vector3(0.94, 2.06, 0.05), Vector3.ZERO]],
		Color(0.5, 0.33, 0.2): [
			[Vector3(0.62, 0.72, 0.062), Vector3(0, 0.52, 0)], [Vector3(0.62, 0.86, 0.062), Vector3(0, -0.46, 0)],
		],
		Color(0.72, 0.66, 0.48, 0.5): [
			[Vector3(0.05, 0.16, 0.07), Vector3(0.38, -0.04, 0)], [Vector3(0.12, 0.025, 0.025), Vector3(0.34, -0.02, 0.065)],
			[Vector3(0.12, 0.025, 0.025), Vector3(0.34, -0.02, -0.065)], [Vector3(0.02, 0.02, 0.14), Vector3(0.38, -0.02, 0)],
		],
	})


func _pistol() -> void:
	_save("items/pistol_mesh", {
		STEEL: [
			[Vector3(0.028, 0.032, 0.19), Vector3(0, 0, -0.045)], [Vector3(0.006, 0.009, 0.008), Vector3(0, 0.02, -0.132)],
			[Vector3(0.005, 0.009, 0.008), Vector3(0.008, 0.02, 0.04)], [Vector3(0.005, 0.009, 0.008), Vector3(-0.008, 0.02, 0.04)],
			[Vector3(0.031, 0.022, 0.006), Vector3(0, 0.002, 0.022)], [Vector3(0.031, 0.022, 0.006), Vector3(0, 0.002, 0.034)],
		],
		BLACK: [[Vector3(0.024, 0.02, 0.15), Vector3(0, -0.026, -0.03)], [Vector3(0.006, 0.028, 0.045), Vector3(0, -0.048, -0.035)]],
		Color(0.32, 0.22, 0.15): [[Vector3(0.027, 0.1, 0.044), Vector3(0, -0.08, 0.03), Vector3(-14, 0, 0)]],
	})


func _tube(radius: float, length: float, sides := 10) -> CylinderMesh:
	var tube := CylinderMesh.new()
	tube.top_radius = radius
	tube.bottom_radius = radius
	tube.height = length
	tube.radial_segments = sides
	tube.rings = 0
	return tube


## Ống nằm dọc theo nòng súng.
func _barrel(radius: float, length: float, at: Vector3, sides := 10) -> Array:
	return [_tube(radius, length, sides), at, Vector3(90, 0, 0)]


## Chân chống gập dưới ốp lót tay.
func _bipod(z: float, y: float) -> Array:
	return [[Vector3(0.012, 0.012, 0.2), Vector3(0.018, y, z)], [Vector3(0.012, 0.012, 0.2), Vector3(-0.018, y, z)], [Vector3(0.05, 0.014, 0.02), Vector3(0, y + 0.01, z - 0.09)]]


## Súng có tên riêng, mỗi khẩu một loại đạn.
func _named_weapons() -> void:
	_pistol()
	var rails := []
	for i in 7:
		rails.append([Vector3(0.024, 0.006, 0.012), Vector3(0, 0.043, 0.1 - i * 0.026)])
	for i in 6:
		rails.append([Vector3(0.022, 0.006, 0.012), Vector3(0, 0.036, -0.15 - i * 0.03)])
	_save("items/m4a1_mesh", {
		BLACK: [
			[Vector3(0.04, 0.042, 0.25), Vector3(0, 0.014, 0.0)], [Vector3(0.036, 0.036, 0.2), Vector3(0, -0.02, 0.015)],
			[Vector3(0.046, 0.05, 0.2), Vector3(0, 0.006, -0.225)], [Vector3(0.05, 0.014, 0.19), Vector3(0, 0.006, -0.225)],
			[Vector3(0.036, 0.09, 0.11), Vector3(0, -0.018, 0.3)], [Vector3(0.03, 0.045, 0.09), Vector3(0, 0.002, 0.215)], [Vector3(0.04, 0.1, 0.018), Vector3(0, -0.02, 0.36)],
			[Vector3(0.03, 0.095, 0.04), Vector3(0, -0.078, 0.09), Vector3(-18, 0, 0)],
		],
		GUNMETAL: [
			_barrel(0.0085, 0.22, Vector3(0, 0.006, -0.42)), _barrel(0.013, 0.05, Vector3(0, 0.006, -0.545)), _barrel(0.014, 0.16, Vector3(0, 0.004, 0.18)),
			[Vector3(0.024, 0.075, 0.06), Vector3(0, -0.07, -0.055), Vector3(6, 0, 0)], [Vector3(0.024, 0.075, 0.058), Vector3(0, -0.135, -0.069), Vector3(16, 0, 0)],
			[Vector3(0.018, 0.04, 0.02), Vector3(0, 0.032, -0.345)], [Vector3(0.005, 0.022, 0.006), Vector3(0, 0.058, -0.345)],
			[Vector3(0.006, 0.024, 0.012), Vector3(0.01, 0.056, 0.09)], [Vector3(0.006, 0.024, 0.012), Vector3(-0.01, 0.056, 0.09)],
			[Vector3(0.006, 0.006, 0.05), Vector3(0, -0.055, 0.035)], [Vector3(0.042, 0.018, 0.05), Vector3(0, 0.014, -0.01)],
		] + rails,
	})
	_save("items/awm_mesh", {
		Color(0.35, 0.4, 0.25): [
			[Vector3(0.048, 0.05, 0.46), Vector3(0, -0.022, -0.1)], [Vector3(0.042, 0.075, 0.1), Vector3(0, -0.018, 0.17)],
			[Vector3(0.04, 0.05, 0.2), Vector3(0, 0.002, 0.3)], [Vector3(0.04, 0.035, 0.2), Vector3(0, -0.078, 0.29), Vector3(-6, 0, 0)],
			[Vector3(0.04, 0.12, 0.05), Vector3(0, -0.03, 0.38)], [Vector3(0.034, 0.09, 0.045), Vector3(0, -0.08, 0.14), Vector3(-14, 0, 0)],
		],
		GUNMETAL: [
			_barrel(0.017, 0.3, Vector3(0, 0.02, -0.02)), _barrel(0.0125, 0.62, Vector3(0, 0.02, -0.48)), _barrel(0.02, 0.08, Vector3(0, 0.02, -0.82)),
			[Vector3(0.044, 0.016, 0.014), Vector3(0, 0.02, -0.805)], [Vector3(0.044, 0.016, 0.014), Vector3(0, 0.02, -0.835)],
			[Vector3(0.026, 0.01, 0.2), Vector3(0, 0.038, -0.02)], [Vector3(0.034, 0.07, 0.09), Vector3(0, -0.075, -0.03)],
			[Vector3(0.06, 0.011, 0.011), Vector3(0.04, 0.008, 0.1), Vector3(0, 0, -28)], [Vector3(0.02, 0.02, 0.02), Vector3(0.068, -0.006, 0.1)],
			[Vector3(0.005, 0.03, 0.008), Vector3(0, 0.045, -0.76)], [Vector3(0.02, 0.016, 0.008), Vector3(0, 0.05, 0.07)],
		],
		BLACK: [[Vector3(0.044, 0.13, 0.02), Vector3(0, -0.03, 0.413)]] + _bipod(-0.36, -0.052),
	})
	_save("items/m700_mesh", {
		Color(0.45, 0.28, 0.15): [
			[Vector3(0.044, 0.046, 0.42), Vector3(0, -0.02, -0.13)], [Vector3(0.036, 0.06, 0.12), Vector3(0, -0.032, 0.12), Vector3(14, 0, 0)],
			[Vector3(0.036, 0.09, 0.22), Vector3(0, -0.052, 0.27), Vector3(6, 0, 0)],
		],
		STEEL: [
			_barrel(0.0155, 0.24, Vector3(0, 0.016, 0.0)), _barrel(0.0105, 0.6, Vector3(0, 0.016, -0.42)),
			[Vector3(0.024, 0.009, 0.16), Vector3(0, 0.033, -0.01)], [Vector3(0.05, 0.01, 0.01), Vector3(0.036, 0.006, 0.085), Vector3(0, 0, -30)],
			_barrel(0.011, 0.02, Vector3(0.06, -0.008, 0.085), 6), [Vector3(0.005, 0.016, 0.008), Vector3(0, 0.034, -0.7)], [Vector3(0.016, 0.014, 0.008), Vector3(0, 0.043, 0.05)],
			[Vector3(0.008, 0.008, 0.06), Vector3(0, -0.06, 0.07)],
		],
		BLACK: [[Vector3(0.038, 0.1, 0.018), Vector3(0, -0.066, 0.385), Vector3(6, 0, 0)]],
	})
	_save("items/m82_mesh", {
		Color(0.5, 0.44, 0.32): [
			[Vector3(0.056, 0.075, 0.44), Vector3(0, 0.0, -0.05)], [Vector3(0.05, 0.09, 0.13), Vector3(0, -0.02, 0.24)], [Vector3(0.062, 0.035, 0.24), Vector3(0, -0.024, -0.24)],
		],
		GUNMETAL: [
			_barrel(0.016, 0.52, Vector3(0, 0.012, -0.52)), [Vector3(0.07, 0.034, 0.03), Vector3(0, 0.012, -0.8)], [Vector3(0.06, 0.034, 0.03), Vector3(0, 0.012, -0.84)],
			[Vector3(0.036, 0.03, 0.1), Vector3(0, 0.012, -0.82)], [Vector3(0.028, 0.01, 0.26), Vector3(0, 0.043, -0.04)], [Vector3(0.04, 0.13, 0.1), Vector3(0, -0.095, -0.02), Vector3(4, 0, 0)],
			[Vector3(0.006, 0.032, 0.008), Vector3(0, 0.055, -0.25)], [Vector3(0.02, 0.018, 0.008), Vector3(0, 0.06, 0.08)], [Vector3(0.05, 0.012, 0.012), Vector3(0.045, 0.012, 0.03)],
		],
		BLACK: [[Vector3(0.034, 0.1, 0.045), Vector3(0, -0.085, 0.13), Vector3(-14, 0, 0)], [Vector3(0.05, 0.13, 0.03), Vector3(0, -0.02, 0.315)]] + _bipod(-0.36, -0.05),
	})
	_save("items/p90_mesh", {
		BLACK: [
			[Vector3(0.048, 0.07, 0.42), Vector3(0, -0.01, 0.06)], [Vector3(0.044, 0.06, 0.2), Vector3(0, -0.06, 0.17)], [Vector3(0.036, 0.075, 0.035), Vector3(0, -0.07, -0.02), Vector3(-12, 0, 0)],
			[Vector3(0.036, 0.03, 0.12), Vector3(0, -0.105, -0.03)], [Vector3(0.036, 0.05, 0.035), Vector3(0, -0.07, -0.1), Vector3(-20, 0, 0)],
		],
		Color(0.42, 0.36, 0.25): [[Vector3(0.04, 0.024, 0.3), Vector3(0, 0.038, 0.09)]],
		GUNMETAL: [
			_barrel(0.0085, 0.09, Vector3(0, 0.0, -0.19)), _barrel(0.013, 0.04, Vector3(0, 0.0, -0.24)), [Vector3(0.022, 0.03, 0.07), Vector3(0, 0.038, -0.09)],
			[Vector3(0.005, 0.014, 0.006), Vector3(0, 0.058, -0.12)], [Vector3(0.016, 0.012, 0.006), Vector3(0, 0.058, -0.06)],
		],
	})


## Gốc là chỗ chạm vào súng: đáy ống ngắm, đuôi ống đầu nòng, đỉnh tay cầm và băng đạn.
func _attachments() -> void:
	var lens := Color(0.25, 0.45, 0.6, 0.5)
	_save("items/red_dot_mesh", {
		BLACK: [
			[Vector3(0.028, 0.012, 0.06), Vector3(0, 0.006, 0)], [Vector3(0.005, 0.032, 0.04), Vector3(0.017, 0.026, 0)], [Vector3(0.005, 0.032, 0.04), Vector3(-0.017, 0.026, 0)],
			[Vector3(0.039, 0.005, 0.044), Vector3(0, 0.044, 0)],
		],
		Color(1.0, 0.12, 0.08, 0.0): [[Vector3(0.0022, 0.0022, 0.002), Vector3(0, 0.027, -0.018)]],
	})
	_save("items/scope_4x_mesh", {
		BLACK: [
			_barrel(0.0155, 0.13, Vector3(0, 0.036, 0)), _barrel(0.021, 0.045, Vector3(0, 0.036, -0.08), 12), _barrel(0.019, 0.04, Vector3(0, 0.036, 0.08), 12),
			[Vector3(0.016, 0.022, 0.016), Vector3(0, 0.058, 0)], [Vector3(0.022, 0.014, 0.016), Vector3(0.02, 0.036, 0)],
		],
		GUNMETAL: [[Vector3(0.026, 0.024, 0.016), Vector3(0, 0.012, -0.04)], [Vector3(0.026, 0.024, 0.016), Vector3(0, 0.012, 0.04)]],
		lens: [_barrel(0.0175, 0.003, Vector3(0, 0.036, -0.103), 12), _barrel(0.0155, 0.003, Vector3(0, 0.036, 0.101), 12)],
	})
	_save("items/scope_8x_mesh", {
		BLACK: [
			_barrel(0.0165, 0.2, Vector3(0, 0.044, 0)), _barrel(0.028, 0.08, Vector3(0, 0.044, -0.13), 12), _barrel(0.022, 0.06, Vector3(0, 0.044, 0.12), 12),
			[Vector3(0.02, 0.03, 0.02), Vector3(0, 0.07, 0)], [Vector3(0.03, 0.018, 0.02), Vector3(0.024, 0.044, 0)], [Vector3(0.03, 0.018, 0.02), Vector3(-0.024, 0.044, 0)],
		],
		GUNMETAL: [[Vector3(0.028, 0.032, 0.02), Vector3(0, 0.016, -0.06)], [Vector3(0.028, 0.032, 0.02), Vector3(0, 0.016, 0.06)]],
		lens: [_barrel(0.024, 0.003, Vector3(0, 0.044, -0.171), 12), _barrel(0.018, 0.003, Vector3(0, 0.044, 0.151), 12)],
	})
	_save("items/suppressor_mesh", {
		BLACK: [_barrel(0.0185, 0.17, Vector3(0, 0, -0.085), 12)],
		GUNMETAL: [_barrel(0.0195, 0.012, Vector3(0, 0, -0.02), 12), _barrel(0.0195, 0.012, Vector3(0, 0, -0.15), 12), _barrel(0.007, 0.004, Vector3(0, 0, -0.172), 8)],
	})
	_save("items/compensator_mesh", {
		STEEL: [_barrel(0.016, 0.07, Vector3(0, 0, -0.035), 10)],
		BLACK: [[Vector3(0.036, 0.009, 0.012), Vector3(0, 0, -0.022)], [Vector3(0.036, 0.009, 0.012), Vector3(0, 0, -0.045)], [Vector3(0.009, 0.034, 0.012), Vector3(0, 0, -0.034)]],
	})
	_save("items/vertical_grip_mesh", {
		BLACK: [[Vector3(0.028, 0.012, 0.05), Vector3(0, -0.006, 0)], [_tube(0.0145, 0.085, 8), Vector3(0, -0.052, 0)], [_tube(0.017, 0.014, 8), Vector3(0, -0.092, 0)]],
	})
	_save("items/laser_sight_mesh", {
		BLACK: [[Vector3(0.026, 0.026, 0.075), Vector3(0, -0.013, 0)], [Vector3(0.03, 0.01, 0.02), Vector3(0, -0.013, 0.02)]],
		Color(1.0, 0.15, 0.1, 0.0): [[Vector3(0.008, 0.008, 0.004), Vector3(0, -0.013, -0.038)]],
	})
	_save("items/extended_mag_mesh", {
		GUNMETAL: [[Vector3(0.027, 0.085, 0.06), Vector3(0, -0.03, -0.006), Vector3(16, 0, 0)]],
		BLACK: [[Vector3(0.032, 0.014, 0.068), Vector3(0, -0.074, -0.018), Vector3(16, 0, 0)]],
	})
	_save("items/quick_mag_mesh", {
		GUNMETAL: [[Vector3(0.028, 0.03, 0.062), Vector3(0, -0.006, 0), Vector3(16, 0, 0)]],
		Color(0.7, 0.42, 0.12): [[Vector3(0.032, 0.02, 0.066), Vector3(0, -0.026, -0.005), Vector3(16, 0, 0)], [Vector3(0.012, 0.028, 0.03), Vector3(0, -0.044, -0.008), Vector3(16, 0, 0)]],
	})


## Hộp đạn hé nắp, mỗi cỡ đạn một màu và số viên lộ ra.
func _ammo() -> void:
	for entry: Array in [["9mm", Color(0.72, 0.6, 0.35), 5, 0.006], ["12g", Color(0.66, 0.2, 0.16), 3, 0.011], ["762", Color(0.42, 0.48, 0.28), 4, 0.008], ["556", Color(0.28, 0.42, 0.36), 5, 0.006],
			["308", Color(0.55, 0.36, 0.2), 4, 0.008], ["338", Color(0.3, 0.36, 0.52), 3, 0.01], ["50bmg", Color(0.24, 0.25, 0.22), 2, 0.014], ["57", Color(0.5, 0.52, 0.56), 6, 0.005]]:
		var rounds := []
		var count: int = entry[2]
		for i in count:
			var z := lerpf(-0.04, 0.04, (i + 0.5) / count)
			for x: float in [-0.016, 0.016]:
				rounds.append([_tube(entry[3], 0.03, 6), Vector3(x, 0.044, z)])
		var color: Color = entry[1]
		_save("items/ammo_%s_mesh" % entry[0], {
			color: [[Vector3(0.07, 0.042, 0.11), Vector3(0, 0.021, 0)]],
			color.lightened(0.45): [[Vector3(0.0715, 0.014, 0.08), Vector3(0, 0.022, 0)]],
			BRASS: rounds,
		})


func _crate() -> void:
	var green := Color(0.27, 0.33, 0.2)
	var trim := Color(0.18, 0.22, 0.14)
	var lid := {trim: [[Vector3(1.26, 0.1, 0.66), Vector3(0, 0.55, 0)]], STEEL: [[Vector3(0.08, 0.08, 0.02), Vector3(-0.35, 0.52, 0.335)], [Vector3(0.08, 0.08, 0.02), Vector3(0.35, 0.52, 0.335)]]}
	var closed := lid.duplicate()
	closed[green] = [[Vector3(1.2, 0.5, 0.6), Vector3(0, 0.25, 0)]]
	_save("buildings/crate_mesh", closed)
	var opening := OpeningData.new()
	opening.frame = _mesh({
		green: [[Vector3(1.2, 0.5, 0.05), Vector3(0, 0.25, 0.275)], [Vector3(1.2, 0.5, 0.05), Vector3(0, 0.25, -0.275)], [Vector3(0.05, 0.5, 0.5), Vector3(0.575, 0.25, 0)], [Vector3(0.05, 0.5, 0.5), Vector3(-0.575, 0.25, 0)]],
		trim.darkened(0.4): [[Vector3(1.1, 0.04, 0.5), Vector3(0, 0.05, 0)]],
	})
	var pivot := Vector3(0, 0.5, -0.33)
	opening.leaves = [_mesh(lid, -pivot)]
	opening.pivots = [pivot]
	opening.turns = [Vector3(-75, 0, 0)]
	opening.slides = [Vector3.ZERO]
	print("crate_opening: ", error_string(ResourceSaver.save(opening, "res://assets/buildings/crate_opening.tres")))


## Két khóa mã trong căn hộ khởi đầu. Gốc của cánh cửa là bản lề bên trái.
func _safe() -> void:
	var paint := Color(0.2, 0.25, 0.24, 0.8)
	var felt := Color(0.36, 0.1, 0.1)
	_save("buildings/safe_frame_mesh", {
		paint: [
			[Vector3(0.05, 1.45, 0.52), Vector3(-0.375, 0.725, 0)], [Vector3(0.05, 1.45, 0.52), Vector3(0.375, 0.725, 0)], [Vector3(0.8, 0.05, 0.52), Vector3(0, 1.425, 0)],
			[Vector3(0.8, 0.05, 0.52), Vector3(0, 0.025, 0)], [Vector3(0.8, 1.45, 0.05), Vector3(0, 0.725, -0.235)],
		],
		felt: [[Vector3(0.7, 1.35, 0.01), Vector3(0, 0.725, -0.205)], [Vector3(0.7, 0.02, 0.44), Vector3(0, 0.06, 0.01)], [Vector3(0.5, 0.03, 0.05), Vector3(0, 0.4, -0.18)]],
		BRASS: [[Vector3(0.18, 0.05, 0.09), Vector3(-0.2, 0.095, 0.02)], [Vector3(0.18, 0.05, 0.09), Vector3(-0.19, 0.095, 0.13)], [Vector3(0.18, 0.05, 0.09), Vector3(-0.2, 0.145, 0.07), Vector3(0, 12, 0)]],
	})
	var keys := []
	for row in 4:
		for column in 3:
			keys.append([Vector3(0.026, 0.022, 0.01), Vector3(0.545 + column * 0.035, 1.0 - row * 0.032, 0.062)])
	_save("buildings/safe_door_mesh", {
		paint: [[Vector3(0.78, 1.42, 0.06), Vector3(0.39, 0.725, 0.01)]],
		paint.lightened(0.08): [[Vector3(0.64, 1.26, 0.02), Vector3(0.39, 0.725, 0.04)]],
		STEEL: [
			[Vector3(0.03, 0.14, 0.05), Vector3(0.0, 1.2, 0.03)], [Vector3(0.03, 0.14, 0.05), Vector3(0.0, 0.25, 0.03)],
			[Vector3(0.05, 0.05, 0.05), Vector3(0.76, 1.1, -0.02)], [Vector3(0.05, 0.05, 0.05), Vector3(0.76, 0.725, -0.02)], [Vector3(0.05, 0.05, 0.05), Vector3(0.76, 0.35, -0.02)],
		],
		BLACK: [[Vector3(0.14, 0.23, 0.016), Vector3(0.58, 0.985, 0.052)]],
		Color(0.75, 0.76, 0.74): keys,
		Color(0.3, 0.95, 0.45, 0.0): [[Vector3(0.1, 0.028, 0.008), Vector3(0.58, 1.06, 0.062)]],
	})
	_save("buildings/safe_wheel_mesh", {
		SILVER: [
			[_tube(0.03, 0.05, 10), Vector3(0, 0, 0.02), Vector3(90, 0, 0)], [Vector3(0.24, 0.018, 0.018), Vector3(0, 0, 0.04)],
			[Vector3(0.24, 0.018, 0.018), Vector3(0, 0, 0.04), Vector3(0, 0, 60)], [Vector3(0.24, 0.018, 0.018), Vector3(0, 0, 0.04), Vector3(0, 0, 120)],
		],
	})


func _save(path: String, parts: Dictionary) -> void:
	var error := ResourceSaver.save(_mesh(parts), "res://assets/%s.tres" % path)
	print(path, ": ", error_string(error))


## Gộp hết thành một bề mặt dùng vật liệu chung.
func _mesh(parts: Dictionary, offset := Vector3.ZERO) -> ArrayMesh:
	var merger := MeshMerger.new()
	for color: Color in parts:
		for part: Array in parts[color]:
			var angles: Vector3 = part[2] if part.size() > 2 else Vector3.ZERO
			var at := Transform3D(Basis.from_euler(angles * PI / 180.0), part[1] + offset)
			if part[0] is Vector3:
				_add_chamfered(merger, part[0], at, color)
			else:
				merger.add(part[0], at, color)
	return merger.commit()


## Hộp vát cạnh: mặt vát sáng hơn một chút nên nhìn rõ khối dù ít ánh sáng.
func _add_chamfered(merger: MeshMerger, size: Vector3, at: Transform3D, color: Color) -> void:
	var half := size / 2.0
	var bevel := minf(minf(size.x, minf(size.y, size.z)) * BEVEL_RATIO, MAX_BEVEL)
	var edge := Color(color.lightened(0.14), color.a)
	# Điểm của góc `corner` nằm trên mặt vuông góc với `axis`.
	var point := func(corner: Vector3, axis: int) -> Vector3:
		var result := corner * (half - Vector3.ONE * bevel)
		result[axis] = corner[axis] * half[axis]
		return result
	for axis in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		for side: float in [-1.0, 1.0]:
			var corners: Array[Vector3] = []
			for pair: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var corner := Vector3.ZERO
				corner[axis] = side
				corner[u] = pair.x
				corner[v] = pair.y
				corners.append(point.call(corner, axis))
			var normal := Vector3.ZERO
			normal[axis] = side
			merger.add_polygon(corners, normal, at, color)
			# Cạnh vát chạy dọc `v`, nối mặt `axis` với mặt `u`.
			for other: float in [-1.0, 1.0]:
				var low := Vector3.ZERO
				low[axis] = side
				low[u] = other
				low[v] = -1.0
				var high := low
				high[v] = 1.0
				var slope := Vector3.ZERO
				slope[axis] = side
				slope[u] = other
				merger.add_polygon([point.call(low, axis), point.call(high, axis), point.call(high, u), point.call(low, u)], slope.normalized(), at, edge)
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				var corner := Vector3(x, y, z)
				merger.add_polygon([point.call(corner, 0), point.call(corner, 1), point.call(corner, 2)], corner.normalized(), at, edge)
