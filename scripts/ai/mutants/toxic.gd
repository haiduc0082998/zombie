class_name ToxicZombie
extends Zombie
## Đòn đánh làm nhiễm độc; chết thì vỡ thành đám khí độc, đeo mặt nạ phòng độc thì không sao.

const POISON_SECONDS := 9.0
const CLOUD_RADIUS := 2.8
const CLOUD_SECONDS := 6.0


func _hurt_prey(prey_body: Node3D, amount: float) -> void:
	super(prey_body, amount)
	if prey_body is Player and not (prey_body as Player).vehicle:
		(prey_body as Player).stats.add_poison(POISON_SECONDS)
		_player.notified.emit("Trúng độc! Hộp cứu thương giải được độc")


func _die() -> void:
	super()
	var cloud: ThrowableData = (load("res://resources/items/grenade_gas.tres") as ThrowableData).duplicate()
	cloud.radius = CLOUD_RADIUS
	cloud.seconds = CLOUD_SECONDS
	Sfx.play_at(self, "gas_burst", global_position + Vector3.UP, 0.0, 0.05, 40.0)
	HazardZone.create(_world(), global_position, HazardZone.Kind.GAS, cloud, null).spares_zombies = true
