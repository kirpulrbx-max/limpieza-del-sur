extends Node
## InventoryManager + CraftingManager: cuadrícula de objetos apilables, barra de acceso
## rápido (1-6), uso de objetos sobre el mundo y cola de fabricación.

signal changed
signal item_added(id: String, amount: int)
signal crafted(id: String, amount: int)
## Objetos que no cupieron y deben soltarse en el mundo (junto al jugador).
signal overflow(id: String, amount: int)

const BASE_SLOTS := 24
const HOTBAR_SIZE := 6
const RARITY_NAMES := ["Común", "Poco común", "Raro", "Épico", "Legendario", "Mítico"]
const RARITY_COLORS := [Color(0.85, 0.9, 0.92), Color(0.45, 1.0, 0.5), Color(0.35, 0.7, 1.0),
	Color(0.75, 0.45, 1.0), Color(1.0, 0.72, 0.2), Color(1.0, 0.4, 0.75)]

var slots: Array = []
var hotbar: Array = []
var selected := 0
var queue: Array = []
var _last_full_warn := -100000


func _ready() -> void:
	reset()


func reset() -> void:
	slots = []
	for i in capacity():
		slots.append({})
	hotbar = []
	for i in HOTBAR_SIZE:
		hotbar.append("")
	queue = []
	selected = 0
	changed.emit()


func capacity() -> int:
	var lv := 0
	if has_node("/root/GameState"):
		lv = GameState.level(&"storage")
	return BASE_SLOTS + 6 * lv


func _ensure_capacity() -> void:
	while slots.size() < capacity():
		slots.append({})


static func rarity_color(r: int) -> Color:
	return RARITY_COLORS[clampi(r, 0, RARITY_COLORS.size() - 1)]


static func rarity_name(r: int) -> String:
	return RARITY_NAMES[clampi(r, 0, RARITY_NAMES.size() - 1)]


# --------------------------------------------------------------------------------------
# Contenido
# --------------------------------------------------------------------------------------

func count(id: String) -> int:
	var n := 0
	for s in slots:
		if not s.is_empty() and s.id == id:
			n += int(s.count)
	return n


## Espacio libre para un objeto (en unidades).
func space_for(id: String) -> int:
	var d := DB.item(StringName(id))
	if d == null:
		return 0
	_ensure_capacity()
	var free := 0
	for s in slots:
		if s.is_empty():
			free += d.max_stack
		elif s.id == id:
			free += d.max_stack - int(s.count)
	return free


## Añade objetos apilándolos. Devuelve cuántos se añadieron.
## Con drop_overflow, lo que no cabe se suelta en el mundo en lugar de perderse.
func add(id: String, amount: int, drop_overflow := false) -> int:
	var d := DB.item(StringName(id))
	if d == null or amount <= 0:
		return 0
	_ensure_capacity()
	var left := amount
	for s in slots:
		if left <= 0:
			break
		if not s.is_empty() and s.id == id and s.count < d.max_stack:
			var put := mini(left, d.max_stack - int(s.count))
			s.count = int(s.count) + put
			left -= put
	for i in slots.size():
		if left <= 0:
			break
		if slots[i].is_empty():
			var put := mini(left, d.max_stack)
			slots[i] = {"id": id, "count": put}
			left -= put
	var added := amount - left
	if added > 0:
		_auto_hotbar(id)
		item_added.emit(id, added)
		changed.emit()
	if left > 0:
		if drop_overflow:
			overflow.emit(id, left)
		warn_full("%s: no cabe%s" % [d.display_name, " — cayó al suelo" if drop_overflow else ""])
	return added


## Aviso de inventario lleno limitado a uno cada pocos segundos (evita repeticiones).
func warn_full(detail := "") -> void:
	var now := Time.get_ticks_msec()
	if now - _last_full_warn < 4000:
		return
	_last_full_warn = now
	if has_node("/root/GameState"):
		GameState.notify.emit("Inventario lleno" + ("" if detail == "" else "  ·  " + detail), "warn")


func is_full_for(id: String) -> bool:
	return space_for(id) <= 0


func remove(id: String, amount: int) -> bool:
	if count(id) < amount:
		return false
	var left := amount
	for i in range(slots.size() - 1, -1, -1):
		var s: Dictionary = slots[i]
		if left <= 0:
			break
		if not s.is_empty() and s.id == id:
			var take := mini(left, int(s.count))
			s.count = int(s.count) - take
			left -= take
			if s.count <= 0:
				slots[i] = {}
	changed.emit()
	return true


## Mueve o intercambia dos casillas de la cuadrícula (arrastrar y soltar).
func move(from: int, to: int) -> void:
	if from == to or from < 0 or to < 0 or from >= slots.size() or to >= slots.size():
		return
	var a: Dictionary = slots[from]
	var b: Dictionary = slots[to]
	if not a.is_empty() and not b.is_empty() and a.id == b.id:
		var d := DB.item(StringName(a.id))
		var put := mini(int(a.count), d.max_stack - int(b.count))
		b.count = int(b.count) + put
		a.count = int(a.count) - put
		if a.count <= 0:
			slots[from] = {}
	else:
		slots[from] = b
		slots[to] = a
	changed.emit()


func set_hotbar(index: int, id: String) -> void:
	if index < 0 or index >= HOTBAR_SIZE:
		return
	for i in HOTBAR_SIZE:
		if hotbar[i] == id:
			hotbar[i] = ""
	hotbar[index] = id
	changed.emit()


func _auto_hotbar(id: String) -> void:
	var d := DB.item(StringName(id))
	if d == null or d.use_effect == &"" or hotbar.has(id):
		return
	for i in HOTBAR_SIZE:
		if hotbar[i] == "":
			hotbar[i] = id
			return


func selected_item() -> String:
	return hotbar[selected]


# --------------------------------------------------------------------------------------
# Uso de objetos
# --------------------------------------------------------------------------------------

## Comprueba si un objeto se puede usar sobre el objetivo (nodo mirado o null).
func use_check(id: String, target: Node) -> String:
	var d := DB.item(StringName(id))
	if d == null or id == "":
		return "Ranura vacía"
	if count(id) <= 0:
		return "No tienes %s" % d.display_name
	match d.use_effect:
		&"":
			return "%s es un material: úsalo para fabricar o construir" % d.display_name
		&"plant_growth":
			var p := _target_plant(target)
			if p.is_empty():
				return "Mira una planta para usar %s" % d.display_name
		&"plant_bloom":
			var p2 := _target_plant(target)
			if p2.is_empty() or not p2.mature:
				return "Mira una planta madura para usar %s" % d.display_name
			if p2.bloom >= 1.0:
				return "Esa planta ya tiene la floración lista"
		&"structure_boost":
			if _target_structure(target).is_empty():
				return "Mira una estructura para usar %s" % d.display_name
		&"hatch":
			if not GameState.has_tech(&"fauna"):
				return "Necesitas investigar Fauna: mariposas"
	return ""


func use(id: String, target: Node) -> bool:
	var err := use_check(id, target)
	if err != "":
		GameState.notify.emit(err, "warn")
		return false
	var d := DB.item(StringName(id))
	match d.use_effect:
		&"plant_growth":
			var p := _target_plant(target)
			if not p.watered:
				p.watered = true
			p.growth = minf(1.0, float(p.growth) + d.effect_value)
			p.health = 1.0
			if p.growth >= 1.0 and not p.mature:
				p.mature = true
				GameState.on_plant_matured(p)
		&"plant_bloom":
			_target_plant(target).bloom = 1.0
		&"give_light":
			GameState.add_res("light", d.effect_value)
		&"give_oxygen":
			GameState.add_res("oxygen", d.effect_value)
		&"give_essence":
			GameState.add_res("essence", d.effect_value * maxf(1.0, GameState.gross.get("essence", 0.0)))
		&"structure_boost":
			var s := _target_structure(target)
			s["boost"] = float(s.get("boost", 0.0)) + d.effect_value
		&"perm_essence":
			GameState.lifetime["perm_essence"] = GameState.lifetime.get("perm_essence", 0.0) + d.effect_value
		&"perm_biodiv":
			GameState.lifetime["perm_biodiv"] = GameState.lifetime.get("perm_biodiv", 0.0) + d.effect_value
		&"hatch":
			GameState.fauna["butterfly"] = GameState.fauna.get("butterfly", 0.0) + d.effect_value
			GameState.fauna_changed.emit()
	remove(id, 1)
	GameState.add_stat("items_used")
	GameState.notify.emit("Usado: %s" % d.display_name, "good")
	GameState.resources_changed.emit()
	return true


func _target_plant(target: Node) -> Dictionary:
	if target and "pid" in target:
		return GameState.find_plant(int(target.pid))
	return {}


func _target_structure(target: Node) -> Dictionary:
	if target and "sid" in target and int(target.sid) > 0:
		for s in GameState.structures:
			if int(s.id) == int(target.sid):
				return s
	return {}


# --------------------------------------------------------------------------------------
# Fabricación
# --------------------------------------------------------------------------------------

func recipe_cost(r: RecipeDef) -> Dictionary:
	var c := r.ingredients.duplicate()
	if r.energy > 0.0:
		c["light"] = c.get("light", 0.0) + r.energy
	return c


func craft_check(rid: StringName) -> String:
	var r := DB.recipe(rid)
	if r == null:
		return "Receta desconocida"
	if not GameState.has_tech(r.unlock_tech):
		return "Requiere: " + DB.tech(r.unlock_tech).display_name
	if GameState.eco_level < r.min_level:
		return "Requiere nivel de ecosistema %d" % r.min_level
	if queue.size() >= 5:
		return "Cola de fabricación llena (5)"
	if space_for(String(r.result)) < r.result_amount:
		return "Inventario lleno"
	if not GameState.can_afford(recipe_cost(r)):
		return "Necesitas " + Economy.cost_text(recipe_cost(r))
	return ""


func craft(rid: StringName) -> bool:
	if craft_check(rid) != "":
		return false
	var r := DB.recipe(rid)
	GameState.pay(recipe_cost(r))
	queue.append({"recipe": String(rid), "remaining": r.time})
	changed.emit()
	return true


## Avanza la cola de fabricación (también durante el progreso offline).
func tick(dt: float) -> void:
	if queue.is_empty():
		return
	var job: Dictionary = queue[0]
	job.remaining = maxf(0.0, float(job.remaining) - dt)
	if job.remaining <= 0.0:
		var r := DB.recipe(StringName(job.recipe))
		if r and space_for(String(r.result)) < r.result_amount:
			# El resultado espera en la máquina hasta que haya sitio: no se pierde.
			if not job.get("waiting", false):
				job["waiting"] = true
				changed.emit()
			warn_full("%s espera en la cola de fabricación" % DB.item(r.result).display_name)
			return
		queue.pop_front()
		if r:
			add(String(r.result), r.result_amount, true)
			GameState.add_stat("items_crafted", r.result_amount)
			crafted.emit(String(r.result), r.result_amount)
			GameState.notify.emit("Fabricado: %d × %s" % [r.result_amount, DB.item(r.result).display_name], "good")
		changed.emit()


func job_progress() -> float:
	if queue.is_empty():
		return 0.0
	var r := DB.recipe(StringName(queue[0].recipe))
	return clampf(1.0 - float(queue[0].remaining) / maxf(r.time, 0.01), 0.0, 1.0)


# --------------------------------------------------------------------------------------
# Guardado
# --------------------------------------------------------------------------------------

func serialize() -> Dictionary:
	return {"slots": slots, "hotbar": hotbar, "selected": selected, "queue": queue}


func deserialize(d: Dictionary) -> void:
	reset()
	var src: Array = d.get("slots", [])
	for i in src.size():
		if i >= slots.size():
			slots.append({})
		var s: Dictionary = src[i]
		if not s.is_empty() and DB.item(StringName(s.get("id", ""))) != null:
			slots[i] = {"id": String(s.id), "count": int(s.count)}
	var hb: Array = d.get("hotbar", [])
	for i in mini(hb.size(), HOTBAR_SIZE):
		hotbar[i] = String(hb[i]) if DB.item(StringName(String(hb[i]))) != null else ""
	selected = clampi(int(d.get("selected", 0)), 0, HOTBAR_SIZE - 1)
	for q in d.get("queue", []):
		if DB.recipe(StringName(q.get("recipe", ""))) != null:
			queue.append({"recipe": String(q.recipe), "remaining": float(q.remaining)})
	changed.emit()
