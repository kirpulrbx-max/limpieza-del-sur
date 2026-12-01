extends Node
## Prólogo narrado: el continente vivo, su degradación (falta de oxígeno), el terremoto
## que lo divide y las islas que quedan suspendidas en el cielo. Usa las islas reales del
## mundo (generadas con la semilla): empiezan unidas y el terremoto las separa hasta su
## posición final. Narración de res://assets/audio/narration/nN.mp3 si existe; siempre
## con subtítulos. Espacio / Esc / Intro para saltar.

signal finished

const LINES := [
	"Hubo un tiempo en que el mundo respiraba. Un único continente, cubierto de bosques, ríos de cristal y un cielo lleno de vida.",
	"Pero un día, el mundo empezó a apagarse. Las hojas perdieron su color... y el aire, poco a poco, se fue quedando sin oxígeno.",
	"Entonces, la tierra tembló. Un terremoto como ningún otro partió el continente en pedazos.",
	"Los fragmentos se elevaron, separados por el vacío... y quedaron suspendidos en el cielo, como islas dormidas.",
	"De aquel mundo solo queda una pequeña isla sin vida... y una última semilla de esperanza. Tú.",
	"Devuelve el agua, la luz y el oxígeno. Une de nuevo las islas. Haz que el mundo vuelva a respirar.",
]
const DEFAULT_DURATION := [9.5, 10.5, 7.5, 8.5, 7.5, 7.5]

var world: Node
var cam: Camera3D
var _layer: CanvasLayer
var _subtitle: Label
var _fade: ColorRect
var _voice: AudioStreamPlayer
var _durations: Array = []
var _scene := -1
var _scene_t := 0.0
var _orig := {}
var _together := {}
var _chunks: Array = []
var _shake := 0.0
var _cam_pos := Vector3.ZERO
var _cam_look := Vector3.ZERO
var _center := Vector3.ZERO
var _seed_orb: Node3D
var _done := false
var _rng := RandomNumberGenerator.new()


func play(w: Node) -> void:
	world = w
	_rng.seed = GameState.world_seed
	var origin: Node3D = world.islands["origin"]
	_center = Vector3.ZERO
	for id in world.islands:
		var iv: Node3D = world.islands[id]
		_orig[id] = iv.position
		_center += iv.position
		if iv.dome:
			iv.dome.visible = false
		for p in iv.plots:
			p.visible = false
	_center /= world.islands.size()
	# Posiciones "antes del terremoto": todas las islas encajadas alrededor de la Isla Origen.
	for id in world.islands:
		var iv: Node3D = world.islands[id]
		if id == "origin":
			_together[id] = iv.position
			continue
		var dir: Vector3 = (iv.position - origin.position)
		dir.y = 0.0
		dir = dir.normalized()
		_together[id] = origin.position + dir * (origin.layout.radius + iv.layout.radius - 4.0)
		iv.position = _together[id]
	_build_chunks(origin)
	cam = Camera3D.new()
	cam.fov = 62.0
	cam.far = 1500.0
	world.add_child(cam)
	cam.make_current()
	_build_ui()
	_voice = AudioStreamPlayer.new()
	_voice.bus = "SFX"
	add_child(_voice)
	for i in LINES.size():
		var path := "res://assets/audio/narration/n%d.mp3" % (i + 1)
		var d: float = DEFAULT_DURATION[i]
		if ResourceLoader.exists(path):
			var st: AudioStream = load(path)
			d = maxf(d, st.get_length() + 1.2)
		_durations.append(d)
	GameState.time_of_day = 0.42
	_cam_pos = _center + Vector3(0, 70, 130)
	_cam_look = origin.position
	_next_scene()


## Fragmentos de tierra que rellenan el continente y caen al vacío con el terremoto.
func _build_chunks(origin: Node3D) -> void:
	var rock := ProcMesh.gloss(Color(0.72, 0.78, 0.86), 0.6)
	var grass := ProcMesh.gloss(Color(0.35, 0.8, 0.4), 0.5)
	for id in world.islands:
		if id == "origin":
			continue
		var mid: Vector3 = (origin.position + _together[id]) * 0.5
		for k in 4:
			var c := Node3D.new()
			world.add_child(c)
			var off := Vector3(_rng.randf_range(-9, 9), _rng.randf_range(-1.5, 0.0), _rng.randf_range(-9, 9))
			c.position = mid + off
			var s := _rng.randf_range(5.0, 9.0)
			ProcMesh.add(c, ProcMesh.cylinder(s, s * 0.1, s * 1.4, 9), rock, Vector3(0, -s * 0.7, 0), Vector3.ONE, Vector3(0, _rng.randf() * TAU, 0), false)
			ProcMesh.add(c, ProcMesh.cylinder(s * 1.02, s, 0.6, 9), grass, Vector3(0, 0.1, 0), Vector3.ONE, Vector3.ZERO, false)
			c.set_meta("vel", (c.position - origin.position).normalized() * _rng.randf_range(2.0, 5.0) + Vector3(0, -_rng.randf_range(1.0, 4.0), 0))
			c.set_meta("spin", Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf_range(-0.3, 0.3), _rng.randf_range(-0.3, 0.3)))
			_chunks.append(c)


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 30
	add_child(_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = Aero.theme()
	_layer.add_child(root)
	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color(0, 0, 0, 0.92)
		bar.anchor_right = 1.0
		if top:
			bar.offset_bottom = 70
		else:
			bar.anchor_top = 1.0
			bar.anchor_bottom = 1.0
			bar.offset_top = -110
		root.add_child(bar)
	_subtitle = Aero.label("", 24, Color(0.95, 1.0, 0.97), false)
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle.anchor_left = 0.12
	_subtitle.anchor_right = 0.88
	_subtitle.anchor_top = 1.0
	_subtitle.anchor_bottom = 1.0
	_subtitle.offset_top = -100
	_subtitle.offset_bottom = -20
	_subtitle.add_theme_constant_override("outline_size", 6)
	root.add_child(_subtitle)
	var skip := Aero.label("Espacio / Esc para saltar", 13, Color(1, 1, 1, 0.5))
	skip.anchor_left = 1.0
	skip.anchor_right = 1.0
	skip.offset_left = -220
	skip.offset_top = 24
	root.add_child(skip)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_fade)
	create_tween().tween_property(_fade, "color:a", 0.0, 2.0)


func _next_scene() -> void:
	_scene += 1
	_scene_t = 0.0
	if _scene >= LINES.size():
		_finish()
		return
	_subtitle.text = LINES[_scene]
	_subtitle.modulate.a = 0.0
	create_tween().tween_property(_subtitle, "modulate:a", 1.0, 0.8)
	var path := "res://assets/audio/narration/n%d.mp3" % (_scene + 1)
	if ResourceLoader.exists(path):
		_voice.stream = load(path)
		_voice.play()
	match _scene:
		2:
			_shake = 1.0
			Audio.play("quake", 1.0, 2.0)
		4:
			_spawn_seed_orb()


func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("jump") or (event is InputEventKey and event.pressed and event.keycode == KEY_ENTER):
		get_viewport().set_input_as_handled()
		_finish()


func _process(delta: float) -> void:
	if _done:
		return
	_scene_t += delta
	var dur: float = _durations[_scene]
	var k := clampf(_scene_t / dur, 0.0, 1.0)
	var origin: Node3D = world.islands["origin"]
	var target_pos := _cam_pos
	var target_look := _cam_look
	match _scene:
		0:
			GameState.vitality = 1.0
			var a := 0.4 + k * 0.5
			target_pos = _center.lerp(origin.position, 0.5) + Vector3(cos(a) * 92.0, 44.0, sin(a) * 92.0)
			target_look = origin.position
		1:
			GameState.vitality = lerpf(1.0, 0.0, smoothstep(0.0, 0.85, k))
			var a2 := 0.9 + k * 0.35
			target_pos = origin.position + Vector3(cos(a2) * 70.0, 34.0, sin(a2) * 70.0)
			target_look = origin.position
		2, 3:
			GameState.vitality = 0.0
			var total: float = _durations[2] + _durations[3]
			var tk := clampf(((_scene_t if _scene == 2 else _durations[2] + _scene_t)) / total, 0.0, 1.0)
			var e := 1.0 - pow(1.0 - tk, 3.0)
			for id in world.islands:
				world.islands[id].position = (_together[id] as Vector3).lerp(_orig[id], e)
			for c in _chunks:
				if is_instance_valid(c):
					c.position += (c.get_meta("vel") as Vector3) * delta * (1.0 + tk * 3.0)
					c.rotation += (c.get_meta("spin") as Vector3) * delta
					c.scale = Vector3.ONE * maxf(0.01, 1.0 - tk * 0.9)
			if _scene == 2:
				_shake = maxf(_shake, 0.6 * (1.0 - k))
				target_pos = origin.position + Vector3(40.0, 26.0, 80.0)
			else:
				target_pos = _center + Vector3(0.0, 55.0, 175.0)
			target_look = _center
		4:
			target_pos = origin.position + Vector3(6.0, 14.0, 32.0)
			target_look = origin.position + Vector3(0, 1.5, 0)
			if _seed_orb:
				_seed_orb.position.y = lerpf(_seed_orb.get_meta("y0"), _seed_orb.get_meta("y1"), smoothstep(0.0, 1.0, k))
		5:
			var head: Vector3 = world.player.camera.global_position
			var fwd: Vector3 = -world.player.camera.global_transform.basis.z
			target_pos = head.lerp(head + Vector3(0, 6, 10), 1.0 - smoothstep(0.2, 0.95, k))
			target_look = head + fwd * 10.0
			if k > 0.75 and _fade.color.a < 0.01:
				create_tween().tween_property(_fade, "color:a", 1.0, dur * 0.25)
	var s := clampf(delta * 0.9, 0.0, 1.0)
	_cam_pos = _cam_pos.lerp(target_pos, s)
	_cam_look = _cam_look.lerp(target_look, s)
	_shake = maxf(0.0, _shake - delta * 0.12)
	var jitter := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * _shake * 1.2
	cam.look_at_from_position(_cam_pos + jitter, _cam_look + jitter * 0.5, Vector3.UP)
	if _scene_t >= dur:
		_next_scene()


func _spawn_seed_orb() -> void:
	var origin: Node3D = world.islands["origin"]
	_seed_orb = Node3D.new()
	world.add_child(_seed_orb)
	var p: Vector3 = origin.surface_point(Vector2(2.5, 7.5))
	_seed_orb.position = p + Vector3(0, 18, 0)
	_seed_orb.set_meta("y0", p.y + 18.0)
	_seed_orb.set_meta("y1", p.y + 1.3)
	ProcMesh.add(_seed_orb, ProcMesh.sphere(0.35, 20), ProcMesh.glass(Color(1.0, 0.9, 0.5, 0.3), 2.5, 1.0, 1.6, 3.0), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, false)
	ProcMesh.add(_seed_orb, ProcMesh.sphere(0.12, 12), ProcMesh.neon(Color(1.0, 0.95, 0.7), 5.0), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, false)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.9, 0.6)
	l.omni_range = 9.0
	l.light_energy = 2.5
	_seed_orb.add_child(l)


func _finish() -> void:
	if _done:
		return
	_done = true
	_voice.stop()
	for id in world.islands:
		var iv: Node3D = world.islands[id]
		iv.position = _orig[id]
		if iv.dome:
			iv.dome.visible = true
		for p in iv.plots:
			if is_instance_valid(p):
				p.visible = true
	for c in _chunks:
		if is_instance_valid(c):
			c.queue_free()
	if _seed_orb:
		_seed_orb.queue_free()
	GameState.vitality = 0.0
	world.player.camera.make_current()
	cam.queue_free()
	_fade.color.a = 1.0
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 0.0, 1.2)
	tw.tween_callback(func():
		finished.emit()
		queue_free())
