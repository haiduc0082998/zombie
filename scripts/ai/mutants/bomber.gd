class_name BomberZombie
extends Zombie
## Áp sát con mồi hoặc vật cản thì phình lên rồi nổ, phá cả tường và công trình. Bị hạ cũng nổ, nên bắn từ xa.

const FUSE_SECONDS := 0.9
const DEATH_DELAY := 0.25
const BLAST_RADIUS := 4.0
const BLAST_DAMAGE := 150.0
const WALL_DAMAGE := 350.0
const SWELL := 0.35

var _fuse_left := 0.0
var _has_exploded := false
var _rest_scale := Vector3.ONE


func _ready() -> void:
	super()
	_rest_scale = _model.scale


func is_lit() -> bool:
	return _fuse_left > 0.0


func _physics_process(delta: float) -> void:
	if state == State.DEAD or _fuse_left <= 0.0:
		super(delta)
		return
	_fuse_left -= delta
	var progress := 1.0 - maxf(_fuse_left, 0.0) / FUSE_SECONDS
	_model.scale = _rest_scale * (1.0 + SWELL * progress + 0.05 * sin(progress * 40.0))
	_move(Vector3.ZERO, delta)
	_body.advance(delta)
	if _fuse_left <= 0.0:
		_die()


func _start_attack(_target_body: Node3D) -> void:
	if _fuse_left > 0.0 or _cooldown_left > 0.0:
		return
	_fuse_left = FUSE_SECONDS
	_body.play("Roar_Alert", 1.5)
	Sfx.play_at(self, "gas_hiss", global_position + Vector3.UP, 4.0, 0.05, GROAN_REACH)


# Nổ sau một nhịp, để nhiều con nổ dây chuyền không gọi lồng vào nhau.
func _die() -> void:
	super()
	create_tween().tween_callback(_explode).set_delay(DEATH_DELAY)


func _explode() -> void:
	if _has_exploded:
		return
	_has_exploded = true
	_model.hide()
	Blast.explode(_world(), global_position + Vector3.UP, BLAST_RADIUS, BLAST_DAMAGE, self, WALL_DAMAGE)
