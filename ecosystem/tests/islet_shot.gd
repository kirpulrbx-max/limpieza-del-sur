extends SceneTree
## Captura de prueba de los islotes decorativos: godot -s tests/islet_shot.gd -- <salida.png>


func _initialize() -> void:
	var root := Node3D.new()
	get_root().add_child(root)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.8, 0.95)
	env.environment.ambient_light_color = Color(0.8, 0.88, 1.0)
	env.environment.ambient_light_energy = 0.7
	env.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 35, 0)
	sun.shadow_enabled = true
	root.add_child(sun)
	for i in 3:
		var islet := DecorIslet.new()
		root.add_child(islet)
		islet.position = Vector3((i - 1) * 26.0, i * 3.0 - 3.0, -10.0 * absf(i - 1))
		islet.build([7.0, 11.0, 5.5][i], 77 + i * 13)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.position = Vector3(0, 9, 34)
	cam.look_at(Vector3(0, 1, -4))
	cam.current = true
	for f in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()
