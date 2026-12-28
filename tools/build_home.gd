extends "res://tools/build_city.gd"
## Chỉ dựng lại chung cư của người chơi và đồ đạc rời, không đụng tới phần còn lại của thành phố:
##   godot --headless --path . --script res://tools/build_home.gd


func _run() -> void:
	_material = load("res://assets/city/vertex_color.tres")
	_build_furniture()
	_build_home_tower()
	quit()
