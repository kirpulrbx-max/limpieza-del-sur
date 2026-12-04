extends Node3D
## Vida ambiental que acompaña a la recuperación del ecosistema:
## bandadas de aves (aparecen con vitalidad > 40 %), cantos procedurales de día,
## y sonido 3D del agua en estanques y cascada.

const BIRD_SHADER := preload("res://shaders/bird.gdshader")
const MAX_BIRDS := 36

var world: Node
var _mm: MultiMesh
var _birds: Array = []
var _chirp_t := 3.0
var _water_players: Array[AudioStreamPlayer3D] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Silueta en V con cuerpo: dos alas triangulares.
	for side in [-1.0, 1.0]:
		st.set_uv(Vector2(0.5, 0.5))
		st.add_vertex(Vector3(0, 0, -0.18))
		st.set_uv(Vector2(0.5 + side * 0.5, 0.5))
		st.add_vertex(Vector3(side * 0.75, 0.08, 0.08))
		st.set_uv(Vector2(0.5, 1.0))
		st.add_vertex(Vector3(0, 0, 0.22))
	st.generate_normals()
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.mesh = st.commit()
	_mm.instance_count = MAX_BIRDS
	_mm.visible_instance_count = 0
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _mm
	var mat := ShaderMaterial.new()
	mat.shader = BIRD_SHADER
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.extra_cull_margin = 200.0
	add_child(mmi)
	for flock in 4:
		var n := MAX_BIRDS / 4
		for i in n:
			_birds.append({"flock": flock, "off": Vector3(_rng.randf_range(-3, 3), _rng.randf_range(-1, 1), _rng.randf_range(-3, 3)),
				"phase": _rng.randf() * TAU})


## Sonido del agua junto a los estanques y la cascada (se recoloca al reconstruir).
func rebuild_water_sounds() -> void:
	for p in _water_players:
		p.queue_free()
	_water_players.clear()
	var loop: AudioStream = Audio.water_loop()
	for iv in world.islands.values():
		if iv.def.pond_radius > 0.0:
			_add_water(loop, iv.to_global(Vector3(iv.def.pond_offset.x, iv.layout.water_level(), iv.def.pond_offset.y)), iv.def.pond_radius * 4.0, -10.0)
	var wf: Node = world.landmarks.get_node_or_null("Waterfall")
	if wf:
		for c in wf.get_children():
			if c is GPUParticles3D:
				_add_water(loop, (c as Node3D).global_position, 30.0, -2.0)


func _add_water(stream: AudioStream, pos: Vector3, dist: float, db: float) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.bus = "Ambience"
	p.max_distance = dist
	p.unit_size = 4.0
	p.volume_db = db
	add_child(p)
	p.global_position = pos
	p.play()
	_water_players.append(p)


func _process(delta: float) -> void:
	var v := GameState.vitality
	var day := GameState.daylight()
	var visible_birds := int(MAX_BIRDS * smoothstep(0.4, 0.95, v) * (0.3 + 0.7 * day))
	_mm.visible_instance_count = visible_birds
	if visible_birds > 0:
		var t := Time.get_ticks_msec() / 1000.0
		var isl: Array = world.islands.values()
		for i in visible_birds:
			var b: Dictionary = _birds[i]
			var iv: Node3D = isl[int(b.flock) % isl.size()]
			var r: float = iv.layout.radius * (0.9 + 0.25 * int(b.flock))
			var a: float = t * (0.12 + 0.03 * int(b.flock)) + b.flock * 1.7
			var center: Vector3 = iv.global_position + Vector3(cos(a) * r, 16.0 + 5.0 * int(b.flock) + sin(t * 0.5 + b.phase) * 1.5, sin(a) * r)
			var pos: Vector3 = center + b.off
			var tangent := Vector3(-sin(a), 0, cos(a))
			_mm.set_instance_transform(i, Transform3D(Basis.looking_at(tangent, Vector3.UP).scaled(Vector3.ONE * 0.9), pos))
	# Cantos de pájaro de día cuando el ecosistema está vivo.
	if GameState.running and v > 0.35 and day > 0.4:
		_chirp_t -= delta
		if _chirp_t <= 0.0:
			_chirp_t = _rng.randf_range(2.5, 8.0) / v
			Audio.play_chirp(_rng.randi())
