extends Node
## Almacén lleno + imán: godot -- --test-script=res://tests/full_store.gd
var world: Node
var _toasts := 0


func _ready() -> void:
	SaveManager.settings.offline_enabled = false
	await get_tree().process_frame
	world.start_game(false, 99, false)
	await get_tree().create_timer(1.0).timeout
	GameState.notify.connect(func(_t, _k): _toasts += 1)
	GameState.res["water"] = GameState.cap("water")
	var p: Node3D = world.player
	var start := p.global_position + p.global_basis * Vector3(0, 1.0, -0.9)
	var dew: Node3D = world.phenomena.spawn("dew", start, DB.island(&"origin"))
	for k in 120:
		await get_tree().process_frame
	var stayed := is_instance_valid(dew) and dew.global_position.distance_to(start) < 0.3
	print("rocío no se pega con almacén lleno: ", stayed)
	print("sin avisos repetidos: ", _toasts <= 1, " (", _toasts, ")")
	GameState.res["water"] = 0.0
	for k in 120:
		await get_tree().process_frame
	print("con sitio se recoge: ", not is_instance_valid(dew) or dew.collected, " agua=", GameState.res["water"])
	print("FULLSTORE DONE")
	get_tree().quit()
