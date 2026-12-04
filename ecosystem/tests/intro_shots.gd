extends Node
## Reproduce el prólogo con una semilla fija y captura una imagen por escena:
##   godot -- --intro-shots=/ruta/carpeta
var world: Node


func _ready() -> void:
	var dir := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--intro-shots="):
			dir = a.substr(14)
	DirAccess.make_dir_recursive_absolute(dir)
	SaveManager.save_path = "user://intro_test.json"
	await get_tree().create_timer(1.0).timeout
	world.start_game(false, GameState.seed_from_text("ecosystem"), true)
	var c: Node = world.get_node("IntroCinematic")
	var shot_scene := -1
	while is_instance_valid(c) and not c._done:
		await get_tree().process_frame
		if c._scene < c._durations.size() and c._scene != shot_scene and c._scene_t > c._durations[c._scene] * 0.6:
			shot_scene = c._scene
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/escena_%d.png" % [dir, shot_scene + 1])
			print("captura escena ", shot_scene + 1)
	await get_tree().create_timer(2.0).timeout
	print("RUNNING=", GameState.running, " vitalidad=", GameState.vitality, " fenomenos=", world.phenomena.items.size())
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/juego.png" % dir)
	SaveManager.delete_save()
	get_tree().quit()
