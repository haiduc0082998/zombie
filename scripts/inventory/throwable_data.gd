class_name ThrowableData
extends ItemData
## Lựu đạn và bom xăng, ném bằng phím G. Xem ThrownGrenade.

enum Effect { FRAG, GAS, FLASH, FIRE }

@export_group("Khi ném")
@export var effect := Effect.FRAG
## Nổ sau chừng này giây; 0 = nổ ngay khi chạm.
@export var fuse := 2.5
@export var radius := 6.0
@export var damage := 0.0
## Khói hoặc lửa kéo dài, hoặc mục tiêu bị choáng, trong chừng này giây.
@export var seconds := 0.0
