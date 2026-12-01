extends Node3D
## Elementos de escenario de la Isla Origen: cascada que cae al vacío desde el borde y
## pabellón de cristal (arquitectura futurista). Se recolocan cuando la isla se expande.

const WATERFALL_SHADER := preload("res://shaders/waterfall.gdshader")

var island: Node3D
var _mist: GPUParticles3D


func setup(iv: Node3D) -> void:
	island = iv
	rebuild()


func rebuild() -> void:
	for c in get_children():
		c.free()
	_build_waterfall(IslandLayout.WATERFALL_ANGLE)
	_build_pavilion(IslandLayout.PAVILION_ANGLE)


func _free_spot(angle: float, frac: float) -> Vector2:
	var lay: IslandLayout = island.layout
	return Vector2(cos(angle), sin(angle)) * lay.edge_radius(angle) * frac


func _build_waterfall(angle: float) -> void:
	var lay: IslandLayout = island.layout
	var root := Node3D.new()
	root.name = "Waterfall"
	add_child(root)
	var rim := _free_spot(angle, 1.0)
	var top: Vector3 = island.to_global(Vector3(rim.x, lay.height_at(rim.x * 0.97, rim.y * 0.97) - 0.05, rim.y))
	var out := Vector3(cos(angle), 0, sin(angle))
	# Canal de cristal desde la orilla del estanque hasta el borde.
	var start2 := lay.def.pond_offset + Vector2(cos(angle), sin(angle)) * lay.def.pond_radius * 0.95
	var p0: Vector3 = island.to_global(Vector3(start2.x, lay.water_level() - 0.05, start2.y))
	var channel_len := p0.distance_to(top)
	var channel := Node3D.new()
	root.add_child(channel)
	channel.global_position = (p0 + top) * 0.5 + Vector3(0, 0.02, 0)
	channel.look_at(top + Vector3(0, 0.02, 0), Vector3.UP)
	var bed := BoxMesh.new()
	bed.size = Vector3(1.3, 0.1, channel_len)
	ProcMesh.add(channel, bed, ProcMesh.white(), Vector3(0, -0.1, 0))
	var stream := BoxMesh.new()
	stream.size = Vector3(1.05, 0.02, channel_len)
	var smat := ShaderMaterial.new()
	smat.shader = WATERFALL_SHADER
	smat.set_shader_parameter("noise_tex", ProcMesh.noise_texture(true, false, 0.05))
	smat.set_shader_parameter("speed", 0.6)
	ProcMesh.add(channel, stream, smat, Vector3(0, -0.02, 0), Vector3.ONE, Vector3.ZERO, false)
	for side in [-1.0, 1.0]:
		var rail := BoxMesh.new()
		rail.size = Vector3(0.06, 0.06, channel_len)
		ProcMesh.add(channel, rail, ProcMesh.neon(Color(0.5, 1.0, 0.9), 2.0), Vector3(side * 0.68, 0.02, 0), Vector3.ONE, Vector3.ZERO, false)
	# Cortina de agua cayendo al vacío.
	var fall_h := 26.0
	var quad := QuadMesh.new()
	quad.size = Vector2(1.6, fall_h)
	var fall := MeshInstance3D.new()
	fall.mesh = quad
	var fmat := ShaderMaterial.new()
	fmat.shader = WATERFALL_SHADER
	fmat.set_shader_parameter("noise_tex", ProcMesh.noise_texture(true, false, 0.05))
	fall.material_override = fmat
	fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(fall)
	fall.global_position = top + out * 0.45 - Vector3(0, fall_h * 0.5, 0)
	fall.look_at(fall.global_position + out, Vector3.UP)
	fall.rotate_object_local(Vector3.UP, PI)
	# Espuma y neblina en el borde
	_mist = GPUParticles3D.new()
	_mist.amount = 40
	_mist.lifetime = 2.2
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.6, 0.1, 0.2)
	pm.direction = Vector3(out.x, -1.0, out.z)
	pm.spread = 25.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.6
	pm.gravity = Vector3(0, -2.5, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.8
	_mist.process_material = pm
	_mist.draw_pass_1 = ProcMesh.sphere(0.12, 8)
	_mist.material_override = ProcMesh.glass(Color(0.9, 1.0, 1.0, 0.2), 0.6, 0.5, 1.4)
	root.add_child(_mist)
	_mist.global_position = top + out * 0.4


func _build_pavilion(angle: float) -> void:
	var lay: IslandLayout = island.layout
	var spot := _free_spot(angle, 0.86)
	var base: Vector3 = island.to_global(Vector3(spot.x, lay.height_at(spot.x, spot.y), spot.y))
	var root := Node3D.new()
	root.name = "GlassPavilion"
	add_child(root)
	root.global_position = base
	root.rotation.y = -angle + PI * 0.5
	ProcMesh.add(root, ProcMesh.cylinder(2.1, 2.3, 0.35, 48), ProcMesh.white(), Vector3(0, 0.1, 0))
	ProcMesh.add(root, ProcMesh.torus(2.15, 2.25, 64), ProcMesh.neon(Color(0.45, 1.0, 0.85), 2.5), Vector3(0, 0.3, 0), Vector3.ONE, Vector3.ZERO, false)
	for i in 6:
		var a := TAU * i / 6.0
		ProcMesh.add(root, ProcMesh.cylinder(0.06, 0.08, 2.6, 12), ProcMesh.chrome(), Vector3(cos(a) * 1.8, 1.6, sin(a) * 1.8))
	var dome := SphereMesh.new()
	dome.radius = 2.0
	dome.height = 2.0
	dome.is_hemisphere = true
	dome.radial_segments = 40
	dome.rings = 14
	ProcMesh.add(root, dome, ProcMesh.glass(Color(0.75, 1.0, 0.95, 0.12), 0.35, 0.9, 2.2), Vector3(0, 2.85, 0), Vector3(1, 0.7, 1), Vector3.ZERO, false)
	ProcMesh.add(root, ProcMesh.torus(1.95, 2.05, 64), ProcMesh.white(), Vector3(0, 2.9, 0))
	ProcMesh.add(root, ProcMesh.sphere(0.25, 16), ProcMesh.neon(Color(0.6, 1.0, 0.9), 3.0), Vector3(0, 4.25, 0), Vector3.ONE, Vector3.ZERO, false)
	# Jardín interior con un modelo real
	var plant := AssetLib.instance("calathea_orbifolia_01", 0.9)
	if plant:
		root.add_child(plant)
		plant.position = Vector3(0, 0.3, 0)
	var light := OmniLight3D.new()
	light.light_color = Color(0.6, 1.0, 0.9)
	light.omni_range = 6.0
	light.light_energy = 0.8
	light.position = Vector3(0, 2.4, 0)
	root.add_child(light)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	for i in 6:
		var a2 := TAU * i / 6.0
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = 0.1
		sh.height = 2.6
		cs.shape = sh
		cs.position = Vector3(cos(a2) * 1.8, 1.6, sin(a2) * 1.8)
		body.add_child(cs)
	root.add_child(body)
