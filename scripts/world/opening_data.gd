class_name OpeningData
extends Resource
## Cách một món đồ mở ra: hình lúc đã mở và các cánh, nắp, ngăn kéo chuyển động.
## Lúc còn đóng thì món đồ chỉ là một mesh duy nhất; Opening chỉ tạo các phần này khi có người mở.

## Thay cho mesh đang đóng; null = giữ nguyên mesh cũ.
@export var frame: Mesh
@export var leaves: Array[Mesh] = []
## Vị trí bản lề của từng cánh.
@export var pivots := PackedVector3Array()
## Góc xoay (độ) và quãng trượt lúc mở hết.
@export var turns := PackedVector3Array()
@export var slides := PackedVector3Array()
