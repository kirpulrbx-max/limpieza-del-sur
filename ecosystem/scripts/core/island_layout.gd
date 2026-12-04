class_name IslandLayout
extends RefCounted
## Geometría determinista de las islas: contorno, altura del terreno y parcelas.
## La usan tanto el mundo 3D como la simulación (sin depender de nodos).

const RING_START := 5.6
const RING_STEP := 3.6
const PLOT_SPACING := 3.4

var def: IslandDef
var radius: float
var world_seed := 0
var noise := FastNoiseLite.new()
var detail := FastNoiseLite.new()
var ridge := FastNoiseLite.new()
var outline_noise := FastNoiseLite.new()
## Montaña principal de la isla (posición local, altura y radio), elegida por la semilla.
var mountain_pos := Vector2.ZERO
var mountain_height := 0.0
var mountain_radius := 1.0


## Generación determinista estilo "semilla de mundo": la misma semilla produce
## exactamente las mismas islas (relieve, costa, montaña) en cualquier equipo.
func _init(d: IslandDef, r: float, seed_value: int = 0) -> void:
	def = d
	radius = r
	world_seed = seed_value
	var s := d.noise_seed + seed_value * 7919
	noise.seed = s
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.045
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = 4
	noise.fractal_gain = 0.5
	noise.domain_warp_enabled = true
	noise.domain_warp_amplitude = 12.0
	noise.domain_warp_frequency = 0.03
	detail.seed = s + 31
	detail.frequency = 0.22
	detail.fractal_octaves = 2
	ridge.seed = s + 57
	ridge.frequency = 0.09
	ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	ridge.fractal_octaves = 3
	outline_noise.seed = s + 101
	outline_noise.frequency = 0.55
	outline_noise.fractal_octaves = 3
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 13 + 7
	var angle := rng.randf() * TAU
	if d.id == &"origin":
		# La montaña nunca tapa la cascada ni el pabellón.
		for i in 24:
			if _ang_dist(angle, WATERFALL_ANGLE) > 1.0 and _ang_dist(angle, PAVILION_ANGLE) > 0.9:
				break
			angle = rng.randf() * TAU
	var heights := {"origin": Vector2(4.5, 7.5), "crystal": Vector2(7.0, 11.0), "lagoon": Vector2(3.0, 5.0)}
	var hr: Vector2 = heights.get(String(d.id), Vector2(4.0, 7.0))
	mountain_height = rng.randf_range(hr.x, hr.y)
	mountain_radius = radius * rng.randf_range(0.22, 0.3)
	mountain_pos = Vector2(cos(angle), sin(angle)) * radius * rng.randf_range(0.62, 0.7)


static func _ang_dist(a: float, b: float) -> float:
	return absf(wrapf(a - b, -PI, PI))


## Radio del contorno en la dirección angle: costa irregular con bahías y cabos.
func edge_radius(angle: float) -> float:
	var n := outline_noise.get_noise_2d(cos(angle) * 2.0, sin(angle) * 2.0)
	return radius * (1.0 + 0.15 * n)


## Altura sin colinas ni montaña (se usa para aplanar zonas construidas).
func _base_height(x: float, z: float, rr: float) -> float:
	return 1.6 * (1.0 - rr * rr) + detail.get_noise_2d(x, z) * 0.25


func height_at(x: float, z: float) -> float:
	var ang := atan2(z, x)
	var p := Vector2(x, z)
	var rr := p.length() / edge_radius(ang)
	var base := _base_height(x, z, rr)
	# Valle fértil en el centro; colinas hacia la costa; montaña con crestas.
	var hill_mask := smoothstep(0.4, 0.8, rr)
	var hills := (noise.get_noise_2d(x, z) * 0.5 + 0.35) * 3.4 * hill_mask
	var md := p.distance_to(mountain_pos) / mountain_radius
	var mountain := mountain_height * exp(-md * md * 1.4) * (0.7 + 0.45 * ridge.get_noise_2d(x, z))
	var edge := smoothstep(1.0, 0.84, rr)
	var y := base + (maxf(hills, 0.0) + mountain) * edge
	# Zonas aplanadas: pabellón y canal de la cascada.
	for b in landmark_blockers():
		var d: float = p.distance_to(b[0])
		var w := 1.0 - smoothstep(float(b[1]) * 0.8, float(b[1]) * 1.9, d)
		if w > 0.0:
			y = lerpf(y, base, w)
	if def.pond_radius > 0.0:
		var dd := p.distance_to(def.pond_offset) / def.pond_radius
		y -= 1.6 * (1.0 - smoothstep(0.55, 1.2, dd))
	return y


func water_level() -> float:
	if def.pond_radius <= 0.0:
		return -999.0
	# Nivel algo por debajo del borde del estanque.
	var lowest := 99.0
	for i in 16:
		var a := TAU * i / 16.0
		var p := def.pond_offset + Vector2(cos(a), sin(a)) * def.pond_radius * 1.05
		lowest = minf(lowest, height_at(p.x, p.y))
	return lowest - 0.12


func is_in_pond(x: float, z: float, margin: float = 0.0) -> bool:
	return def.pond_radius > 0.0 and Vector2(x, z).distance_to(def.pond_offset) < def.pond_radius + margin


## Posiciones locales (x, z) de las primeras `count` parcelas, en anillos concéntricos.
func plot_positions(count: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var ring := 0
	while out.size() < count and ring < 12:
		var r := RING_START + RING_STEP * ring
		if r > radius * 0.93 - 1.6:
			break
		var slots := int(floor(TAU * r / PLOT_SPACING))
		var offset := 0.5 * ring + PI * 0.5
		for i in slots:
			var a := offset + TAU * i / slots
			var p := Vector2(cos(a), sin(a)) * r
			if is_in_pond(p.x, p.y, 1.8) or is_blocked(p, 1.0):
				continue
			if r > edge_radius(a) - 1.8:
				continue
			out.append(p)
			if out.size() >= count:
				break
		ring += 1
	return out


## Posiciones locales de los cristales decorativos/de luz, cerca del borde.
func crystal_positions() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = def.noise_seed * 13
	for i in def.crystal_count:
		var a := TAU * (i + rng.randf_range(-0.2, 0.2)) / maxf(1, def.crystal_count) + 0.3
		var rr := edge_radius(a) * rng.randf_range(0.82, 0.9)
		out.append(Vector2(cos(a), sin(a)) * rr)
	return out


## Elementos fijos de la Isla Origen (pabellón y canal de la cascada) que bloquean
## la construcción, la hierba y la decoración.
const PAVILION_ANGLE := -0.6109
const WATERFALL_ANGLE := 3.578


var _blockers = null


func landmark_blockers() -> Array:
	if _blockers != null:
		return _blockers
	if def.id != &"origin":
		_blockers = []
		return _blockers
	var out := []
	var a := PAVILION_ANGLE
	out.append([Vector2(cos(a), sin(a)) * edge_radius(a) * 0.86, 2.5])
	var w := WATERFALL_ANGLE
	var start := def.pond_offset + Vector2(cos(w), sin(w)) * def.pond_radius * 0.95
	var end := Vector2(cos(w), sin(w)) * edge_radius(w)
	var n := int(start.distance_to(end))
	for i in n + 1:
		out.append([start.lerp(end, float(i) / maxf(n, 1)), 0.9])
	_blockers = out
	return out


func is_blocked(p: Vector2, margin := 0.0) -> bool:
	for b in landmark_blockers():
		if p.distance_to(b[0]) < b[1] + margin:
			return true
	return false
