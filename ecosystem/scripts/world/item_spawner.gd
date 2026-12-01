extends Node3D
## ItemPickup + reglas de aparición: los objetos aparecen en el mundo según el estado del
## ecosistema (plantas maduras, cristales, estanques, noche, estructuras, fauna) y se
## regeneran con el tiempo. Se recogen mirando + E.

## id -> [intervalo s, máximo simultáneo]
const RULES := {
	"leaves": [18.0, 4], "wood": [28.0, 3], "stone": [28.0, 3], "minerals": [24.0, 3],
	"flowers": [30.0, 3], "fruit": [40.0, 2], "algae": [32.0, 2], "mushroom": [16.0, 4],
	"tech_fragment": [90.0, 1], "creature_egg": [120.0, 1],
}

var world: Node
var items: Array = []
var _timers := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	for k in RULES:
		_timers[k] = _rng.randf_range(2.0, 10.0)


func clear() -> void:
	for it in items:
		if is_instance_valid(it):
			it.queue_free()
	items.clear()


func count(id: String) -> int:
	var n := 0
	for it in items:
		if is_instance_valid(it) and it.item_id == id:
			n += 1
	return n


func _process(delta: float) -> void:
	if not GameState.running:
		return
	for k in RULES:
		_timers[k] -= delta
		if _timers[k] > 0.0:
			continue
		_timers[k] = RULES[k][0] * _rng.randf_range(0.8, 1.2)
		if count(k) < RULES[k][1]:
			var pos = _spawn_point(k)
			if pos != null:
				spawn(k, pos)
	# Los hongos luminosos se desvanecen al amanecer.
	if GameState.daylight() > 0.55:
		for it in items.duplicate():
			if is_instance_valid(it) and it.item_id == "mushroom":
				_remove(it)
	_relic_check()


func _islands() -> Array:
	var out := []
	for iv in world.islands.values():
		if GameState.is_island_unlocked(iv.def.id):
			out.append(iv)
	return out


func _surface(iv) -> Variant:
	for i in 12:
		var a := _rng.randf() * TAU
		var r: float = sqrt(_rng.randf()) * iv.layout.edge_radius(a) * 0.85
		var p := Vector2(cos(a), sin(a)) * r
		if iv.layout.is_in_pond(p.x, p.y, 0.8) or iv.layout.is_blocked(p, 0.5):
			continue
		var near_plot := false
		for q in iv.layout.plot_positions(GameState.plot_count(iv.def.id)):
			if p.distance_to(q) < 1.2:
				near_plot = true
				break
		if not near_plot:
			return iv.surface_point(p)
	return null


func _spawn_point(id: String) -> Variant:
	var isls := _islands()
	if isls.is_empty():
		return null
	var iv = isls[_rng.randi() % isls.size()]
	match id:
		"leaves":
			var mature := GameState.plants.filter(func(p): return p.mature)
			if mature.is_empty():
				return null
			var pv = world.plant_views.get(int(mature[_rng.randi() % mature.size()].id))
			if pv == null:
				return null
			var off := Vector3(_rng.randf_range(-1.0, 1.0), 0, _rng.randf_range(-1.0, 1.0)).normalized() * 1.1
			return _ground(pv.global_position + off)
		"minerals":
			if iv.crystals.is_empty():
				return null
			var c: Node3D = iv.crystals[_rng.randi() % iv.crystals.size()]
			var dir: Vector3 = iv.global_position - c.global_position
			dir.y = 0
			return _ground(c.global_position + dir.normalized() * 1.6 + Vector3(_rng.randf_range(-0.6, 0.6), 0, _rng.randf_range(-0.6, 0.6)))
		"flowers":
			if GameState.vitality < 0.3:
				return null
			return _surface(iv)
		"fruit":
			var trees := GameState.plants.filter(func(p): return p.mature and p.species == "aurora")
			if trees.is_empty():
				return null
			var tv = world.plant_views.get(int(trees[_rng.randi() % trees.size()].id))
			if tv == null:
				return null
			return _ground(tv.global_position + Vector3(_rng.randf_range(-1.6, 1.6), 0, _rng.randf_range(-1.6, 1.6)))
		"algae":
			var ponds := isls.filter(func(i): return i.def.pond_radius > 0.0)
			if ponds.is_empty():
				return null
			var pi = ponds[_rng.randi() % ponds.size()]
			var a := _rng.randf() * TAU
			return pi.surface_point(pi.def.pond_offset + Vector2(cos(a), sin(a)) * pi.def.pond_radius * 1.12)
		"mushroom":
			if GameState.daylight() > 0.45:
				return null
			return _surface(iv)
		"tech_fragment":
			if world.structure_views.is_empty() or _rng.randf() > 0.5:
				return null
			var svs: Array = world.structure_views.values()
			var sv: Node3D = svs[_rng.randi() % svs.size()]
			return _ground(sv.global_position + Vector3(_rng.randf_range(-2.2, 2.2), 0, _rng.randf_range(-2.2, 2.2)))
		"creature_egg":
			if GameState.fauna.get("butterfly", 0.0) < 8.0:
				return null
			var nests: Array = world.structure_views.values().filter(func(s): return s.def.model == &"nest")
			if nests.is_empty():
				return null
			return _ground(nests[0].global_position + Vector3(1.4, 0, 0.4))
	return _surface(iv)


## Proyecta un punto sobre el terreno de la isla más cercana.
func _ground(p: Vector3) -> Variant:
	var iv = world.island_at(p)
	if iv == null:
		return null
	var local: Vector3 = iv.to_local(p)
	return iv.to_global(Vector3(local.x, iv.layout.height_at(local.x, local.z), local.z))


## La Reliquia natural (mítica) se oculta una vez por ciclo tras los cristales de la Isla Cristalina.
func _relic_check() -> void:
	if GameState.stats.get("relic_spawned", 0.0) > 0.0 or not GameState.is_island_unlocked(&"crystal"):
		return
	var iv = world.islands.get("crystal")
	if iv == null or iv.crystals.is_empty():
		return
	GameState.stats["relic_spawned"] = 1.0
	var c: Node3D = iv.crystals[0]
	var out: Vector3 = c.global_position - iv.global_position
	out.y = 0
	var pos = _ground(c.global_position - out.normalized() * 1.8)
	if pos != null:
		spawn("natural_relic", pos)


func spawn(id: String, pos: Vector3) -> Node3D:
	var d := DB.item(StringName(id))
	if d == null:
		return null
	var p := Pickup.new()
	p.item_id = id
	p.def = d
	p.spawner = self
	add_child(p)
	p.global_position = pos + Vector3(0, 0.05, 0)
	p.build()
	items.append(p)
	return p


func collect(p: Node3D) -> void:
	if not is_instance_valid(p) or p.taken:
		return
	var got := Inventory.add(p.item_id, 1)
	if got <= 0:
		GameState.notify.emit("Inventario lleno", "warn")
		Audio.play("error")
		return
	p.taken = true
	GameState.add_stat("items_collected")
	var r: int = p.def.rarity
	Audio.play("seed" if r < 3 else "levelup", 1.0 + 0.05 * r, -2.0)
	GameState.notify.emit("+1 %s  (%s)" % [p.def.display_name, Inventory.rarity_name(r)], "good" if r >= 2 else "info")
	_remove(p)


func _remove(p: Node3D) -> void:
	items.erase(p)
	if is_instance_valid(p):
		p.vanish()


# ======================================================================================

class Pickup extends Node3D:
	var item_id := ""
	var def: ItemDef
	var spawner: Node
	var taken := false
	var _model: Node3D
	var _ring: MeshInstance3D
	var _t := 0.0

	func build() -> void:
		var area := StaticBody3D.new()
		area.collision_layer = 2
		area.collision_mask = 0
		var cs := CollisionShape3D.new()
		var sh := SphereShape3D.new()
		sh.radius = 0.45
		cs.shape = sh
		cs.position = Vector3(0, 0.35, 0)
		area.add_child(cs)
		add_child(area)
		_model = ItemVisuals.make(def)
		add_child(_model)
		AssetLib.set_lod(_model, 60.0, false)
		var col := Inventory.rarity_color(def.rarity)
		_ring = ProcMesh.add(self, ProcMesh.torus(0.42, 0.47, 32), ProcMesh.neon(col, 2.0 + def.rarity), Vector3(0, 0.03, 0), Vector3.ONE, Vector3.ZERO, false)
		if def.rarity >= 3:
			# Haz de luz visible a distancia para objetos épicos o mejores.
			ProcMesh.add(self, ProcMesh.cylinder(0.04, 0.12, 6.0, 10), ProcMesh.glass(Color(col, 0.08), 1.5, 0.0, 1.0), Vector3(0, 3.0, 0), Vector3.ONE, Vector3.ZERO, false)
			var light := OmniLight3D.new()
			light.light_color = col
			light.omni_range = 3.0
			light.light_energy = 1.2
			light.position = Vector3(0, 0.6, 0)
			add_child(light)
		_t = randf() * 5.0
		scale = Vector3.ONE * 0.01
		create_tween().tween_property(self, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func _process(delta: float) -> void:
		_t += delta
		if _model:
			_model.position.y = 0.12 + 0.05 * sin(_t * 2.0)
			_model.rotation.y += delta * 0.6
		_ring.scale = Vector3.ONE * (1.0 + 0.08 * sin(_t * 3.0))

	func get_prompt() -> String:
		return "[E] Recoger %s  ·  %s" % [def.display_name, Inventory.rarity_name(def.rarity)]

	func interact(_player: Node, _hit: Vector3) -> void:
		spawner.collect(self)

	func vanish() -> void:
		var tw := create_tween()
		tw.tween_property(self, "position:y", position.y + 1.2, 0.35).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(self, "scale", Vector3.ONE * 0.01, 0.35)
		tw.tween_callback(queue_free)
