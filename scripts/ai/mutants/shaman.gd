class_name ShamanZombie
extends Zombie
## Cứ vài giây lại hồi máu cho cả bầy quanh nó (không tự hồi cho mình). Nên hạ nó trước.

const PULSE_SECONDS := 3.0
const RADIUS := 10.0
const HEAL_RATIO := 0.18
const GLOW := Color(0.35, 1.0, 0.45, 0.6)

var _pulse_left := PULSE_SECONDS


func _physics_process(delta: float) -> void:
	super(delta)
	if state == State.DEAD:
		return
	_pulse_left -= delta
	if _pulse_left > 0.0 or is_dazed():
		return
	_pulse_left = PULSE_SECONDS
	var has_healed := false
	for other: Zombie in get_tree().get_nodes_in_group(GROUP):
		if other == self or other is LabMutant or global_position.distance_to(other.global_position) > RADIUS:
			continue
		if other.heal(other.max_health * HEAL_RATIO):
			has_healed = true
			Effects.puff(_world(), other.global_position + Vector3.UP * 1.2, GLOW, 0.4)
	if has_healed:
		Effects.puff(_world(), global_position + Vector3.UP * 1.8, GLOW, 0.7)
