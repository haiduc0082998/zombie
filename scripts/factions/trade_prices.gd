class_name TradePrices
extends RefCounted
## Giá trị trao đổi của từng món, tính bằng điểm đổi. Súng và đồ mặc tính theo chỉ số nên món mới tự có giá.

const FIXED: Dictionary[StringName, int] = {
	&"wood": 2, &"scrap": 3, &"water_bottle": 8, &"canned_food": 10, &"crackers": 6,
	&"bandage": 12, &"medkit": 40, &"gas_can": 15,
	&"antiseptic": 14, &"antibiotics": 38, &"cold_medicine": 14, &"painkillers": 12,
	&"rehydration_salts": 10, &"vitamins": 14, &"thermometer": 16, &"test_strips": 6, &"soil_sample": 1,
	&"empty_bottle": 1, &"raw_water": 2, &"water_filter": 9, &"water_tablets": 12, &"gun_oil": 14, &"rust_remover": 11,
	&"bread": 8, &"chips": 5, &"chocolate": 7, &"jerky": 10, &"instant_noodles": 8,
	&"soda": 9, &"energy_drink": 16, &"coffee": 10, &"juice": 8,
	&"grenade_frag": 35, &"grenade_gas": 25, &"grenade_flash": 25, &"molotov": 18,
	&"ammo_rpg": 70, &"ammo_javelin": 220,
	# Đồ dùng mãi không hết thì không ai mua.
	&"infinite_bread": 0, &"infinite_water": 0, &"infinite_bandage": 0,
}
## Đạn bán theo bó, giá tính từng viên.
const AMMO: Dictionary[StringName, int] = {
	&"ammo_9mm": 1, &"ammo_12g": 2, &"ammo_762": 2, &"ammo_556": 2, &"ammo_57": 2,
	&"ammo_308": 4, &"ammo_300blk": 3, &"ammo_338": 6, &"ammo_50bmg": 8,
}
const AMMO_BUNDLE := 10
const ATTACHMENT := 45
const OTHER := 5
## Người buôn mua vào bằng chừng này giá trị.
const SELL_RATIO := 0.5
const TRUST_DISCOUNT := 0.05
const MAX_TRUST := 5


static func value_of(item: ItemData) -> int:
	if FIXED.has(item.id):
		return FIXED[item.id]
	if AMMO.has(item.id):
		return AMMO[item.id]
	if item is AttachmentData:
		return ATTACHMENT
	if item is GearData:
		return roundi(10.0 + item.protection * 250.0 + item.extra_slots * 3.0 + item.warmth * 60.0
				+ maxf(item.speed_bonus, 0.0) * 150.0)
	if item is WeaponData:
		if item.is_melee:
			return roundi(10.0 + item.damage * 0.4)
		var hit: float = item.damage * item.pellets
		return roundi(40.0 + hit * 0.5 + minf(hit / item.fire_interval, 600.0) * 0.2)
	return OTHER


static func bundle_of(item: ItemData, available: int) -> int:
	return mini(AMMO_BUNDLE, available) if AMMO.has(item.id) else 1


static func buy_price(item: ItemData, count: int, trust: int) -> int:
	return maxi(ceili(value_of(item) * item.value_factor() * count * (1.0 - TRUST_DISCOUNT * mini(trust, MAX_TRUST))), 1)


static func sell_price(item: ItemData, count: int) -> int:
	return floori(value_of(item) * item.value_factor() * count * SELL_RATIO)
