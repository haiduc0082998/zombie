class_name WreckerZombie
extends Zombie
## Tìm công trình người chơi đã xây mà đập, chỉ bỏ dở khi con mồi đứng sát bên.

const SIEGE_RANGE := 40.0
## Con mồi vào gần hơn chừng này thì quay sang đánh.
const DISTRACT_DISTANCE := 4.5
const REACH := 2.0

## Công trình đang nhắm tới.
var _siege: Node3D


func siege_target() -> Node3D:
	return _siege if is_instance_valid(_siege) else null


func _perceive() -> void:
	_siege = _nearest_building()
	super()
	if _siege == null or state == State.CHASE:
		return
	_investigate(_siege.global_position)
	if _windup_left <= 0.0 and global_position.distance_to(_siege.global_position) <= REACH:
		_start_attack(_siege)


func _find_prey() -> Node3D:
	var found := super()
	if found and _siege and global_position.distance_to(found.global_position) > DISTRACT_DISTANCE:
		return null
	return found


func _nearest_building() -> Node3D:
	var best: Node3D = null
	var best_distance := SIEGE_RANGE
	for piece: BuildingPiece in get_tree().get_nodes_in_group(BuildingPiece.GROUP):
		# Không có `data` là đồ có sẵn trên bản đồ.
		if piece.data == null or piece.health <= 0.0 or piece.is_queued_for_deletion() or not piece.is_inside_tree():
			continue
		var body := piece.get_parent() as Node3D
		var distance := global_position.distance_to(body.global_position)
		if distance < best_distance:
			best = body
			best_distance = distance
	return best
