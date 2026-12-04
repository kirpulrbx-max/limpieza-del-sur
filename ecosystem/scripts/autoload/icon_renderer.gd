extends Node
## Genera los iconos del inventario renderizando el modelo 3D real de cada objeto en un
## SubViewport (fondo transparente, iluminación de estudio). Sin GPU (headless) se usan
## los iconos vectoriales de respaldo.

signal icon_ready(id: String)

const SIZE := 128

var _tex := {}
var _vp: SubViewport
var _cam: Camera3D
var _holder: Node3D


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_vp = SubViewport.new()
	_vp.size = Vector2i(SIZE, SIZE)
	_vp.transparent_bg = true
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.9, 1.0)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.4
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-45, 35, 0)
	key.light_energy = 1.6
	_vp.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 200, 0)
	rim.light_color = Color(0.5, 1.0, 0.85)
	rim.light_energy = 1.2
	_vp.add_child(rim)
	_cam = Camera3D.new()
	_cam.fov = 28.0
	_vp.add_child(_cam)
	_holder = Node3D.new()
	_vp.add_child(_holder)
	_render_all()


func icon(id: String) -> Texture2D:
	return _tex.get(id)


func _render_all() -> void:
	await get_tree().process_frame
	for d in DB.items:
		var model := ItemVisuals.make(d)
		_holder.add_child(model)
		model.rotation.y = 0.6
		var aabb := AssetLib._bounds(model)
		if aabb.size == Vector3.ZERO:
			aabb = AABB(Vector3(-0.2, 0, -0.2), Vector3(0.4, 0.4, 0.4))
		var center := model.global_transform * aabb.get_center()
		var radius := aabb.size.length() * 0.5
		var dist := radius / sin(deg_to_rad(_cam.fov * 0.5)) * 1.05
		_cam.look_at_from_position(center + Vector3(0.55, 0.55, 1.0).normalized() * dist, center, Vector3.UP)
		_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img := _vp.get_texture().get_image()
		_tex[String(d.id)] = ImageTexture.create_from_image(img)
		model.queue_free()
		icon_ready.emit(String(d.id))
