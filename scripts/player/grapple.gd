class_name Grapple
extends Node
## Giằng co khi zombie chộp lấy tay để cắn: nhấn F liên tục để gạt ra, không kịp thì bị cắn và chảy máu.
## Là con trực tiếp của Player.

## Bắt đầu, có tiến triển hoặc kết thúc.
signal changed

const BITE_SECONDS := 2.4
## Số lần nhấn F khi còn sức; hết thể lực thì mỗi lần chỉ được một nửa.
const PUSHES_NEEDED := 6
const PUSH_STAMINA := 4.0
## Ngừng nhấn thì zombie lấn lại.
const PROGRESS_LOSS := 0.12
## Vừa thoát ra thì chưa bị chộp tiếp ngay.
const IMMUNE_SECONDS := 4.0

var attacker: Zombie
## 0 tới 1; đầy thì gạt được.
var progress := 0.0
var immune_left := 0.0

var _time_left := 0.0

@onready var _player: Player = get_parent()


func is_active() -> bool:
	return attacker != null


## Trả về false nếu lúc này không chộp được.
func try_start(zombie: Zombie) -> bool:
	if attacker or immune_left > 0.0 or _player.vehicle or _player.climber.is_active() or _player.stats.is_dead:
		return false
	attacker = zombie
	progress = 0.0
	_time_left = BITE_SECONDS
	changed.emit()
	return true


func push() -> void:
	if not is_active():
		return
	progress += (1.0 if _player.stats.spend_stamina(PUSH_STAMINA) else 0.5) / PUSHES_NEEDED
	# Trừ hao sai số cộng dồn.
	if progress >= 0.999:
		var zombie := attacker
		_finish()
		if is_instance_valid(zombie):
			zombie.shove_away(_player.global_position)
	else:
		changed.emit()


func _physics_process(delta: float) -> void:
	immune_left = maxf(immune_left - delta, 0.0)
	if not is_active():
		return
	if not is_instance_valid(attacker) or attacker.state == Zombie.State.DEAD or _player.stats.is_dead:
		_finish()
		return
	progress = maxf(progress - PROGRESS_LOSS * delta, 0.0)
	_time_left -= delta
	if _time_left <= 0.0:
		var zombie := attacker
		_finish()
		_player.stats.take_damage(zombie.bite_damage)
		_player.stats.start_bleeding()
		_player.notified.emit("Bị cắn vào tay! Băng lại ngay, để máu tự khô là viêm")
		zombie.release_grab()
		return
	changed.emit()


func _finish() -> void:
	attacker = null
	immune_left = IMMUNE_SECONDS
	changed.emit()
