class_name Minimap
extends Control
## Bản đồ tròn vẽ từ mặt bằng các tòa nhà, xoay theo hướng nhìn. Chỉ hiện khi có City.

const PIXELS_PER_METER := 1.35
const REDRAW_INTERVAL := 0.07
const BUILDING := Color(0.62, 0.6, 0.55, 0.85)
const MISSION := Color(1.0, 0.85, 0.2)
const SUPPLIES := Color(1.0, 0.3, 0.2)
const TECH_CRATE := Color(0.25, 0.9, 1.0)
const BACKGROUND := Color(0.1, 0.12, 0.13, 0.75)
## Nhóm hiện thành chấm và màu của nó.
const BLIPS: Dictionary[StringName, Color] = {
	&"storages": Color(0.55, 0.85, 0.45), &"beds": Color(0.55, 0.85, 0.45),
	&"generators": Color(0.95, 0.75, 0.3), &"survivors": Color(0.4, 0.75, 1.0),
	&"trade_posts": Color(1.0, 0.6, 0.2), &"maya": Color(1.0, 0.55, 0.75),
}

var player: Node3D

var _city: City
var _circle: PackedVector2Array = []
var _redraw_left := 0.0


func _ready() -> void:
	for i in 40:
		_circle.append(Vector2.from_angle(i * TAU / 40.0) * size.x / 2.0)


func _process(delta: float) -> void:
	if _city == null:
		_city = get_tree().get_first_node_in_group(City.GROUP)
		visible = _city != null
	_redraw_left -= delta
	if _redraw_left <= 0.0 and visible:
		_redraw_left = REDRAW_INTERVAL
		queue_redraw()


func _draw() -> void:
	if player == null or _city == null:
		return
	var radius := size.x / 2.0
	draw_set_transform(size / 2.0)
	draw_colored_polygon(_circle, BACKGROUND)
	var center := Vector2(player.global_position.x, player.global_position.z)
	var to_map := Transform2D(player.global_rotation.y, Vector2.ZERO).scaled(Vector2.ONE * PIXELS_PER_METER)
	for footprint in _city.footprints:
		if footprint.get_center().distance_to(center) > radius / PIXELS_PER_METER + 16.0:
			continue
		var corners: PackedVector2Array = [footprint.position, Vector2(footprint.end.x, footprint.position.y),
				footprint.end, Vector2(footprint.position.x, footprint.end.y)]
		for i in 4:
			corners[i] = to_map * (corners[i] - center)
		for part in Geometry2D.intersect_polygons(corners, _circle):
			draw_colored_polygon(part, BUILDING)
	for group in BLIPS:
		for node: Node3D in get_tree().get_nodes_in_group(group):
			var point := to_map * (Vector2(node.global_position.x, node.global_position.z) - center)
			if point.length() < radius - 4.0:
				draw_circle(point, 3.0, BLIPS[group])
	# Thùng tiếp tế ở ngoài bản đồ thì hiện ở mép, để biết hướng.
	for drop: Node3D in get_tree().get_nodes_in_group(SupplyDrop.GROUP):
		var point := to_map * (Vector2(drop.global_position.x, drop.global_position.z) - center)
		draw_circle(point.limit_length(radius - 5.0), 4.0, SUPPLIES)
	# Hòm kỹ thuật chưa mở cũng vậy.
	for crate: TechCrate in get_tree().get_nodes_in_group(TechCrate.GROUP):
		if not crate.is_searched:
			var point := to_map * (Vector2(crate.global_position.x, crate.global_position.z) - center)
			draw_circle(point.limit_length(radius - 5.0), 4.0, TECH_CRATE)
	for mark in (player as Player).marks:
		var point := to_map * ((mark["at"] as Vector2) - center)
		if MapMarks.points_the_way(mark["kind"]) or point.length() < radius - 7.0:
			MapMarks.draw(self, mark["kind"], point.limit_length(radius - 7.0), 6.0)
	var missions: Missions = get_tree().get_first_node_in_group(Missions.GROUP)
	var goal := missions.marker(player as Player) if missions else Vector3.INF
	if goal.is_finite():
		var at := (to_map * (Vector2(goal.x, goal.z) - center)).limit_length(radius - 6.0)
		draw_colored_polygon([at + Vector2(0, -6), at + Vector2(5, 0), at + Vector2(0, 6), at + Vector2(-5, 0)], MISSION)
	draw_arc(Vector2.ZERO, radius, 0, TAU, 48, Color(0.85, 0.85, 0.8, 0.8), 1.5, true)
	draw_colored_polygon([Vector2(0, -8), Vector2(5, 6), Vector2(0, 3), Vector2(-5, 6)], Color.WHITE)
