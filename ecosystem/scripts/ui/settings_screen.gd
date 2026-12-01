extends Control
## Ajustes: General, Gráficos, Audio, Controles y Accesibilidad. Los cambios se editan en
## una copia y se aplican con "Aplicar cambios" (como en el concepto de interfaz).

signal closed

const TABS := [["general", "GENERAL"], ["graphics", "GRÁFICOS"], ["audio", "AUDIO"], ["controls", "CONTROLES"], ["access", "ACCESIBILIDAD"]]

var world: Node
var pending := {}
var current := "general"
var _grid: GridContainer
var _tab_buttons := {}
var _waiting_action := ""
var _waiting_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	pending = SaveManager.settings.duplicate(true)
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.04, 0.03, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var win := Aero.panel(Color(0.01, 0.09, 0.07, 0.9), 22)
	win.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	win.offset_left = 90
	win.offset_right = -90
	win.offset_top = 50
	win.offset_bottom = -50
	add_child(win)
	var col := Aero.vbox(12)
	win.add_child(Aero.margin(col, 10))
	var header := Aero.hbox(14)
	header.add_child(LogoMark.new(48))
	var t := Aero.label("ECOSYSTEM", 28, Color(0.9, 1.0, 0.96), true)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(t)
	header.add_child(Aero.spacer())
	var group := ButtonGroup.new()
	for tab in TABS:
		var b := Aero.button(tab[1])
		b.toggle_mode = true
		b.button_group = group
		var id: String = tab[0]
		b.pressed.connect(func(): _open(id))
		header.add_child(b)
		_tab_buttons[id] = b
	col.add_child(header)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 16)
	_grid.add_theme_constant_override("v_separation", 16)
	scroll.add_child(_grid)
	var footer := Aero.hbox(12)
	footer.add_child(Aero.button("<  VOLVER", _close, 170))
	footer.add_child(Aero.spacer())
	footer.add_child(Aero.button("Restaurar valores", func():
		pending = SaveManager.settings.duplicate(true)
		_open(current), 200))
	footer.add_child(Aero.primary(Aero.button("✓  APLICAR CAMBIOS", _apply, 240)))
	col.add_child(footer)
	_tab_buttons["general"].button_pressed = true
	_open("general")


func _close() -> void:
	closed.emit()
	queue_free()


func _apply() -> void:
	var grass_changed: bool = not is_equal_approx(float(pending.grass_density), float(SaveManager.settings.grass_density))
	for k in pending:
		SaveManager.settings[k] = pending[k]
	if pending.get("bindings", {}).is_empty():
		InputSetup.reset_defaults()
	SaveManager.save_settings()
	Aero.apply_colorblind(int(pending.colorblind))
	if grass_changed and world:
		world.rebuild_from_state()
	GameState.notify.emit("Ajustes aplicados", "good")
	Audio.play("buy")


# --------------------------------------------------------------------------------------

func _open(tab: String) -> void:
	current = tab
	if _tab_buttons.has(tab):
		_tab_buttons[tab].set_pressed_no_signal(true)
	for c in _grid.get_children():
		c.free()
	match tab:
		"general":
			_build_general()
		"graphics":
			_build_graphics()
		"audio":
			_build_audio()
		"controls":
			_build_controls()
		"access":
			_build_access()


func _card(title: String) -> VBoxContainer:
	var p := Aero.panel(Color(0.02, 0.15, 0.12, 0.7), 16)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_FILL
	var v := Aero.vbox(10)
	p.add_child(Aero.margin(v, 6))
	v.add_child(Aero.label(title, 16, Aero.ACCENT, true))
	_grid.add_child(p)
	return v


func _row(card: VBoxContainer, text: String, ctrl: Control) -> void:
	var r := Aero.hbox(10)
	var l := Aero.label(text, 15)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(l)
	ctrl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(ctrl)
	card.add_child(r)


func _toggle(card: VBoxContainer, text: String, key: String) -> void:
	var t := ToggleSwitch.new()
	t.button_pressed = bool(pending[key])
	t.toggled.connect(func(on): pending[key] = on)
	_row(card, text, t)


func _stepper(card: VBoxContainer, text: String, key: String, values: Array, names: Array, on_change: Callable = Callable()) -> Stepper:
	var idx := maxi(values.find(pending[key]), 0)
	var s := Stepper.new(names, idx)
	s.value_changed.connect(func(i):
		pending[key] = values[i]
		if on_change.is_valid():
			on_change.call())
	_row(card, text, s)
	return s


func _slider(card: VBoxContainer, text: String, key: String, mn: float, mx: float, step: float, fmt: Callable) -> void:
	var box := Aero.hbox(8)
	var s := HSlider.new()
	s.min_value = mn
	s.max_value = mx
	s.step = step
	s.value = float(pending[key])
	s.custom_minimum_size.x = 200
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var v := Aero.label(fmt.call(s.value), 15, Aero.TEXT, true)
	v.custom_minimum_size.x = 56
	s.value_changed.connect(func(val):
		pending[key] = val
		v.text = fmt.call(val))
	box.add_child(s)
	box.add_child(v)
	_row(card, text, box)


func _custom_quality() -> void:
	pending["quality"] = 4


# --------------------------------------------------------------------------------------

func _build_general() -> void:
	var c := _card("PARTIDA")
	_stepper(c, "Dificultad", "difficulty", [0, 1, 2], ["Relajada", "Normal", "Desafiante"])
	_toggle(c, "Guardado automático", "autosave_enabled")
	_stepper(c, "Intervalo de autoguardado", "autosave_seconds", [15, 30, 60, 120], ["15 s", "30 s", "60 s", "2 min"])
	var note := Aero.label("Dificultad: cambia cuánta agua y luz consumen las plantas (x0,75 · x1 · x1,3).", 13, Aero.TEXT_DIM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.add_child(note)
	var o := _card("PROGRESO OFFLINE")
	_toggle(o, "Progreso offline", "offline_enabled")
	_stepper(o, "Tiempo máximo", "offline_hours", [1, 2, 4, 8, 12, 24], ["1 hora", "2 horas", "4 horas", "8 horas", "12 horas", "24 horas"])
	o.add_child(Aero.label("Eficiencia actual: %s" % NumFmt.pct(GameState.offline_efficiency()), 13, Aero.TEXT_DIM))
	var i := _card("IDIOMA")
	i.add_child(Aero.label("Español (único idioma disponible por ahora)", 15, Aero.TEXT_DIM))


func _build_graphics() -> void:
	var q := _card("CALIDAD")
	_stepper(q, "Perfil", "quality", [0, 1, 2, 3, 4], ["Baja", "Media", "Alta", "Ultra", "Personalizado"], func():
		if int(pending.quality) < 4:
			for k in SaveManager.QUALITY_PRESETS[int(pending.quality)]:
				pending[k] = SaveManager.QUALITY_PRESETS[int(pending.quality)][k]
			_open("graphics"))
	_stepper(q, "Antialiasing", "antialiasing", [0, 1, 2, 3], ["Desactivado", "FXAA", "MSAA 2x", "TAA + MSAA 4x"], _custom_quality)
	_stepper(q, "Sombras", "shadow_quality", [0, 1, 2, 3], ["Desactivadas", "Bajas", "Altas", "Ultra"], _custom_quality)
	_stepper(q, "Iluminación global", "gi", [0, 1, 2], ["Desactivada", "SSIL", "SDFGI + SSIL"], _custom_quality)
	var r := _card("EFECTOS")
	_toggle(r, "Reflejos en pantalla (SSR)", "reflections")
	_toggle(r, "Niebla volumétrica", "volumetric_fog")
	_slider(r, "Densidad de vegetación", "grass_density", 0.2, 1.5, 0.1, func(v): return "x%.1f" % v)
	_slider(r, "Campo de visión", "fov", 60.0, 100.0, 1.0, func(v): return "%d°" % int(v))
	var d := _card("PANTALLA")
	var res_names := SaveManager.RESOLUTIONS.map(func(v): return "%d × %d" % [v.x, v.y])
	_stepper(d, "Resolución", "resolution", range(SaveManager.RESOLUTIONS.size()), res_names)
	_toggle(d, "Pantalla completa", "fullscreen")
	_toggle(d, "Sincronización vertical (V-Sync)", "vsync")
	_stepper(d, "Límite de FPS", "fps_limit", [0, 30, 60, 120, 144], ["Sin límite", "30", "60", "120", "144"])
	_toggle(d, "Mostrar FPS", "show_fps")


func _build_audio() -> void:
	var a := _card("VOLUMEN")
	var pct := func(v): return NumFmt.pct(v)
	_slider(a, "Volumen general", "master_volume", 0.0, 1.0, 0.01, pct)
	_slider(a, "Música", "music_volume", 0.0, 1.0, 0.01, pct)
	_slider(a, "Efectos", "sfx_volume", 0.0, 1.0, 0.01, pct)
	_slider(a, "Ambiente (viento, campanas)", "ambience_volume", 0.0, 1.0, 0.01, pct)


func _build_controls() -> void:
	var m := _card("RATÓN")
	_slider(m, "Sensibilidad del ratón", "mouse_sensitivity", 0.0005, 0.006, 0.0001, func(v): return "%d" % int(v * 10000))
	_toggle(m, "Invertir cámara", "invert_y")
	var k := _card("ASIGNACIÓN DE TECLAS")
	if not pending.has("bindings") or typeof(pending.bindings) != TYPE_DICTIONARY:
		pending["bindings"] = {}
	for action in InputSetup.REBINDABLE:
		var b := Aero.button(_key_label(action), Callable(), 120)
		var act: String = action
		b.pressed.connect(func():
			_waiting_action = act
			_waiting_button = b
			b.text = "Pulsa una tecla…")
		_row(k, InputSetup.REBINDABLE[action], b)
	k.add_child(Aero.button("Restaurar teclas por defecto", func():
		pending["bindings"] = {}
		_open("controls")))


func _key_label(action: String) -> String:
	var bind: Dictionary = pending.get("bindings", {})
	if bind.has(action):
		return OS.get_keycode_string(int(bind[action]))
	if SaveManager.settings.get("bindings", {}).is_empty() or not SaveManager.settings.bindings.has(action):
		var keys: Array = InputSetup.KEYS.get(action, [])
		return OS.get_keycode_string(keys[0]) if keys.size() > 0 else "—"
	return InputSetup.key_name(action)


func _input(event: InputEvent) -> void:
	if _waiting_action == "" or not (event is InputEventKey) or not event.pressed:
		return
	get_viewport().set_input_as_handled()
	if event.physical_keycode != KEY_ESCAPE:
		pending.bindings[_waiting_action] = int(event.physical_keycode)
	_waiting_button.text = _key_label(_waiting_action)
	_waiting_action = ""


func _build_access() -> void:
	var a := _card("INTERFAZ")
	_stepper(a, "Tamaño de la interfaz", "ui_scale", [0.8, 0.9, 1.0, 1.15, 1.3], ["80 %", "90 %", "100 %", "115 %", "130 %"])
	_stepper(a, "Modo daltónico", "colorblind", [0, 1, 2, 3], ["Desactivado", "Deuteranopía", "Protanopía", "Tritanopía"])
	var v := _card("EFECTOS VISUALES")
	_slider(v, "Intensidad de efectos", "effects_intensity", 0.0, 1.0, 0.05, func(x): return NumFmt.pct(x))
	var note := Aero.label("Reduce el brillo (glow), las partículas ambientales y los destellos.", 13, Aero.TEXT_DIM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(note)
