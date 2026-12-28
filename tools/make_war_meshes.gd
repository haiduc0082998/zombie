extends "res://tools/make_meshes.gd"
## Đồ ăn vặt, súng mới, bệ phóng, lựu đạn và xe cộ. Tách riêng để chạy lại mà không ghi lại các mô hình cũ:
##   godot --headless --path . --script res://tools/make_war_meshes.gd
## Xe và máy bay quay mũi về -Z, gốc ở mặt đất giữa thân.

const TAN := Color(0.58, 0.5, 0.36)
const GLASS := Color(0.2, 0.3, 0.36, 0.5)
const RUBBER := Color(0.09, 0.09, 0.1)
const ARMY := Color(0.29, 0.34, 0.21)
const ARMY_DARK := Color(0.2, 0.24, 0.15)
const RED := Color(0.72, 0.12, 0.1)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/war")
	_food()
	_new_guns()
	_launchers()
	_grenades()
	_gas_knife()
	_helicopter()
	_tank()
	_btr()
	_jeep()
	_tech_crate()
	quit()


## Lon đứng: thân, nắp và một dải màu.
func _can(path: String, radius: float, height: float, paint: Color, stripe: Color) -> void:
	_save(path, {
		paint: [[_tube(radius, height, 12), Vector3(0, height / 2.0, 0)]],
		stripe: [[_tube(radius + 0.0008, height * 0.28, 12), Vector3(0, height * 0.52, 0)]],
		SILVER: [[_tube(radius * 0.86, 0.006, 12), Vector3(0, height + 0.003, 0)], [_tube(radius * 0.86, 0.004, 12), Vector3(0, 0.0, 0)], [Vector3(0.012, 0.003, 0.02), Vector3(0, height + 0.007, 0.005)]],
	})


func _food() -> void:
	var crust := Color(0.72, 0.45, 0.18)
	var slashes := []
	for i in 4:
		slashes.append([Vector3(0.05, 0.008, 0.012), Vector3(0, 0.064, -0.08 + i * 0.053), Vector3(0, 28, 0)])
	_save("items/bread_mesh", {
		crust: [[Vector3(0.075, 0.055, 0.22), Vector3(0, 0.032, 0)], [Vector3(0.06, 0.045, 0.28), Vector3(0, 0.028, 0)], [Vector3(0.055, 0.02, 0.2), Vector3(0, 0.056, 0)]],
		Color(0.93, 0.8, 0.55): slashes,
	})
	var blue := Color(0.35, 0.65, 0.92, 0.7)
	_save("items/infinite_water_mesh", {
		blue: [[_tube(0.038, 0.16, 12), Vector3(0, 0.08, 0)], [_tube(0.026, 0.03, 12), Vector3(0, 0.172, 0)]],
		Color(0.95, 0.96, 0.98): [[_tube(0.0386, 0.06, 12), Vector3(0, 0.09, 0)]],
		BRASS: [[_tube(0.017, 0.022, 10), Vector3(0, 0.196, 0)]],
	})
	_save("items/chips_mesh", {
		Color(0.95, 0.72, 0.1): [[Vector3(0.15, 0.05, 0.19), Vector3(0, 0.028, 0)]],
		RED: [[Vector3(0.1, 0.053, 0.07), Vector3(0, 0.028, -0.01)]],
		SILVER: [[Vector3(0.155, 0.012, 0.014), Vector3(0, 0.028, 0.1)], [Vector3(0.155, 0.012, 0.014), Vector3(0, 0.028, -0.1)]],
	})
	_save("items/chocolate_mesh", {
		Color(0.45, 0.12, 0.1): [[Vector3(0.06, 0.014, 0.11), Vector3(0, 0.007, 0.02)]],
		SILVER: [[Vector3(0.058, 0.011, 0.02), Vector3(0, 0.007, -0.042)]],
		Color(0.24, 0.13, 0.08): [[Vector3(0.024, 0.012, 0.03), Vector3(0.014, 0.007, -0.066)], [Vector3(0.024, 0.012, 0.03), Vector3(-0.014, 0.007, -0.066)]],
	})
	_save("items/jerky_mesh", {
		Color(0.3, 0.17, 0.1): [[Vector3(0.12, 0.022, 0.17), Vector3(0, 0.012, 0)]],
		Color(0.85, 0.78, 0.6): [[Vector3(0.09, 0.024, 0.05), Vector3(0, 0.012, -0.035)]],
		RED: [[Vector3(0.122, 0.024, 0.02), Vector3(0, 0.012, 0.07)]],
	})
	_save("items/instant_noodles_mesh", {
		Color(0.93, 0.92, 0.88): [[_tube(0.05, 0.1, 14), Vector3(0, 0.05, 0)]],
		RED: [[_tube(0.0508, 0.045, 14), Vector3(0, 0.055, 0)]],
		Color(0.95, 0.75, 0.2): [[_tube(0.054, 0.006, 14), Vector3(0, 0.103, 0)]],
	})
	_can("items/soda_mesh", 0.033, 0.115, RED, Color(0.95, 0.95, 0.95))
	_can("items/energy_drink_mesh", 0.027, 0.15, Color(0.08, 0.09, 0.11, 0.6), Color(0.45, 0.95, 0.2))
	_can("items/coffee_mesh", 0.027, 0.105, Color(0.36, 0.22, 0.13, 0.6), Color(0.88, 0.76, 0.52))
	_save("items/juice_mesh", {
		Color(0.96, 0.58, 0.12): [[Vector3(0.065, 0.13, 0.045), Vector3(0, 0.065, 0)]],
		Color(0.3, 0.6, 0.2): [[Vector3(0.067, 0.035, 0.047), Vector3(0, 0.1, 0)]],
		Color(0.96, 0.96, 0.96): [[_tube(0.003, 0.06, 6), Vector3(0.018, 0.155, 0), Vector3(0, 0, -12)]],
	})


func _new_guns() -> void:
	var rounds := []
	for i in 4:
		for x: float in [-0.016, 0.016]:
			rounds.append([_tube(0.0085, 0.03, 6), Vector3(x, 0.044, -0.03 + i * 0.02)])
	_save("items/ammo_300blk_mesh", {
		Color(0.24, 0.24, 0.27): [[Vector3(0.07, 0.042, 0.11), Vector3(0, 0.021, 0)]],
		Color(0.85, 0.5, 0.15): [[Vector3(0.0715, 0.014, 0.08), Vector3(0, 0.022, 0)]],
		BRASS: rounds,
	})
	_save("items/ak103_mesh", {
		BLACK: [
			[Vector3(0.046, 0.046, 0.19), Vector3(0, 0.002, -0.25)], [Vector3(0.034, 0.05, 0.22), Vector3(0, -0.016, 0.25), Vector3(4, 0, 0)], [Vector3(0.036, 0.11, 0.02), Vector3(0, -0.026, 0.36)],
			[Vector3(0.03, 0.095, 0.04), Vector3(0, -0.078, 0.095), Vector3(-18, 0, 0)],
			[Vector3(0.026, 0.075, 0.062), Vector3(0, -0.07, -0.075), Vector3(12, 0, 0)], [Vector3(0.026, 0.07, 0.058), Vector3(0, -0.128, -0.096), Vector3(24, 0, 0)], [Vector3(0.026, 0.05, 0.054), Vector3(0, -0.172, -0.122), Vector3(36, 0, 0)],
		],
		GUNMETAL: [
			[Vector3(0.04, 0.052, 0.28), Vector3(0, 0, 0)], [Vector3(0.034, 0.02, 0.24), Vector3(0, 0.032, 0.01)],
			_barrel(0.0085, 0.26, Vector3(0, 0.008, -0.45)), _barrel(0.0095, 0.16, Vector3(0, 0.032, -0.27)), _barrel(0.0135, 0.07, Vector3(0, 0.008, -0.6)),
			[Vector3(0.014, 0.05, 0.016), Vector3(0, 0.03, -0.53)], [Vector3(0.005, 0.016, 0.006), Vector3(0, 0.06, -0.53)], [Vector3(0.022, 0.02, 0.04), Vector3(0, 0.046, -0.13)],
			[Vector3(0.05, 0.01, 0.01), Vector3(0.025, 0.012, 0.02)],
		],
	})
	_save("items/mp5_mesh", {
		BLACK: [
			[Vector3(0.046, 0.05, 0.15), Vector3(0, -0.008, -0.16)], [Vector3(0.036, 0.04, 0.12), Vector3(0, -0.02, 0.03)], [Vector3(0.028, 0.09, 0.038), Vector3(0, -0.075, 0.07), Vector3(-16, 0, 0)],
			[Vector3(0.03, 0.034, 0.15), Vector3(0, 0.0, 0.18)], [Vector3(0.034, 0.1, 0.02), Vector3(0, -0.02, 0.26)],
		],
		GUNMETAL: [
			[Vector3(0.034, 0.036, 0.26), Vector3(0, 0.014, -0.02)], _barrel(0.009, 0.08, Vector3(0, 0.004, -0.27)), _barrel(0.009, 0.14, Vector3(0, 0.032, -0.18)),
			[Vector3(0.02, 0.09, 0.034), Vector3(0, -0.07, -0.06), Vector3(6, 0, 0)], [Vector3(0.02, 0.08, 0.034), Vector3(0, -0.145, -0.072), Vector3(14, 0, 0)],
			[Vector3(0.006, 0.02, 0.008), Vector3(0, 0.044, -0.25)], [Vector3(0.018, 0.018, 0.014), Vector3(0, 0.042, 0.08)],
		],
	})
	_save("items/glock17_mesh", {
		GUNMETAL: [[Vector3(0.026, 0.03, 0.18), Vector3(0, 0.002, -0.045)], [Vector3(0.005, 0.007, 0.007), Vector3(0, 0.02, -0.128)], [Vector3(0.016, 0.007, 0.007), Vector3(0, 0.02, 0.035)]],
		BLACK: [
			[Vector3(0.025, 0.022, 0.15), Vector3(0, -0.024, -0.035)], [Vector3(0.026, 0.1, 0.044), Vector3(0, -0.078, 0.028), Vector3(-16, 0, 0)],
			[Vector3(0.007, 0.026, 0.045), Vector3(0, -0.046, -0.032)], [Vector3(0.028, 0.01, 0.048), Vector3(0, -0.128, 0.042), Vector3(-16, 0, 0)],
		],
	})
	_save("items/mcx_mesh", {
		TAN: [
			[Vector3(0.046, 0.07, 0.42), Vector3(0, 0.012, -0.1)], [Vector3(0.04, 0.04, 0.2), Vector3(0, -0.038, 0.02)], [Vector3(0.036, 0.075, 0.15), Vector3(0, -0.006, 0.23)], [Vector3(0.04, 0.12, 0.025), Vector3(0, -0.018, 0.315)],
		],
		BLACK: [[Vector3(0.03, 0.095, 0.04), Vector3(0, -0.095, 0.085), Vector3(-18, 0, 0)], [Vector3(0.024, 0.012, 0.4), Vector3(0, 0.052, -0.09)], [Vector3(0.03, 0.12, 0.07), Vector3(0, -0.105, -0.06), Vector3(6, 0, 0)]],
		GUNMETAL: [
			_barrel(0.01, 0.2, Vector3(0, 0.008, -0.4)), _barrel(0.015, 0.07, Vector3(0, 0.008, -0.52)), [Vector3(0.005, 0.03, 0.007), Vector3(0, 0.07, -0.28)], [Vector3(0.02, 0.022, 0.008), Vector3(0, 0.066, 0.08)],
			[Vector3(0.04, 0.01, 0.01), Vector3(-0.03, 0.03, -0.12)],
		],
	})
	_save("items/pkm_mesh", {
		BLACK: [
			[Vector3(0.05, 0.08, 0.34), Vector3(0, -0.004, -0.02)], [Vector3(0.05, 0.04, 0.18), Vector3(0, -0.02, -0.28)], [Vector3(0.03, 0.095, 0.04), Vector3(0, -0.09, 0.1), Vector3(-18, 0, 0)],
			[Vector3(0.038, 0.08, 0.16), Vector3(0, -0.01, 0.22)], [Vector3(0.042, 0.13, 0.025), Vector3(0, -0.02, 0.31)],
		],
		GUNMETAL: [
			_barrel(0.012, 0.4, Vector3(0, 0.01, -0.5)), _barrel(0.016, 0.06, Vector3(0, 0.01, -0.71)), _barrel(0.009, 0.24, Vector3(0, -0.012, -0.44)), [Vector3(0.046, 0.024, 0.2), Vector3(0, 0.044, -0.02)],
			[Vector3(0.012, 0.03, 0.09), Vector3(0.03, 0.06, -0.2), Vector3(0, 0, -30)], [Vector3(0.006, 0.05, 0.008), Vector3(0, 0.045, -0.62)], [Vector3(0.02, 0.018, 0.01), Vector3(0, 0.062, 0.08)],
		] + _bipod(-0.46, -0.05),
		ARMY: [[Vector3(0.1, 0.12, 0.13), Vector3(-0.02, -0.11, -0.05)]],
		BRASS: [[Vector3(0.03, 0.012, 0.04), Vector3(-0.045, -0.02, -0.05), Vector3(0, 0, 40)], [Vector3(0.03, 0.012, 0.04), Vector3(-0.04, 0.0, -0.05)]],
	})
	_save("items/spas12_mesh", {
		BLACK: [
			[Vector3(0.046, 0.06, 0.26), Vector3(0, 0, 0.0)], [Vector3(0.05, 0.046, 0.17), Vector3(0, -0.022, -0.27)], [Vector3(0.03, 0.095, 0.042), Vector3(0, -0.075, 0.12), Vector3(-18, 0, 0)],
			[Vector3(0.012, 0.012, 0.22), Vector3(0.016, 0.02, 0.24)], [Vector3(0.012, 0.012, 0.22), Vector3(-0.016, 0.02, 0.24)], [Vector3(0.046, 0.1, 0.014), Vector3(0, -0.014, 0.35)],
		],
		GUNMETAL: [
			_barrel(0.013, 0.42, Vector3(0, 0.014, -0.34)), _barrel(0.013, 0.36, Vector3(0, -0.02, -0.31)), [Vector3(0.034, 0.012, 0.3), Vector3(0, 0.034, -0.24)],
			[Vector3(0.006, 0.022, 0.008), Vector3(0, 0.044, -0.53)], [Vector3(0.018, 0.012, 0.01), Vector3(0, 0.04, 0.08)],
		],
	})


func _cone(bottom: float, top: float, length: float, at: Vector3) -> Array:
	var cone := _tube(bottom, length, 12)
	cone.top_radius = top
	return [cone, at, Vector3(-90, 0, 0)]


# Đầu đạn RPG: côn hai đầu, `z` là đáy. Dùng cho cả hộp đạn, súng đã nạp và quả đang bay.
func _warhead(z: float) -> Dictionary:
	return {
		ARMY: [_cone(0.018, 0.043, 0.06, Vector3(0, 0, z - 0.03)), _cone(0.043, 0.043, 0.05, Vector3(0, 0, z - 0.085)), _cone(0.043, 0.01, 0.15, Vector3(0, 0, z - 0.185))],
		BRASS: [_cone(0.01, 0.006, 0.03, Vector3(0, 0, z - 0.275))],
	}


func _merge(first: Dictionary, second: Dictionary) -> Dictionary:
	var result := first.duplicate()
	for color: Color in second:
		result[color] = result.get(color, []) + second[color]
	return result


func _launchers() -> void:
	var fins := []
	for i in 4:
		fins.append([Vector3(0.09, 0.004, 0.05), Vector3(0, 0, 0.26), Vector3(0, 0, i * 45)])
	_save("items/ammo_rpg_mesh", _merge(_warhead(0.0), {GUNMETAL: [_barrel(0.016, 0.3, Vector3(0, 0, 0.14))] + fins}))
	_save("items/rpg7_mesh", _merge(_warhead(-0.42), {
		GUNMETAL: [
			_barrel(0.022, 0.95, Vector3(0, 0, 0.05), 12), _cone(0.045, 0.024, 0.1, Vector3(0, 0, 0.56)), [Vector3(0.012, 0.06, 0.012), Vector3(0, 0.045, -0.3)], [Vector3(0.014, 0.05, 0.012), Vector3(0, 0.045, -0.02)],
			[Vector3(0.02, 0.03, 0.05), Vector3(0, -0.03, -0.06)],
		],
		WOOD: [_barrel(0.034, 0.26, Vector3(0, 0, 0.2), 12)],
		BLACK: [[Vector3(0.028, 0.095, 0.036), Vector3(0, -0.085, -0.05), Vector3(-10, 0, 0)], [Vector3(0.026, 0.085, 0.034), Vector3(0, -0.075, 0.1)]],
	}))
	_save("items/at4_mesh", {
		ARMY: [_barrel(0.048, 0.92, Vector3(0, 0, 0), 14)],
		BLACK: [
			_barrel(0.056, 0.05, Vector3(0, 0, -0.47), 14), _barrel(0.056, 0.05, Vector3(0, 0, 0.47), 14), [Vector3(0.026, 0.09, 0.034), Vector3(0, -0.09, -0.08), Vector3(-8, 0, 0)],
			[Vector3(0.05, 0.05, 0.1), Vector3(0, -0.06, 0.2)], [Vector3(0.02, 0.05, 0.012), Vector3(0, 0.07, -0.28)], [Vector3(0.026, 0.05, 0.012), Vector3(0, 0.07, 0.05)],
		],
		Color(0.92, 0.78, 0.15): [_barrel(0.0488, 0.03, Vector3(0, 0, -0.38), 14)],
		Color(0.9, 0.9, 0.86): [[Vector3(0.004, 0.05, 0.2), Vector3(0.047, 0, 0.0)]],
	})
	_save("items/ammo_javelin_mesh", {
		ARMY: [_barrel(0.062, 0.7, Vector3(0, 0.062, 0), 14)],
		BLACK: [_barrel(0.075, 0.05, Vector3(0, 0.062, -0.35), 14), _barrel(0.075, 0.05, Vector3(0, 0.062, 0.35), 14)],
		Color(0.92, 0.78, 0.15): [_barrel(0.0628, 0.03, Vector3(0, 0.062, -0.24), 14)],
	})
	_save("items/javelin_mesh", {
		ARMY: [_barrel(0.06, 0.95, Vector3(0, 0, 0.1), 14)],
		BLACK: [
			_barrel(0.075, 0.06, Vector3(0, 0, -0.38), 14), _barrel(0.075, 0.06, Vector3(0, 0, 0.58), 14), [Vector3(0.14, 0.12, 0.17), Vector3(-0.02, -0.02, -0.12)],
			[Vector3(0.028, 0.09, 0.034), Vector3(0.04, -0.11, -0.1)], [Vector3(0.028, 0.09, 0.034), Vector3(-0.07, -0.11, -0.1)], [Vector3(0.05, 0.05, 0.06), Vector3(0, 0.08, -0.1)],
		],
		GLASS: [_barrel(0.026, 0.006, Vector3(-0.05, 0.0, -0.207), 12)],
	})


func _grenades() -> void:
	var lever := [[Vector3(0.012, 0.055, 0.006), Vector3(0.026, 0.07, 0), Vector3(0, 0, 14)], [_tube(0.012, 0.022, 8), Vector3(0, 0.092, 0)]]
	var ball := SphereMesh.new()
	ball.radius = 0.034
	ball.height = 0.072
	ball.radial_segments = 10
	ball.rings = 6
	_save("items/grenade_frag_mesh", {
		ARMY: [[ball, Vector3(0, 0.045, 0)]], BRASS: [[_tube(0.0345, 0.004, 10), Vector3(0, 0.062, 0)]], SILVER: lever,
	})
	for entry: Array in [["gas", Color(0.5, 0.52, 0.5), Color(0.75, 0.2, 0.15)], ["flash", Color(0.22, 0.24, 0.25), Color(0.85, 0.87, 0.9)]]:
		_save("items/grenade_%s_mesh" % entry[0], {
			entry[1]: [[_tube(0.026, 0.085, 12), Vector3(0, 0.043, 0)]], entry[2]: [[_tube(0.0266, 0.018, 12), Vector3(0, 0.055, 0)]], SILVER: lever,
		})
	_save("items/molotov_mesh", {
		Color(0.35, 0.22, 0.08, 0.7): [[_tube(0.034, 0.13, 12), Vector3(0, 0.065, 0)], [_tube(0.014, 0.07, 10), Vector3(0, 0.165, 0)]],
		Color(0.85, 0.8, 0.7): [[Vector3(0.02, 0.05, 0.016), Vector3(0.004, 0.215, 0), Vector3(0, 0, -20)]],
		Color(1.0, 0.55, 0.15, 0.0): [[Vector3(0.016, 0.022, 0.014), Vector3(0.016, 0.243, 0), Vector3(0, 0, -20)]],
	})


func _gas_knife() -> void:
	_save("items/co2_knife_mesh", {
		SILVER: [[Vector3(0.007, 0.032, 0.17), Vector3(0, 0, -0.13)], [Vector3(0.007, 0.022, 0.03), Vector3(0, -0.003, -0.225)]],
		BLACK: [[Vector3(0.014, 0.06, 0.014), Vector3(0, 0, -0.04)], [_tube(0.017, 0.13, 10), Vector3(0, 0, 0.03), Vector3(90, 0, 0)]],
		GUNMETAL: [[Vector3(0.0085, 0.006, 0.15), Vector3(0, 0.004, -0.12)], [_tube(0.0185, 0.016, 10), Vector3(0, 0, -0.022), Vector3(90, 0, 0)]],
		Color(0.35, 0.85, 1.0, 0.0): [[Vector3(0.006, 0.006, 0.05), Vector3(0, 0.0165, 0.03)]],
		RED: [[_tube(0.0185, 0.014, 10), Vector3(0, 0, 0.1), Vector3(90, 0, 0)]],
	})


func _wheel(radius: float, width: float, at: Vector3) -> Array:
	return [_tube(radius, width, 14), at, Vector3(0, 0, 90)]


func _helicopter() -> void:
	var paint := Color(0.23, 0.27, 0.2)
	var dark := Color(0.15, 0.17, 0.14)
	_save("war/heli_body", {
		paint: [
			[Vector3(1.8, 1.5, 3.0), Vector3(0, 1.45, 0.9)], [Vector3(1.6, 0.6, 2.4), Vector3(0, 0.85, -1.8)], [Vector3(1.2, 0.45, 1.0), Vector3(0, 0.75, -3.1)], [Vector3(1.3, 0.12, 1.6), Vector3(0, 2.25, -1.4)],
			[Vector3(1.2, 0.5, 2.6), Vector3(0, 2.4, 0.9)], [Vector3(0.6, 0.65, 2.0), Vector3(0, 1.85, 3.2)], [Vector3(0.4, 0.42, 2.8), Vector3(0, 2.0, 5.2)],
			[Vector3(0.12, 1.4, 0.8), Vector3(0, 2.7, 6.5), Vector3(-20, 0, 0)], [Vector3(1.9, 0.08, 0.5), Vector3(0, 2.05, 5.8)], [Vector3(4.4, 0.12, 0.8), Vector3(0, 1.45, 0.8)],
		],
		dark: [
			[Vector3(0.08, 1.05, 0.08), Vector3(0.74, 1.7, -2.6), Vector3(-25, 0, 0)], [Vector3(0.08, 1.05, 0.08), Vector3(-0.74, 1.7, -2.6), Vector3(-25, 0, 0)], [Vector3(0.08, 1.1, 0.08), Vector3(0.76, 1.7, -0.8)], [Vector3(0.08, 1.1, 0.08), Vector3(-0.76, 1.7, -0.8)],
			_barrel(0.24, 1.2, Vector3(1.75, 1.2, 0.7)), _barrel(0.24, 1.2, Vector3(-1.75, 1.2, 0.7)), [_tube(0.12, 0.5, 8), Vector3(0, 2.75, 0.2)],
			[Vector3(0.1, 0.1, 4.0), Vector3(0.95, 0.05, 0.2)], [Vector3(0.1, 0.1, 4.0), Vector3(-0.95, 0.05, 0.2)],
			[Vector3(0.08, 0.75, 0.08), Vector3(0.85, 0.4, -0.9)], [Vector3(0.08, 0.75, 0.08), Vector3(-0.85, 0.4, -0.9)], [Vector3(0.08, 0.75, 0.08), Vector3(0.85, 0.4, 1.4)], [Vector3(0.08, 0.75, 0.08), Vector3(-0.85, 0.4, 1.4)],
		],
		GUNMETAL: [_barrel(0.06, 1.2, Vector3(0, 0.45, -3.4)), [Vector3(0.35, 0.3, 0.5), Vector3(0, 0.5, -2.9)], _barrel(0.17, 0.9, Vector3(0.45, 2.5, 2.0)), _barrel(0.17, 0.9, Vector3(-0.45, 2.5, 2.0))],
		RED: [[Vector3(0.01, 0.35, 0.35), Vector3(0.905, 1.6, 1.6), Vector3(45, 0, 0)], [Vector3(0.01, 0.35, 0.35), Vector3(-0.905, 1.6, 1.6), Vector3(45, 0, 0)], [Vector3(0.14, 0.2, 0.75), Vector3(0, 3.15, 6.65), Vector3(-20, 0, 0)]],
	})
	_save("war/heli_rotor", {dark: [[Vector3(9.6, 0.04, 0.32), Vector3.ZERO], [Vector3(0.32, 0.04, 9.6), Vector3.ZERO], [_tube(0.2, 0.16, 10), Vector3.ZERO]]})
	_save("war/heli_tail_rotor", {dark: [[Vector3(0.03, 1.5, 0.14), Vector3.ZERO], [Vector3(0.03, 0.14, 1.5), Vector3.ZERO]]})


func _tank() -> void:
	var wheels := []
	var links := []
	for side: float in [-1.0, 1.0]:
		for i in 6:
			wheels.append(_wheel(0.36, 0.3, Vector3(side * 1.42, 0.42, -2.3 + i * 0.92)))
		links.append_array([
			[Vector3(0.52, 0.1, 5.4), Vector3(side * 1.45, 0.05, 0)], [Vector3(0.52, 0.1, 6.0), Vector3(side * 1.45, 0.92, 0)],
			[Vector3(0.52, 0.1, 0.95), Vector3(side * 1.45, 0.48, -3.02), Vector3(68, 0, 0)], [Vector3(0.52, 0.1, 0.95), Vector3(side * 1.45, 0.48, 3.02), Vector3(-68, 0, 0)],
		])
	var bricks := []
	for i in 5:
		for row in 2:
			bricks.append([Vector3(0.42, 0.1, 0.4), Vector3(-0.96 + i * 0.48, 1.3 - row * 0.2, -2.75 - row * 0.4), Vector3(27, 0, 0)])
	for side: float in [-1.0, 1.0]:
		for i in 5:
			bricks.append([Vector3(0.06, 0.45, 0.7), Vector3(side * 1.75, 1.08, -2.4 + i * 0.78)])
	_save("war/t90_hull", {
		ARMY: [[Vector3(2.4, 0.85, 6.2), Vector3(0, 0.88, 0.1)], [Vector3(3.4, 0.3, 5.9), Vector3(0, 1.3, 0.3)], [Vector3(3.3, 0.12, 1.4), Vector3(0, 1.17, -2.95), Vector3(-27, 0, 0)]],
		ARMY_DARK: bricks + [[Vector3(2.0, 0.08, 1.4), Vector3(0, 1.48, 2.3)], [Vector3(0.5, 0.3, 1.0), Vector3(1.3, 1.6, 2.3)]],
		GUNMETAL: wheels,
		RUBBER: links,
		RUST: [_wheel(0.24, 1.6, Vector3(0, 1.35, 3.45))],
		Color(1.0, 0.9, 0.6, 0.0): [[Vector3(0.18, 0.14, 0.06), Vector3(1.0, 1.35, -3.3)], [Vector3(0.18, 0.14, 0.06), Vector3(-1.0, 1.35, -3.3)]],
	})
	var cheeks := []
	for side: float in [-1.0, 1.0]:
		for i in 2:
			cheeks.append([Vector3(0.75, 0.42, 0.3), Vector3(side * (0.6 + i * 0.4), 0.36, -1.25 + i * 0.4), Vector3(0, side * -40, 0)])
	_save("war/t90_turret", {
		ARMY: [[Vector3(2.4, 0.62, 2.2), Vector3(0, 0.33, 0.1)], [Vector3(1.9, 0.5, 0.9), Vector3(0, 0.36, 1.5)], [Vector3(1.7, 0.12, 1.6), Vector3(0, 0.68, 0.2)]],
		ARMY_DARK: cheeks + [[Vector3(0.8, 0.14, 0.12), Vector3(0.55, 0.8, 0.98)], [Vector3(0.12, 0.14, 0.7), Vector3(0.95, 0.8, 0.55)]],
		GUNMETAL: [_barrel(0.045, 1.1, Vector3(-0.55, 0.98, -0.2)), [Vector3(0.24, 0.24, 0.45), Vector3(-0.55, 0.92, 0.3)]],
		Color(1.0, 0.12, 0.05, 0.0): [[Vector3(0.24, 0.2, 0.06), Vector3(0.42, 0.62, -1.18)], [Vector3(0.24, 0.2, 0.06), Vector3(-0.42, 0.62, -1.18)]],
	})
	_save("war/t90_gun", {
		ARMY: [_barrel(0.09, 4.3, Vector3(0, 0, -2.3), 12), _barrel(0.14, 0.7, Vector3(0, 0, -2.6), 12), _barrel(0.17, 0.5, Vector3(0, 0, -0.2), 12)],
		GUNMETAL: [_barrel(0.1, 0.25, Vector3(0, 0, -4.55), 12), _barrel(0.03, 0.4, Vector3(0.28, 0.02, -0.4))],
	})


func _btr() -> void:
	var tires := []
	var hubs := []
	for side: float in [-1.0, 1.0]:
		for i in 4:
			var at := Vector3(side * 1.25, 0.55, -2.6 + i * 1.65)
			tires.append(_wheel(0.55, 0.36, at))
			hubs.append(_wheel(0.24, 0.38, at))
	_save("war/btr_hull", {
		ARMY: [
			[Vector3(2.1, 0.7, 7.0), Vector3(0, 0.95, 0)], [Vector3(2.8, 0.55, 6.6), Vector3(0, 1.5, 0.2)], [Vector3(2.3, 0.5, 5.6), Vector3(0, 1.95, 0.6)],
			[Vector3(2.5, 0.12, 1.5), Vector3(0, 1.72, -2.95), Vector3(-32, 0, 0)], [Vector3(2.4, 0.12, 1.0), Vector3(0, 1.05, -3.6), Vector3(40, 0, 0)],
		],
		ARMY_DARK: [
			[Vector3(0.04, 0.5, 0.8), Vector3(1.42, 1.5, 0.2)], [Vector3(0.04, 0.5, 0.8), Vector3(-1.42, 1.5, 0.2)], [Vector3(0.7, 0.06, 0.7), Vector3(0.6, 2.23, 1.8)], [Vector3(0.7, 0.06, 0.7), Vector3(-0.6, 2.23, 1.8)],
			[Vector3(0.25, 0.25, 1.4), Vector3(1.3, 1.9, 2.4)], [Vector3(0.25, 0.25, 1.4), Vector3(-1.3, 1.9, 2.4)],
		],
		GLASS: [[Vector3(0.6, 0.24, 0.06), Vector3(0.55, 1.95, -2.55), Vector3(-32, 0, 0)], [Vector3(0.6, 0.24, 0.06), Vector3(-0.55, 1.95, -2.55), Vector3(-32, 0, 0)]],
		RUBBER: tires,
		GUNMETAL: hubs,
		Color(1.0, 0.9, 0.6, 0.0): [[Vector3(0.18, 0.14, 0.06), Vector3(1.1, 1.45, -3.55)], [Vector3(0.18, 0.14, 0.06), Vector3(-1.1, 1.45, -3.55)]],
	})
	_save("war/btr_turret", {
		ARMY: [[_tube(0.8, 0.35, 12), Vector3(0, 0.17, 0)], [Vector3(1.0, 0.4, 1.0), Vector3(0, 0.3, -0.05)]],
		ARMY_DARK: [[Vector3(0.18, 0.18, 1.0), Vector3(0.65, 0.45, 0)], [Vector3(0.18, 0.18, 1.0), Vector3(-0.65, 0.45, 0)]],
		Color(1.0, 0.12, 0.05, 0.0): [[Vector3(0.14, 0.1, 0.05), Vector3(0.32, 0.42, -0.57)]],
	})
	_save("war/btr_gun", {GUNMETAL: [_barrel(0.05, 2.0, Vector3(0, 0, -1.1), 10), _barrel(0.07, 0.22, Vector3(0, 0, -2.15), 10), _barrel(0.09, 0.5, Vector3(0, 0, -0.2), 10)]})


## Hòm kỹ thuật: vỏ sẫm, góc bọc thép, sọc cam và đèn báo xanh.
func _tech_crate() -> void:
	var shell := Color(0.17, 0.19, 0.2)
	var orange := Color(0.95, 0.5, 0.1)
	var glow := Color(0.35, 0.95, 1.0, 0.0)
	var lid := {
		shell.lightened(0.06): [[Vector3(1.4, 0.18, 0.8), Vector3(0, 0.66, 0)], [Vector3(1.0, 0.05, 0.45), Vector3(0, 0.765, 0)]],
		orange: [[Vector3(0.09, 0.19, 0.81), Vector3(-0.4, 0.66, 0)], [Vector3(0.09, 0.19, 0.81), Vector3(0.4, 0.66, 0)]],
		glow: [[Vector3(0.3, 0.02, 0.05), Vector3(0, 0.795, 0.12)]],
	}
	var bands := [
		[Vector3(0.09, 0.56, 0.02), Vector3(-0.4, 0.29, 0.39)], [Vector3(0.09, 0.56, 0.02), Vector3(0.4, 0.29, 0.39)],
		[Vector3(0.09, 0.56, 0.02), Vector3(-0.4, 0.29, -0.39)], [Vector3(0.09, 0.56, 0.02), Vector3(0.4, 0.29, -0.39)],
	]
	var fittings := []
	for x: float in [-0.68, 0.68]:
		for z: float in [-0.37, 0.37]:
			fittings.append([Vector3(0.08, 0.58, 0.08), Vector3(x, 0.29, z)])
	for x: float in [-0.2, 0.2]:
		fittings.append([Vector3(0.1, 0.12, 0.04), Vector3(x, 0.52, 0.4)])
	for x: float in [-0.72, 0.72]:
		fittings.append([Vector3(0.04, 0.05, 0.36), Vector3(x, 0.4, 0)])
	var lamp := [[Vector3(0.08, 0.05, 0.02), Vector3(0, 0.4, 0.39)]]
	var closed := lid.duplicate()
	closed[shell] = [[Vector3(1.36, 0.58, 0.76), Vector3(0, 0.29, 0)]]
	closed[orange] = lid[orange] + bands
	closed[STEEL] = fittings
	closed[glow] = lid[glow] + lamp
	_save("war/tech_crate", closed)
	var opening := OpeningData.new()
	opening.frame = _mesh({
		shell: [
			[Vector3(1.36, 0.58, 0.05), Vector3(0, 0.29, 0.355)], [Vector3(1.36, 0.58, 0.05), Vector3(0, 0.29, -0.355)],
			[Vector3(0.05, 0.58, 0.7), Vector3(0.655, 0.29, 0)], [Vector3(0.05, 0.58, 0.7), Vector3(-0.655, 0.29, 0)],
		],
		shell.darkened(0.4): [[Vector3(1.28, 0.05, 0.68), Vector3(0, 0.2, 0)]],
		orange: bands,
		STEEL: fittings,
		glow: lamp,
	})
	var pivot := Vector3(0, 0.57, -0.4)
	opening.leaves = [_mesh(lid, -pivot)]
	opening.pivots = [pivot]
	opening.turns = [Vector3(-75, 0, 0)]
	opening.slides = [Vector3.ZERO]
	print("tech_crate_opening: ", error_string(ResourceSaver.save(opening, "res://assets/war/tech_crate_opening.tres")))


func _jeep() -> void:
	var slots := []
	for i in 7:
		slots.append([Vector3(0.05, 0.24, 0.02), Vector3(-0.3 + i * 0.1, 0.84, -2.115)])
	_save("war/jeep_body", {
		ARMY: [
			[Vector3(1.2, 0.36, 1.45), Vector3(0, 0.86, -1.35)], [Vector3(1.3, 0.42, 0.06), Vector3(0, 0.84, -2.08)], [Vector3(1.6, 0.08, 2.6), Vector3(0, 0.5, 0.75)],
			[Vector3(0.07, 0.42, 1.1), Vector3(0.82, 0.72, 0.75)], [Vector3(0.07, 0.42, 1.1), Vector3(-0.82, 0.72, 0.75)], [Vector3(0.07, 0.6, 0.85), Vector3(0.82, 0.82, 1.65)], [Vector3(0.07, 0.6, 0.85), Vector3(-0.82, 0.82, 1.65)],
			[Vector3(1.7, 0.55, 0.07), Vector3(0, 0.8, 2.06)], [Vector3(0.38, 0.07, 1.0), Vector3(0.8, 0.95, -1.4)], [Vector3(0.38, 0.07, 1.0), Vector3(-0.8, 0.95, -1.4)],
			[Vector3(0.38, 0.07, 0.9), Vector3(0.85, 1.0, 1.4)], [Vector3(0.38, 0.07, 0.9), Vector3(-0.85, 1.0, 1.4)], [Vector3(1.6, 0.32, 0.08), Vector3(0, 0.92, -0.62)],
		],
		ARMY_DARK: [
			[Vector3(0.5, 0.14, 0.5), Vector3(-0.42, 0.66, 0.35)], [Vector3(0.5, 0.14, 0.5), Vector3(0.42, 0.66, 0.35)], [Vector3(0.5, 0.5, 0.1), Vector3(-0.42, 0.95, 0.66), Vector3(8, 0, 0)], [Vector3(0.5, 0.5, 0.1), Vector3(0.42, 0.95, 0.66), Vector3(8, 0, 0)],
			[Vector3(1.3, 0.14, 0.4), Vector3(0, 0.7, 1.5)],
		],
		BLACK: slots + [
			[Vector3(1.8, 0.14, 0.12), Vector3(0, 0.55, -2.16)], [Vector3(1.8, 0.14, 0.12), Vector3(0, 0.5, 2.14)], [Vector3(0.05, 0.5, 0.05), Vector3(0.76, 1.32, -0.6)], [Vector3(0.05, 0.5, 0.05), Vector3(-0.76, 1.32, -0.6)],
			[Vector3(1.57, 0.05, 0.05), Vector3(0, 1.58, -0.6)], [Vector3(0.3, 0.025, 0.025), Vector3(-0.42, 1.05, -0.3), Vector3(30, 0, 0)], [Vector3(0.025, 0.3, 0.025), Vector3(-0.42, 1.05, -0.3), Vector3(-30, 0, 0)],
			[Vector3(0.03, 0.03, 0.3), Vector3(-0.42, 0.98, -0.45), Vector3(-30, 0, 0)], _barrel(0.36, 0.2, Vector3(0.2, 0.98, 2.2), 14),
		],
		Color(1.0, 0.92, 0.7, 0.0): [[Vector3(0.16, 0.16, 0.04), Vector3(0.52, 0.86, -2.12)], [Vector3(0.16, 0.16, 0.04), Vector3(-0.52, 0.86, -2.12)]],
		RED: [[Vector3(0.1, 0.1, 0.03), Vector3(0.75, 0.7, 2.11)], [Vector3(0.1, 0.1, 0.03), Vector3(-0.75, 0.7, 2.11)]],
		Color(0.92, 0.92, 0.88): [[Vector3(0.3, 0.005, 0.3), Vector3(0, 1.043, -1.35), Vector3(0, 45, 0)]],
	})
	_save("war/jeep_wheel", {RUBBER: [_wheel(0.42, 0.26, Vector3.ZERO)], ARMY_DARK: [_wheel(0.2, 0.28, Vector3.ZERO)], SILVER: [_wheel(0.07, 0.3, Vector3.ZERO)]})
