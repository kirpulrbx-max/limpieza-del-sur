extends Node
## Captura solo el menú principal: godot -- --title-shot=/ruta.png
var world: Node


func _ready() -> void:
	var path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--title-shot="):
			path = a.substr(13)
	world.hud.show_title()
	await get_tree().create_timer(4.0).timeout
	world.hud.title.modulate.a = 1.0
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()
