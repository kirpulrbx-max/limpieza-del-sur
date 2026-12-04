class_name InputSetup
extends RefCounted
## Registra las acciones de entrada por código (teclas físicas: funciona en QWERTY y AZERTY).

const KEYS := {
	"move_forward": [KEY_W, KEY_UP],
	"move_back": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"jump": [KEY_SPACE],
	"sprint": [KEY_SHIFT],
	"interact": [KEY_E],
	"remove": [KEY_X],
	"build_mode": [KEY_B],
	"rotate": [KEY_R],
	"menu": [KEY_TAB],
	"map": [KEY_M],
	"pause": [KEY_ESCAPE],
	"next_species": [KEY_Q],
	"quicksave": [KEY_F5],
	"quickload": [KEY_F9],
	"toggle_hud": [KEY_F1],
	"use_item": [KEY_F],
	"inventory": [KEY_I],
	"slot_1": [KEY_1], "slot_2": [KEY_2], "slot_3": [KEY_3], "slot_4": [KEY_4], "slot_5": [KEY_5], "slot_6": [KEY_6],
}


static func ensure_actions() -> void:
	for action in KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k in KEYS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	if not InputMap.has_action("primary"):
		InputMap.add_action("primary")
	InputMap.action_add_event("primary", click)
	var rclick := InputEventMouseButton.new()
	rclick.button_index = MOUSE_BUTTON_RIGHT
	if not InputMap.has_action("secondary"):
		InputMap.add_action("secondary")
	InputMap.action_add_event("secondary", rclick)


## Acciones que el jugador puede reasignar desde Ajustes > Controles.
const REBINDABLE := {
	"move_forward": "Avanzar", "move_back": "Retroceder", "move_left": "Izquierda", "move_right": "Derecha",
	"jump": "Saltar", "sprint": "Correr", "interact": "Interactuar", "use_item": "Usar objeto",
	"remove": "Arrancar / desmantelar", "build_mode": "Construir", "next_species": "Cambiar semilla",
	"menu": "Menú", "map": "Mapa", "inventory": "Inventario",
}


## Aplica las teclas personalizadas guardadas ({acción: physical_keycode}).
static func apply_bindings(bindings: Dictionary) -> void:
	for action in bindings:
		if not InputMap.has_action(action):
			continue
		InputMap.action_erase_events(action)
		var ev := InputEventKey.new()
		ev.physical_keycode = int(bindings[action])
		InputMap.action_add_event(action, ev)


static func key_name(action: String) -> String:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			return OS.get_keycode_string((ev as InputEventKey).physical_keycode)
	return "—"


## Restaura las teclas por defecto de todas las acciones reasignables.
static func reset_defaults() -> void:
	for action in KEYS:
		if not InputMap.has_action(action):
			continue
		InputMap.action_erase_events(action)
		for k in KEYS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
