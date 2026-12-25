class_name ItemIcons
extends Node
## Chụp mô hình 3D của vật phẩm thành icon. Mỗi mô hình chỉ render một lần rồi dùng lại.

const ICON_SIZE := 96
const VIEW_DIRECTION := Vector3(1.0, 0.4, 0.35)

var _textures: Dictionary[Mesh, Texture2D] = {}


func icon_for(item: ItemData) -> Texture2D:
	if not _textures.has(item.mesh):
		_textures[item.mesh] = _render(item.mesh)
	return _textures[item.mesh]


func _render(mesh: Mesh) -> Texture2D:
	var bounds := mesh.get_aabb()
	var is_long := bounds.size.z > bounds.size.y * 2.5
	var viewport := SubViewport.new()
	# Đồ dài như súng trường dùng khung hình chữ nhật cho đỡ bị thu nhỏ.
	viewport.size = Vector2i(ICON_SIZE * (2 if is_long else 1), ICON_SIZE)
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

	var model := MeshInstance3D.new()
	model.mesh = mesh
	model.position = -bounds.get_center()
	viewport.add_child(model)

	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = bounds.size.length() * (0.5 if is_long else 0.95)
	camera.near = 0.01
	camera.position = VIEW_DIRECTION.normalized() * 2.0
	camera.basis = Basis.looking_at(-VIEW_DIRECTION)
	camera.environment = Environment.new()
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color.WHITE
	camera.environment.ambient_light_energy = 0.6
	viewport.add_child(camera)

	var light := DirectionalLight3D.new()
	light.basis = Basis.looking_at(Vector3(-1.0, -1.2, -0.2))
	viewport.add_child(light)

	add_child(viewport)
	return viewport.get_texture()
