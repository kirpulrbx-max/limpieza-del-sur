extends Node
## Reproduce el inventario lleno: godot -- --test-script=res://tests/inventory_full.gd
var world: Node


func _ready() -> void:
	SaveManager.settings.offline_enabled = false
	await get_tree().process_frame
	world.start_game(false, 1234, false)
	await get_tree().create_timer(1.0).timeout
	# Llenar todas las casillas.
	var ids := []
	for d in DB.items:
		ids.append(String(d.id))
	print("items: ", ids.size(), " slots: ", Inventory.slots.size())
	var i := 0
	while Inventory.space_for("leaves") > 0 or i < ids.size():
		var id: String = ids[i % ids.size()]
		Inventory.add(id, 999)
		i += 1
		if i > 500:
			break
	print("lleno: ", Inventory.slots.filter(func(s): return s.is_empty()).size(), " vacías")
	world.hud.open_menu("inventory")
	for k in 120:
		await get_tree().process_frame
	await _shot("inv_lleno")
	print("add con lleno -> ", Inventory.add("leaves", 1))
	var before: int = world.pickups.items.size()
	GameState.give({"item:stone": 3})
	print("recompensa sin sitio cae al suelo: ", world.pickups.items.size() - before == 3)
	Inventory.queue.append({"recipe": "r_compost", "remaining": 0.1})
	Inventory.tick(1.0)
	print("fabricación espera sin perderse: ", Inventory.queue.size() == 1 and Inventory.queue[0].get("waiting", false))
	Inventory.remove("leaves", 99)
	Inventory.tick(0.1)
	print("fabricación completa al liberar: ", Inventory.queue.is_empty() and Inventory.count("compost") >= 1)
	for k in 60:
		await get_tree().process_frame
	world.hud.open_menu("crafting")
	for k in 60:
		await get_tree().process_frame
	await _shot("crafting_lleno")
	world.hud.close_menu() if world.hud.has_method("close_menu") else null
	for k in 30:
		await get_tree().process_frame
	await _shot("hud_lleno")
	print("INVTEST DONE")
	get_tree().quit()


func _shot(n: String) -> void:
	var dir := OS.get_environment("SHOTS")
	if dir != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, n])
