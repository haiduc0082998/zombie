extends SceneTree
## Dựng các mô hình tạm (low-poly ghép khối) vào assets/. Sửa số liệu rồi chạy lại:
##   godot --headless --path . --script res://tools/make_meshes.gd
## Mỗi khối: [kích thước, vị trí, góc xoay (độ, tùy chọn)]. Súng hướng nòng về -Z.

const STEEL := Color(0.16, 0.17, 0.19)
const WOOD := Color(0.42, 0.27, 0.15)
const PLANK := Color(0.55, 0.4, 0.24)
const OLIVE := Color(0.33, 0.37, 0.24)
const DARK_OLIVE := Color(0.22, 0.25, 0.16)
const BLACK := Color(0.1, 0.1, 0.11)
const RUST := Color(0.5, 0.33, 0.22)


func _initialize() -> void:
	_items()
	_buildings()
	quit()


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
		Color(0.7, 0.72, 0.75): [[Vector3(0.005, 0.028, 0.17), Vector3(0, 0, -0.12)]],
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


	_save("characters/arm_mesh", {
		BLACK: [
			[Vector3(0.062, 0.05, 0.075), Vector3(0, -0.008, 0.0)],
			[Vector3(0.022, 0.045, 0.05), Vector3(0.026, 0.03, -0.012)],
			[Vector3(0.058, 0.058, 0.09), Vector3(0, 0, 0.075)],
		],
		Color(0.18, 0.24, 0.36): [
			[Vector3(0.075, 0.075, 0.2), Vector3(0, 0, 0.2)],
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
		Color(0.7, 0.72, 0.75): [[Vector3(0.016, 0.05, 0.13), Vector3(0, -0.11, -0.34)]],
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
	_save("buildings/bed_mesh", {
		WOOD: [[Vector3(0.95, 0.22, 2.0), Vector3(0, 0.16, 0)], [Vector3(0.95, 0.7, 0.06), Vector3(0, 0.35, -1.0)]],
		Color(0.7, 0.68, 0.6): [[Vector3(0.9, 0.12, 1.9), Vector3(0, 0.33, 0.02)], [Vector3(0.6, 0.08, 0.35), Vector3(0, 0.42, -0.72)]],
		Color(0.35, 0.42, 0.5): [[Vector3(0.93, 0.05, 1.2), Vector3(0, 0.4, 0.35)]],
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
	_save("buildings/lamp_mesh", {
		WOOD: [[Vector3(0.09, 2.5, 0.09), Vector3(0, 1.25, 0)], [Vector3(0.4, 0.06, 0.4), Vector3(0, 0.03, 0)]],
		STEEL: [[Vector3(0.05, 0.05, 0.45), Vector3(0, 2.45, 0.2)], [Vector3(0.22, 0.06, 0.22), Vector3(0, 2.42, 0.4)]],
	})
	_save("buildings/crate_mesh", {
		Color(0.27, 0.33, 0.2): [[Vector3(1.2, 0.5, 0.6), Vector3(0, 0.25, 0)]],
		Color(0.18, 0.22, 0.14): [[Vector3(1.26, 0.1, 0.66), Vector3(0, 0.55, 0)]],
	})


func _save(path: String, parts: Dictionary) -> void:
	var mesh := ArrayMesh.new()
	for color: Color in parts:
		var tool := SurfaceTool.new()
		for part: Array in parts[color]:
			var shape: PrimitiveMesh
			if part[0] is Vector3:
				shape = BoxMesh.new()
				shape.size = part[0]
			else:
				shape = part[0]
			var angles: Vector3 = part[2] if part.size() > 2 else Vector3.ZERO
			tool.append_from(shape, 0, Transform3D(Basis.from_euler(angles * PI / 180.0), part[1]))
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		tool.set_material(material)
		tool.commit(mesh)
	var error := ResourceSaver.save(mesh, "res://assets/%s.tres" % path)
	print(path, ": ", error_string(error))
