extends CanvasLayer
## HUD de ECOSYSTEM (estilo cristal esmeralda):
## - Arriba izquierda: nivel del ecosistema, experiencia, estado del mundo y objetivo.
## - Arriba derecha: agua, luz, oxígeno, biodiversidad y producción por segundo.
## - Centro: retícula y tarjeta contextual con el objeto mirado.
## - Abajo: anillo de energía solar, barra de acceso rápido (1-6) y modo actual.

const MENU_SCRIPT := preload("res://scripts/ui/menu.gd")
const TITLE_SCRIPT := preload("res://scripts/ui/title_screen.gd")
const SETTINGS_SCRIPT := preload("res://scripts/ui/settings_screen.gd")

var world: Node
var root: Control
var menu: Control
var title: Control
var dialog_layer: Control
var _hud_root: Control
var _level_label: Label
var _level_bar: ProgressBar
var _level_xp: Label
var _status_label: Label
var _status_dot: Control
var _clock_label: Label
var _mission_title: Label
var _mission_desc: Label
var _mission_bar: ProgressBar
var _mission_value: Label
var _mission_reward: Label
var _res_rows := {}
var _extra_label: Label
var _essence_label: Label
var _essence_rate: Label
var _warnings: VBoxContainer
var _card: PanelContainer
var _card_key: Label
var _card_text: Label
var _remove_bar: ProgressBar
var _mode_label: Label
var _mode_cost: Label
var _slots: Array = []
var _energy: Control
var _toasts: VBoxContainer
var _fps: Label
var _crosshair: Control
var _refresh := 0.0
var _mission_shown: StringName = &""
var _pulse_t := 0.0


func _ready() -> void:
	layer = 10
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = Aero.theme()
	add_child(root)
	_hud_root = Control.new()
	_hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_hud_root)
	Aero.apply_colorblind(int(SaveManager.settings.get("colorblind", 0)))
	_build_level_panel()
	_build_resource_panel()
	_build_center()
	_build_bottom()
	_build_toasts()
	menu = Control.new()
	menu.set_script(MENU_SCRIPT)
	menu.hud = self
	root.add_child(menu)
	menu.visible = false
	dialog_layer = Control.new()
	dialog_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dialog_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dialog_layer)
	GameState.notify.connect(toast)
	GameState.mission_completed.connect(func(_m): _pulse(_mission_title))
	SaveManager.offline_report.connect(_on_offline_report)
	GameState.level_up.connect(func(l): _show_banner("Nivel %d del ecosistema" % l))
	Inventory.changed.connect(_refresh_hotbar)
	if has_node("/root/Icons"):
		Icons.icon_ready.connect(func(_id): _refresh_hotbar())
	_refresh_hotbar()


func is_blocking() -> bool:
	if menu.visible or (title != null and title.visible) or dialog_layer.get_child_count() > 0:
		return true
	for c in root.get_children():
		if c.get_script() == SETTINGS_SCRIPT:
			return true
	return false


func _process(delta: float) -> void:
	_update_mouse()
	_pulse_t += delta
	_refresh -= delta
	if _refresh <= 0.0:
		_refresh = 0.1
		_update_values()
	var p = world.player if world else null
	_hud_root.visible = GameState.running and not SaveManager.settings.get("hide_hud", false)
	if p and _hud_root.visible:
		_update_context(p)
	_fps.visible = SaveManager.settings.get("show_fps", false)
	if _fps.visible:
		_fps.text = "%d FPS" % Engine.get_frames_per_second()


func _unhandled_input(event: InputEvent) -> void:
	if not GameState.running or dialog_layer.get_child_count() > 0:
		return
	if event.is_action_pressed("menu"):
		toggle_menu("")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("inventory"):
		toggle_menu("inventory")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("map"):
		toggle_menu("map")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause"):
		if menu.visible:
			menu.visible = false
		elif world.player.build_mode:
			world.player.exit_build()
		else:
			open_menu("system")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("quicksave"):
		SaveManager.save_game()
	elif event.is_action_pressed("quickload"):
		if SaveManager.load_game(false):
			toast("Partida cargada", "info")
	elif event.is_action_pressed("toggle_hud"):
		SaveManager.settings["hide_hud"] = not SaveManager.settings.get("hide_hud", false)


func toggle_menu(tab: String) -> void:
	if menu.visible and (tab == "" or menu.current_tab == tab):
		menu.visible = false
	else:
		open_menu(tab)


func open_menu(tab: String) -> void:
	menu.visible = true
	menu.open(tab if tab != "" else menu.current_tab)
	Audio.play("click")


func open_settings() -> void:
	var s := Control.new()
	s.set_script(SETTINGS_SCRIPT)
	s.world = world
	root.add_child(s)


func _update_mouse() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var want := Input.MOUSE_MODE_VISIBLE if (is_blocking() or not GameState.running) else Input.MOUSE_MODE_CAPTURED
	if Input.mouse_mode != want:
		Input.mouse_mode = want


# ======================================================================================
# Construcción
# ======================================================================================

func _anchor(c: Control, l: float, t: float, r: float, b: float) -> void:
	c.anchor_left = l
	c.anchor_top = t
	c.anchor_right = r
	c.anchor_bottom = b


func _build_level_panel() -> void:
	var box := Aero.vbox(10)
	box.position = Vector2(18, 16)
	_hud_root.add_child(box)
	var p := Aero.panel(Aero.PANEL, 20)
	var row := Aero.hbox(12)
	p.add_child(row)
	row.add_child(LogoMark.new(58))
	var col := Aero.vbox(3)
	col.custom_minimum_size.x = 230
	var top := Aero.hbox(6)
	_level_label = Aero.label("Ecosistema · Nivel 1", 18, Aero.TEXT, true)
	top.add_child(_level_label)
	top.add_child(Aero.spacer())
	_clock_label = Aero.label("", 13, Aero.TEXT_DIM)
	top.add_child(_clock_label)
	col.add_child(top)
	_level_bar = Aero.bar(Color(0.4, 1.0, 0.5), 10)
	col.add_child(_level_bar)
	_level_xp = Aero.label("", 12, Aero.TEXT_DIM)
	col.add_child(_level_xp)
	row.add_child(col)
	box.add_child(p)
	var status := Aero.panel(Color(0.01, 0.1, 0.08, 0.66), 14)
	var srow := Aero.hbox(8)
	_status_dot = Control.new()
	_status_dot.custom_minimum_size = Vector2(14, 14)
	_status_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_status_dot.draw.connect(func():
		var c := _status_color()
		_status_dot.draw_circle(Vector2(7, 7), 7, Color(c, 0.3 + 0.2 * sin(_pulse_t * 3.0)))
		_status_dot.draw_circle(Vector2(7, 7), 4.5, c))
	srow.add_child(_status_dot)
	_status_label = Aero.label("", 14, Aero.TEXT, true)
	srow.add_child(_status_label)
	status.add_child(srow)
	var sw := HBoxContainer.new()
	sw.add_child(status)
	box.add_child(sw)
	var m := Aero.panel(Color(0.01, 0.11, 0.09, 0.66), 16)
	m.custom_minimum_size = Vector2(320, 0)
	var mc := Aero.vbox(3)
	m.add_child(mc)
	mc.add_child(Aero.label("OBJETIVO", 11, Aero.ACCENT, true))
	_mission_title = Aero.label("", 16, Aero.TEXT, true)
	mc.add_child(_mission_title)
	_mission_desc = Aero.label("", 13, Aero.TEXT_DIM)
	_mission_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mission_desc.custom_minimum_size.x = 300
	mc.add_child(_mission_desc)
	var mr := Aero.hbox(8)
	_mission_bar = Aero.bar(Aero.CYAN, 8)
	_mission_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mission_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mr.add_child(_mission_bar)
	_mission_value = Aero.label("", 12, Aero.TEXT_DIM)
	mr.add_child(_mission_value)
	mc.add_child(mr)
	_mission_reward = Aero.label("", 12, Aero.LIME)
	mc.add_child(_mission_reward)
	var mw := HBoxContainer.new()
	mw.add_child(m)
	box.add_child(mw)


func _build_resource_panel() -> void:
	var p := Aero.panel(Aero.PANEL, 20)
	_anchor(p, 1, 0, 1, 0)
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	p.offset_left = -290
	p.offset_right = -18
	p.offset_top = 16
	_hud_root.add_child(p)
	var col := Aero.vbox(6)
	p.add_child(col)
	for k in ["water", "light", "oxygen", "biodiv"]:
		var row := Aero.hbox(8)
		row.add_child(ResIcon.new(k, 24))
		var nm := Aero.label({"water": "Agua", "light": "Luz", "oxygen": "Oxígeno", "biodiv": "Biodiversidad"}[k], 15)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(nm)
		var val := Aero.label("", 15, Aero.TEXT, true)
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(val)
		col.add_child(row)
		var bar := Aero.bar(Economy.COLORS.get(k, Color.WHITE), 4)
		col.add_child(bar)
		_res_rows[k] = {"value": val, "bar": bar}
	var sep := HSeparator.new()
	sep.add_theme_stylebox_override("separator", Aero.flat(Aero.EDGE, Color(0, 0, 0, 0), 1, 0, 0))
	col.add_child(sep)
	var er := Aero.hbox(8)
	er.add_child(ResIcon.new("essence", 26))
	_essence_label = Aero.label("0", 18, Aero.TEXT, true)
	_essence_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	er.add_child(_essence_label)
	_essence_rate = Aero.label("", 16, Aero.LIME, true)
	er.add_child(_essence_rate)
	col.add_child(er)
	_extra_label = Aero.label("", 12, Aero.TEXT_DIM)
	_extra_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_extra_label.custom_minimum_size.x = 240
	col.add_child(_extra_label)
	_warnings = Aero.vbox(4)
	_anchor(_warnings, 1, 0, 1, 0)
	_warnings.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_warnings.offset_left = -290
	_warnings.offset_right = -18
	_warnings.offset_top = 290
	_hud_root.add_child(_warnings)


func _build_center() -> void:
	_crosshair = Control.new()
	_anchor(_crosshair, 0.5, 0.5, 0.5, 0.5)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crosshair.draw.connect(func():
		var c := Color(1, 1, 1, 0.9)
		_crosshair.draw_arc(Vector2.ZERO, 12.0, 0, TAU, 36, Color(1, 1, 1, 0.55), 1.3, true)
		for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			_crosshair.draw_line(d * 15.0, d * 21.0, c, 1.6, true)
		_crosshair.draw_circle(Vector2.ZERO, 1.8, c))
	_hud_root.add_child(_crosshair)
	_card = Aero.panel(Color(0.01, 0.12, 0.09, 0.78), 14)
	_anchor(_card, 0.5, 0.5, 0.5, 0.5)
	_card.offset_left = 32
	_card.offset_top = 30
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := Aero.hbox(10)
	_card.add_child(row)
	var key := PanelContainer.new()
	key.add_theme_stylebox_override("panel", Aero.flat(Color(0.95, 1.0, 0.97, 0.95), Color(1, 1, 1, 1), 6, 1, 0))
	_card_key = Aero.label("E", 15, Color(0.02, 0.15, 0.1), true)
	_card_key.add_theme_constant_override("outline_size", 0)
	_card_key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_key.custom_minimum_size = Vector2(18, 0)
	key.add_child(_card_key)
	key.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(key)
	_card_text = Aero.label("", 15, Aero.TEXT, true)
	row.add_child(_card_text)
	_hud_root.add_child(_card)
	_remove_bar = Aero.bar(Aero.BAD, 6)
	_anchor(_remove_bar, 0.5, 0.5, 0.5, 0.5)
	_remove_bar.offset_left = -70
	_remove_bar.offset_right = 70
	_remove_bar.offset_top = 26
	_remove_bar.offset_bottom = 32
	_remove_bar.visible = false
	_hud_root.add_child(_remove_bar)


func _build_bottom() -> void:
	# Anillo de energía solar (luz almacenada: también es la energía de la fabricación).
	_energy = Control.new()
	_anchor(_energy, 0, 1, 0, 1)
	_energy.offset_left = 22
	_energy.offset_top = -150
	_energy.offset_right = 142
	_energy.offset_bottom = -24
	_energy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_energy.draw.connect(_draw_energy)
	_hud_root.add_child(_energy)
	var bar := Aero.hbox(8)
	_anchor(bar, 0.5, 1, 0.5, 1)
	bar.offset_left = -246
	bar.offset_right = 246
	bar.offset_top = -100
	bar.offset_bottom = -22
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_hud_root.add_child(bar)
	for i in Inventory.HOTBAR_SIZE:
		var slot := HotbarSlot.new()
		slot.index = i
		bar.add_child(slot)
		_slots.append(slot)
	var mode := Aero.vbox(0)
	_anchor(mode, 0.5, 1, 0.5, 1)
	mode.offset_left = -360
	mode.offset_right = 360
	mode.offset_top = -152
	mode.offset_bottom = -104
	_mode_label = Aero.label("", 15, Aero.TEXT, true)
	_mode_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mode.add_child(_mode_label)
	_mode_cost = Aero.label("", 13, Aero.TEXT_DIM)
	_mode_cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mode.add_child(_mode_cost)
	_hud_root.add_child(mode)
	var hints := Aero.label("[Tab] Menú  [I] Inventario  [M] Mapa  [F] Usar objeto  [B] Construir  [F5] Guardar", 12, Aero.TEXT_DIM)
	_anchor(hints, 1, 1, 1, 1)
	hints.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hints.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hints.offset_right = -18
	hints.offset_bottom = -10
	_hud_root.add_child(hints)
	_fps = Aero.label("", 13, Aero.TEXT_DIM)
	_fps.position = Vector2(400, 6)
	_hud_root.add_child(_fps)


func _draw_energy() -> void:
	var c := Vector2(60, 58)
	var frac: float = GameState.res.get("light", 0.0) / maxf(GameState.cap("light"), 1.0)
	_energy.draw_circle(c, 50, Color(0.0, 0.08, 0.06, 0.7))
	_energy.draw_arc(c, 44, 0, TAU, 64, Color(0.3, 1.0, 0.7, 0.18), 9.0, true)
	var start := -PI * 0.5
	var col := Aero.CYAN.lerp(Color(1.0, 0.9, 0.3), 1.0 - frac)
	if frac > 0.001:
		_energy.draw_arc(c, 44, start, start + TAU * frac, 64, col, 9.0, true)
	_energy.draw_arc(c, 50, 0, TAU, 64, Aero.EDGE, 1.5, true)
	var bolt := PackedVector2Array([c + Vector2(4, -24), c + Vector2(-10, 3), c + Vector2(-1, 3), c + Vector2(-5, 22), c + Vector2(10, -4), c + Vector2(1, -4)])
	_energy.draw_colored_polygon(bolt, Color(col, 0.95))
	var font := _energy.get_theme_default_font()
	_energy.draw_string(font, c + Vector2(-40, 38), NumFmt.pct(frac), HORIZONTAL_ALIGNMENT_CENTER, 80, 14, Color(1, 1, 1))
	_energy.draw_string(font, c + Vector2(-50, 74), "Energía solar", HORIZONTAL_ALIGNMENT_CENTER, 100, 12, Aero.TEXT_DIM)


func _build_toasts() -> void:
	_toasts = Aero.vbox(6)
	_anchor(_toasts, 1, 1, 1, 1)
	_toasts.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_toasts.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_toasts.offset_right = -20
	_toasts.offset_bottom = -40
	_toasts.alignment = BoxContainer.ALIGNMENT_END
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_toasts)


# ======================================================================================
# Actualización
# ======================================================================================

func _status_color() -> Color:
	if GameState.balance < 0.6:
		return Aero.BAD
	if GameState.vitality < 0.15:
		return Color(0.75, 0.7, 0.55)
	if GameState.vitality < 0.5:
		return Aero.WARN
	return Aero.GOOD


func _status_text() -> String:
	if GameState.balance < 0.6:
		return "Desequilibrado"
	var v := GameState.vitality
	if v < 0.15:
		return "Yermo"
	if v < 0.35:
		return "Despertando"
	if v < 0.6:
		return "Creciendo"
	return "Floreciente"


func _update_values() -> void:
	_level_label.text = "Ecosistema · Nivel %d" % GameState.eco_level
	_level_bar.value = GameState.level_progress()
	var a := GameState.level_threshold(GameState.eco_level)
	var b := GameState.level_threshold(GameState.eco_level + 1)
	_level_xp.text = "%s / %s XP  ·  %s" % [NumFmt.fmt(GameState.stats.get("essence_run", 0.0) - a), NumFmt.fmt(b - a), NumFmt.pct(GameState.level_progress())]
	_status_label.text = "Estado del mundo: " + _status_text()
	_status_label.add_theme_color_override("font_color", _status_color())
	_status_dot.queue_redraw()
	var tod := GameState.time_of_day
	_clock_label.text = "%s %02d:%02d" % ["Día" if GameState.daylight() > 0.4 else "Noche", int(tod * 24.0) % 24, int(fposmod(tod * 1440.0, 60.0))]
	for k in ["water", "light", "oxygen"]:
		var amount: float = GameState.res.get(k, 0.0)
		var cap := GameState.cap(k)
		var r: float = GameState.rates.get(k, 0.0)
		_res_rows[k].value.text = "%s  %s" % [NumFmt.pct(amount / cap), _arrow(r)]
		_res_rows[k].value.tooltip_text = "%s / %s (%s)" % [NumFmt.fmt(amount), NumFmt.fmt(cap), NumFmt.rate(r)]
		_res_rows[k].bar.value = amount / cap
		_res_rows[k].value.add_theme_color_override("font_color", Aero.WARN if amount >= cap - 0.01 else (Aero.BAD if r < -0.01 and amount < cap * 0.1 else Aero.TEXT))
	_res_rows.biodiv.value.text = NumFmt.fmt(GameState.biodiversity)
	_res_rows.biodiv.bar.value = clampf(GameState.biodiversity / 60.0, 0.0, 1.0)
	_essence_label.text = NumFmt.fmt(GameState.res.essence)
	_essence_rate.text = NumFmt.rate(GameState.rates.get("essence", 0.0))
	var extras: PackedStringArray = ["Semillas %d/%d" % [int(GameState.res.seeds), int(GameState.cap("seeds"))]]
	for k in ["pollen", "pearls"]:
		if GameState.res[k] > 0.0 or GameState.gross.get(k, 0.0) > 0.0:
			extras.append("%s %s" % [Economy.NAMES[k], NumFmt.fmt(GameState.res[k])])
	extras.append("Equilibrio %s" % NumFmt.pct(GameState.balance))
	_extra_label.text = "  ·  ".join(extras)
	var m := GameState.current_mission()
	if m.id != _mission_shown:
		_mission_shown = m.id
		_mission_title.text = m.title
		_mission_desc.text = m.description
		_mission_reward.text = "Recompensa: " + Economy.cost_text(m.reward)
	var v := GameState.mission_value(m)
	_mission_bar.value = clampf(v / m.target, 0.0, 1.0)
	_mission_value.text = "%s / %s" % [NumFmt.fmt(minf(v, m.target)), NumFmt.fmt(m.target)]
	var w := GameState.warnings
	while _warnings.get_child_count() < w.size():
		var pill := Aero.panel(Color(0.4, 0.1, 0.07, 0.75), 12)
		pill.add_child(Aero.label("", 13, Color(1, 0.95, 0.9), true))
		_warnings.add_child(pill)
	for i in _warnings.get_child_count():
		var pill: Control = _warnings.get_child(i)
		pill.visible = i < w.size()
		if pill.visible:
			var lbl: Label = pill.get_child(0)
			if lbl.text != w[i]:
				lbl.text = w[i]
				var severe: bool = not w[i].contains("esperando")
				pill.add_theme_stylebox_override("panel", Aero.flat(Color(0.45, 0.12, 0.08, 0.78) if severe else Color(0.38, 0.32, 0.05, 0.72), Color(1, 0.8, 0.6, 0.45), 12))
	_energy.queue_redraw()


func _arrow(r: float) -> String:
	if r > 0.01:
		return "+"
	if r < -0.01:
		return "−"
	return " "


func _update_context(p) -> void:
	if p.build_mode:
		_card.visible = false
		var sd := DB.structure(p.build_type)
		_mode_label.text = "CONSTRUIR · %s" % sd.display_name
		_mode_cost.text = "%s  ·  %s   [Clic] colocar  [R] rotar  [Rueda] cambiar  [B] salir" % [
			Economy.cost_text(GameState.structure_cost(p.build_type)), p.build_error if p.build_error != "" else "Ubicación válida"]
		_mode_cost.add_theme_color_override("font_color", Aero.BAD if p.build_error != "" else Aero.GOOD)
	else:
		var text: String = p.prompt
		_card.visible = text != ""
		if _card.visible:
			var actionable := text.begins_with("[E]")
			_card_key.get_parent().visible = actionable
			_card_text.text = text.trim_prefix("[E] ")
			_card_text.add_theme_color_override("font_color", Aero.TEXT if not p.prompt_error else Aero.WARN)
		var d := DB.plant(GameState.selected_species)
		_mode_label.text = "Semilla: %s" % d.display_name
		_mode_cost.text = "%s   ·   [Q] cambiar especie" % Economy.cost_text(GameState.plant_full_cost(d))
		_mode_cost.add_theme_color_override("font_color", Aero.TEXT_DIM if GameState.can_afford(GameState.plant_full_cost(d)) else Aero.WARN)
	_remove_bar.visible = p.remove_progress > 0.0
	_remove_bar.value = p.remove_progress


func _refresh_hotbar() -> void:
	for s in _slots:
		s.refresh()


var _toast_by_text := {}


func toast(text: String, kind := "info") -> void:
	# Un mismo aviso no se apila: se renueva el existente y se cuenta (×N).
	var prev: Control = _toast_by_text.get(text)
	if prev != null and is_instance_valid(prev) and not prev.is_queued_for_deletion():
		var n := int(prev.get_meta("n", 1)) + 1
		prev.set_meta("n", n)
		var pl: Label = prev.get_meta("label")
		pl.text = "%s  ×%d" % [text, n]
		_restart_toast(prev, kind)
		return
	var col: Color = {"good": Color(0.04, 0.3, 0.16, 0.85), "bad": Color(0.4, 0.1, 0.07, 0.85), "warn": Color(0.35, 0.28, 0.04, 0.85)}.get(kind, Color(0.02, 0.15, 0.13, 0.85))
	var p := Aero.panel(col, 12)
	var l := Aero.label(text, 14, Aero.TEXT, true)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 320
	p.add_child(l)
	p.set_meta("label", l)
	p.modulate.a = 0.0
	_toasts.add_child(p)
	_toast_by_text[text] = p
	p.tree_exiting.connect(func(): if _toast_by_text.get(text) == p: _toast_by_text.erase(text))
	while _toasts.get_child_count() > 5:
		_toasts.get_child(0).free()
	_restart_toast(p, kind)


func _restart_toast(p: Control, kind: String) -> void:
	if p.has_meta("tween"):
		var old: Tween = p.get_meta("tween")
		if old and old.is_valid():
			old.kill()
	var tw := p.create_tween()
	p.set_meta("tween", tw)
	tw.tween_property(p, "modulate:a", 1.0, 0.2)
	tw.tween_interval(3.5 if kind != "good" else 4.5)
	tw.tween_property(p, "modulate:a", 0.0, 0.6)
	tw.tween_callback(p.queue_free)


func _pulse(c: Control) -> void:
	var tw := c.create_tween()
	c.pivot_offset = c.size * 0.5
	tw.tween_property(c, "scale", Vector2(1.12, 1.12), 0.12)
	tw.tween_property(c, "scale", Vector2.ONE, 0.25)


func _show_banner(text: String) -> void:
	var l := Aero.label(text, 40, Color(0.9, 1.0, 0.95), true)
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", Color(0.0, 0.3, 0.2, 0.8))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anchor(l, 0, 0, 1, 0)
	l.offset_top = 150
	l.offset_bottom = 210
	l.modulate.a = 0.0
	root.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "modulate:a", 1.0, 0.4)
	tw.tween_interval(2.0)
	tw.tween_property(l, "modulate:a", 0.0, 0.8)
	tw.tween_callback(l.queue_free)


# ======================================================================================
# Diálogos y título
# ======================================================================================

## Diálogo modal con botones. buttons = [[texto, callable], ...]
func dialog(title_text: String, body: String, buttons: Array) -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.05, 0.04, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dialog_layer.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var p := Aero.panel(Color(0.01, 0.12, 0.09, 0.94), 18)
	p.custom_minimum_size = Vector2(540, 0)
	center.add_child(p)
	var col := Aero.vbox(12)
	p.add_child(Aero.margin(col, 10))
	col.add_child(Aero.label(title_text, 24, Aero.TEXT, true))
	var b := Aero.label(body, 15, Aero.TEXT_DIM)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size.x = 500
	col.add_child(b)
	var row := Aero.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_END
	for i in buttons.size():
		var spec: Array = buttons[i]
		var cb: Callable = spec[1]
		var btn := Aero.button(spec[0], func():
			dialog_layer.remove_child(shade)
			shade.queue_free()
			if cb.is_valid():
				cb.call(), 120)
		if i == buttons.size() - 1:
			Aero.primary(btn)
		row.add_child(btn)
	col.add_child(row)


func _on_offline_report(seconds: float, gains: Dictionary) -> void:
	var lines: PackedStringArray = []
	for k in gains:
		lines.append("%s %s%s" % [Economy.NAMES.get(k, k), "+" if gains[k] > 0 else "", NumFmt.fmt(gains[k])])
	var body := "Tu ecosistema siguió vivo durante %s (eficiencia %s).\n\n%s" % [
		NumFmt.duration(seconds), NumFmt.pct(GameState.offline_efficiency()), "\n".join(lines) if lines.size() > 0 else "Sin cambios."]
	dialog("Mientras estabas fuera", body, [["¡Genial!", Callable()]])


func show_title() -> void:
	title = Control.new()
	title.set_script(TITLE_SCRIPT)
	title.hud = self
	root.add_child(title)
	world.set_title_mode(true)


func start_from_title(load_save: bool, seed_value: int = -1, play_intro: bool = false) -> void:
	if title:
		title.queue_free()
		title = null
	world.set_title_mode(false)
	world.start_game(load_save, seed_value, play_intro)
	Audio.play("levelup")


# ======================================================================================

class HotbarSlot extends Control:
	var index := 0
	var _icon: ItemIcon
	var _count: Label

	func _init() -> void:
		custom_minimum_size = Vector2(72, 72)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_icon = ItemIcon.new("", 58)
		_icon.position = Vector2(7, 5)
		add_child(_icon)
		_count = Aero.label("", 13, Color(1, 1, 1), true)
		_count.position = Vector2(42, 50)
		add_child(_count)

	func refresh() -> void:
		var id: String = Inventory.hotbar[index]
		_icon.set_item(id)
		_count.text = str(Inventory.count(id)) if id != "" else ""
		queue_redraw()

	func _draw() -> void:
		var sel := Inventory.selected == index
		var id: String = Inventory.hotbar[index]
		var edge := Aero.EDGE
		if id != "":
			edge = Color(Inventory.rarity_color(DB.item(StringName(id)).rarity), 0.7)
		if sel:
			edge = Color(0.75, 1.0, 0.85, 1.0)
		var sb := Aero.flat(Color(0.01, 0.1, 0.08, 0.78 if not sel else 0.9), edge, 12, 2 if sel else 1, 8 if sel else 4)
		if sel:
			sb.shadow_color = Color(0.3, 1.0, 0.6, 0.45)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var font := get_theme_default_font()
		draw_string(font, Vector2(7, 16), str(index + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.75))
		if id != "" and Inventory.count(id) == 0:
			draw_rect(Rect2(Vector2(4, 4), size - Vector2(8, 8)), Color(0, 0, 0, 0.45))
