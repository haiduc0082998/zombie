class_name Player
extends CharacterBody3D
## Điều khiển góc nhìn thứ nhất: di chuyển, nhìn và tương tác.

## Phát khi lời nhắc tương tác thay đổi; chuỗi rỗng = không nhìn vào vật nào.
signal prompt_changed(text: String)

@export var walk_speed := 3.5
@export var sprint_speed := 5.5
@export var acceleration := 30.0
@export var air_acceleration := 8.0
@export var jump_velocity := 4.2
## Radian trên mỗi pixel chuột.
@export var mouse_sensitivity := 0.0025

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _focused: Interactable
var _prompt := ""

@onready var _camera: Camera3D = $Camera
@onready var _ray: RayCast3D = $Camera/InteractionRay


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.screen_relative.x * mouse_sensitivity)
		var pitch: float = _camera.rotation.x - event.screen_relative.y * mouse_sensitivity
		_camera.rotation.x = clampf(pitch, deg_to_rad(-89.0), deg_to_rad(89.0))
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("interact") and is_instance_valid(_focused):
		_focused.interact(self)


func _physics_process(delta: float) -> void:
	_move(delta)
	_update_focus()


func _move(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity

	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var speed := sprint_speed if Input.is_action_pressed("sprint") else walk_speed
	var target := global_basis * Vector3(input.x, 0.0, input.y) * speed
	var accel := acceleration if is_on_floor() else air_acceleration
	var horizontal := Vector3(velocity.x, 0.0, velocity.z).move_toward(target, accel * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	move_and_slide()


func _update_focus() -> void:
	_focused = Interactable.find_on(_ray.get_collider() as Node)
	var text := _focused.prompt if _focused else ""
	if text != _prompt:
		_prompt = text
		prompt_changed.emit(text)
