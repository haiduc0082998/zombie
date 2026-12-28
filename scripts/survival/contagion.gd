class_name Contagion
extends RefCounted
## Người bị cảm hoặc viêm phổi ho thì người đứng gần có thể lây. Ho vì khói thì không lây.

const RANGE := 3.0
const CHANCE := 0.25
## Phải ở gần chừng hai lần ho mới phát bệnh.
const AMOUNT := 18.0


static func spread(from: Node3D, illness: Illness, source: String, chance := CHANCE) -> void:
	if not illness.is_sick():
		return
	var tree := from.get_tree()
	for member in Community.members(tree):
		if member != from and _is_near(from, member) and randf() < chance:
			member.illness.expose(AMOUNT, source)
	var player: Player = tree.get_first_node_in_group("player")
	if player and player != from and _is_near(from, player) and not player.has_gas_mask() and randf() < chance:
		player.stats.illness.expose(AMOUNT, source)


static func _is_near(a: Node3D, b: Node3D) -> bool:
	return a.global_position.distance_to(b.global_position) <= RANGE
