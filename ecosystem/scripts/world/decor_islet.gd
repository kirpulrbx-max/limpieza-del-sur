class_name DecorIslet
extends Node3D
## Islote decorativo lejano: terreno con ruido, base rocosa irregular con textura,
## árboles reales (Poly Haven, CC0), arbustos y rocas. Solo visual, sin colisión.

const TERRAIN_SHADER := preload("res://shaders/terrain.gdshader")
const TREES := ["jacaranda_tree", "island_tree_02"]
const SHRUBS := ["shrub_03", "shrub_sorrel_01", "fern_02"]
const ROCKS := ["rock_09", "moon_rock_02", "moon_rock_06"]

static var _mat: ShaderMaterial


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = TERRAIN_SHADER
		_mat.set_shader_parameter("grass_dead", Color(0.56, 0.5, 0.42))
		_mat.set_shader_parameter("grass_lush", Color(0.36, 0.74, 0.34))
		_mat.set_shader_parameter("rock_color", Color(0.74, 0.76, 0.8))
		_mat.set_shader_parameter("glow_color", Color(0.4, 0.9, 1.0))
		_mat.set_shader_parameter("noise_tex", ProcMesh.noise_texture(true, false, 0.03))
		_mat.set_shader_parameter("vitality", 0.85)
		if ResourceLoader.exists("res://assets/textures/grass004_color.jpg"):
			_mat.set_shader_parameter("grass_tex", load("res://assets/textures/grass004_color.jpg"))
			_mat.set_shader_parameter("grass_nrm", load("res://assets/textures/grass004_normal.jpg"))
			_mat.set_shader_parameter("rock_tex", load("res://assets/textures/rock035_color.jpg"))
			_mat.set_shader_parameter("rock_nrm", load("res://assets/textures/rock035_normal.jpg"))
			_mat.set_shader_parameter("use_detail", true)
	return _mat


## Construye el islote. `radius` en metros; `seed_value` decide forma y vegetación.
func build(radius: float, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.9 / radius
	noise.fractal_octaves = 4
	var outline := FastNoiseLite.new()
	outline.seed = seed_value + 3
	outline.frequency = 1.4
	var rock := FastNoiseLite.new()
	rock.seed = seed_value + 7
	rock.frequency = 0.12
	var depth := radius * rng.randf_range(1.1, 1.6)
	var mound := radius * rng.randf_range(0.08, 0.16)
	var edge := func(a: float) -> float:
		return radius * (1.0 + 0.22 * outline.get_noise_2d(cos(a), sin(a)))
	var height := func(x: float, z: float, rr: float) -> float:
		return mound * (1.0 - rr * rr) + noise.get_noise_2d(x, z) * radius * 0.1 * (1.0 - rr * 0.6)

	var nr := 10
	var ns := 40
	var nd := 9
	var rings: Array = [[Vector3(0, height.call(0.0, 0.0, 0.0), 0)]]
	for i in range(1, nr + 1):
		var f := float(i) / nr
		var ring: Array = []
		for j in ns:
			var a := TAU * j / ns
			var er: float = edge.call(a) * f
			var x := cos(a) * er
			var z := sin(a) * er
			ring.append(Vector3(x, height.call(x, z, f), z))
		rings.append(ring)
	var top: Array = rings[nr]
	var lip: Array = []
	for j in ns:
		var p: Vector3 = top[j]
		lip.append(Vector3(p.x * 1.04, p.y - radius * 0.06, p.z * 1.04))
	rings.append(lip)
	for k in range(1, nd + 1):
		var t := float(k) / nd
		var ring: Array = []
		for j in ns:
			var p: Vector3 = lip[j]
			var a := TAU * j / ns
			if k == nd:
				ring.append(Vector3(0, lip[0].y - depth * 1.1, 0))
				continue
			var shrink := pow(1.0 - t, 1.25)
			var bump := 1.0 + 0.28 * rock.get_noise_3d(cos(a) * 9.0, t * 12.0, sin(a) * 9.0)
			var y := p.y - t * depth * (1.0 + 0.3 * rock.get_noise_2d(cos(a) * 5.0, sin(a) * 5.0))
			ring.append(Vector3(p.x * shrink * bump, y, p.z * shrink * bump))
		rings.append(ring)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ids: Array = []
	var idx := 0
	for ring in rings:
		var r_ids: Array = []
		for v in ring:
			st.set_uv(Vector2(v.x, v.z) * 0.1)
			st.add_vertex(v)
			r_ids.append(idx)
			idx += 1
		ids.append(r_ids)
	for j in ns:
		st.add_index(ids[0][0])
		st.add_index(ids[1][j])
		st.add_index(ids[1][(j + 1) % ns])
	for r in range(1, rings.size() - 1):
		var a_ids: Array = ids[r]
		var b_ids: Array = ids[r + 1]
		for j in ns:
			var j2 := (j + 1) % ns
			st.add_index(a_ids[j])
			st.add_index(b_ids[j])
			st.add_index(b_ids[j2])
			st.add_index(a_ids[j])
			st.add_index(b_ids[j2])
			st.add_index(a_ids[j2])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Terrain"
	mi.mesh = st.commit()
	mi.material_override = material()
	add_child(mi)

	# Vegetación y rocas sobre la superficie.
	var placed: Array[Vector2] = []
	var n_trees := clampi(int(radius / 3.2), 1, 4)
	var n_shrubs := clampi(int(radius * 1.2), 3, 12)
	var n_rocks := clampi(int(radius * 0.5), 2, 6)
	_scatter(rng, edge, height, placed, TREES, n_trees, Vector2(0.0, 0.55), Vector2(radius * 0.7, radius * 1.15), radius * 0.45, 400.0)
	_scatter(rng, edge, height, placed, ROCKS, n_rocks, Vector2(0.6, 0.92), Vector2(0.6, 1.6), 1.2, 220.0)
	_scatter(rng, edge, height, placed, SHRUBS, n_shrubs, Vector2(0.2, 0.85), Vector2(0.6, 1.4), 1.0, 220.0)


func _scatter(rng: RandomNumberGenerator, edge: Callable, height: Callable, placed: Array[Vector2],
		ids: Array, count: int, band: Vector2, size: Vector2, spacing: float, lod: float) -> void:
	for i in count:
		for attempt in 12:
			var a := rng.randf() * TAU
			var f := rng.randf_range(band.x, band.y)
			var p := Vector2(cos(a), sin(a)) * float(edge.call(a)) * f
			var ok := true
			for q in placed:
				if p.distance_to(q) < spacing:
					ok = false
					break
			if not ok:
				continue
			placed.append(p)
			var id: String = ids[rng.randi() % ids.size()]
			var node := AssetLib.instance(id, rng.randf_range(size.x, size.y))
			if node == null:
				return
			add_child(node)
			node.position = Vector3(p.x, float(height.call(p.x, p.y, f)) - 0.1, p.y)
			node.rotation.y = rng.randf() * TAU
			AssetLib.set_lod(node, lod, ids == TREES)
			break
