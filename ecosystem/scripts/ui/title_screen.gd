extends Control
## Menú principal: el mundo 3D real de fondo (cámara orbitando la isla), emblema de
## ECOSYSTEM, botones de cristal y diálogos de carga y créditos.

const SETTINGS_SCRIPT := preload("res://scripts/ui/settings_screen.gd")

var hud: CanvasLayer
var _buttons: VBoxContainer
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Viñeta: oscurece los bordes para que el texto se lea sobre el paisaje.
	var vig := TextureRect.new()
	var gt := GradientTexture2D.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.42, 1.0])
	g.colors = PackedColorArray([Color(0.0, 0.07, 0.05, 0.82), Color(0.0, 0.08, 0.05, 0.2), Color(0.0, 0.06, 0.04, 0.72)])
	gt.gradient = g
	gt.fill_from = Vector2(0, 0.5)
	gt.fill_to = Vector2(1, 0.5)
	vig.texture = gt
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vig)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 90)
	add_child(row)
	var logo := LogoMark.new(380)
	logo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(logo)
	var col := Aero.vbox(10)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(col)
	var title := Aero.label("ECOSYSTEM", 104, Color(0.86, 0.97, 1.0), true)
	title.add_theme_constant_override("outline_size", 12)
	title.add_theme_color_override("font_outline_color", Color(0.05, 0.35, 0.3, 0.75))
	title.add_theme_color_override("font_shadow_color", Color(0.2, 1.0, 0.7, 0.35))
	title.add_theme_constant_override("shadow_outline_size", 22)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var tag := Aero.label("E X P L O R E   ·   R E S T O R E   ·   T H R I V E", 19, Color(0.85, 1.0, 0.93), true)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(tag)
	var gap := Control.new()
	gap.custom_minimum_size.y = 26
	col.add_child(gap)
	_buttons = Aero.vbox(10)
	var center := CenterContainer.new()
	center.add_child(_buttons)
	col.add_child(center)
	if SaveManager.has_save():
		_buttons.add_child(Aero.primary(_menu_button("play", "CONTINUE", func(): _start(true))))
	_buttons.add_child(_menu_button("globe", "NEW WORLD", _new_world))
	_buttons.add_child(_menu_button("folder", "LOAD GAME", _load_dialog))
	_buttons.add_child(_menu_button("gear", "SETTINGS", _settings))
	_buttons.add_child(_menu_button("people", "CREDITS", _credits))
	_buttons.add_child(_menu_button("power", "EXIT GAME", func(): get_tree().quit()))
	var help := Aero.label("WASD moverse · E interactuar · F usar objeto · 1-6 barra rápida · Q semilla · B construir · Tab menú · I inventario", 14, Aero.TEXT_DIM)
	help.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	help.offset_top = -40
	help.offset_bottom = -16
	help.grow_horizontal = Control.GROW_DIRECTION_BOTH
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(help)
	# Entrada animada
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 1.2)


func _menu_button(icon: String, text: String, cb: Callable) -> Button:
	var b := Aero.button("        " + text, cb, 330)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.y = 46
	b.add_theme_font_size_override("font_size", 18)
	var ic := MenuIcon.new(icon)
	ic.position = Vector2(16, 11)
	b.add_child(ic)
	b.mouse_entered.connect(func():
		var tw := b.create_tween()
		tw.tween_property(b, "position:x", 8.0, 0.12))
	b.mouse_exited.connect(func():
		var tw := b.create_tween()
		tw.tween_property(b, "position:x", 0.0, 0.18))
	return b


func _start(load_save: bool, seed_value: int = -1, intro := false) -> void:
	hud.start_from_title(load_save, seed_value, intro)


func _new_world() -> void:
	if SaveManager.has_save():
		hud.dialog("¿Nuevo mundo?", "Se borrará la partida guardada actual (incluidos los Ecos).", [["Cancelar", Callable()], ["Continuar", _seed_dialog]])
	else:
		_seed_dialog()


## Creación de mundo: semilla (texto o número, como en Minecraft) y prólogo opcional.
func _seed_dialog() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.05, 0.04, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var p := Aero.panel(Color(0.01, 0.12, 0.09, 0.95), 20)
	p.custom_minimum_size = Vector2(560, 0)
	center.add_child(p)
	var col := Aero.vbox(14)
	p.add_child(Aero.margin(col, 12))
	col.add_child(Aero.label("NUEVO MUNDO", 26, Aero.TEXT, true))
	var info := Aero.label("La semilla decide la forma de las islas: su costa, sus colinas, su montaña y dónde flotan. La misma semilla genera siempre el mismo mundo.", 14, Aero.TEXT_DIM)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size.x = 520
	col.add_child(info)
	var edit := LineEdit.new()
	edit.placeholder_text = "Semilla (vacío = aleatoria)"
	edit.custom_minimum_size = Vector2(520, 42)
	edit.add_theme_stylebox_override("normal", Aero.flat(Color(0.0, 0.08, 0.06, 0.9), Aero.EDGE, 10, 1, 0))
	edit.add_theme_stylebox_override("focus", Aero.flat(Color(0.0, 0.1, 0.08, 0.95), Color(0.7, 1.0, 0.85), 10, 1, 0))
	edit.add_theme_font_size_override("font_size", 18)
	col.add_child(edit)
	var row := Aero.hbox(10)
	var lbl := Aero.label("Ver el prólogo narrado", 15)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lbl)
	var intro := ToggleSwitch.new()
	intro.button_pressed = true
	row.add_child(intro)
	col.add_child(row)
	var buttons := Aero.hbox(10)
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_child(Aero.button("Cancelar", func(): shade.queue_free(), 140))
	buttons.add_child(Aero.primary(Aero.button("CREAR MUNDO", func():
		var s := GameState.seed_from_text(edit.text)
		shade.queue_free()
		_start(false, s, intro.button_pressed), 200)))
	col.add_child(buttons)
	edit.grab_focus()


func _load_dialog() -> void:
	var info := SaveManager.save_info()
	if info.is_empty():
		hud.dialog("Cargar partida", "No hay ninguna partida guardada todavía.", [["Cerrar", Callable()]])
		return
	var lines := "Partida principal\nGuardada: %s\nNivel del ecosistema %d · %d plantas · %s de juego\nEcos: %s" % [
		info.date, info.level, info.plants, NumFmt.duration(info.playtime), NumFmt.fmt(info.ecos)]
	var buttons := [["Cancelar", Callable()], ["Cargar", func(): _start(true)]]
	if SaveManager.has_backup():
		buttons.insert(1, ["Cargar copia de seguridad", func():
			SaveManager.restore_backup()
			_start(true)])
	hud.dialog("Cargar partida", lines, buttons)


func _settings() -> void:
	var s := Control.new()
	s.set_script(SETTINGS_SCRIPT)
	s.world = hud.world
	hud.root.add_child(s)


func _credits() -> void:
	hud.dialog("Créditos", "ECOSYSTEM — juego incremental 3D hecho con Godot 4.\n\nDiseño, programación, shaders, audio procedural e interfaz: generados para este proyecto.\n\nModelos 3D (CC0): Poly Haven — Rob Tuytel, Rico Cilliers, Greg Zaal, Jenelle van Heerden, Oliver Harries, Amal Kumar, Kirill Sannikov.\nTexturas (CC0): ambientCG — Lennart Demes.\n\nLista completa en ASSET_LICENSES.md.", [["Cerrar", Callable()]])


# ======================================================================================

class MenuIcon extends Control:
	var kind := ""

	func _init(k: String) -> void:
		kind = k
		custom_minimum_size = Vector2(24, 24)
		size = Vector2(24, 24)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := Color(0.92, 1.0, 0.96)
		var c := Vector2(12, 12)
		match kind:
			"play":
				draw_colored_polygon(PackedVector2Array([Vector2(6, 3), Vector2(20, 12), Vector2(6, 21)]), w)
			"globe":
				draw_arc(c, 10, 0, TAU, 32, w, 2.0, true)
				draw_line(Vector2(2, 12), Vector2(22, 12), w, 1.5)
				draw_set_transform(c, 0, Vector2(0.45, 1.0))
				draw_arc(Vector2.ZERO, 10, 0, TAU, 32, w, 2.0, true)
				draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
			"folder":
				draw_colored_polygon(PackedVector2Array([Vector2(2, 6), Vector2(9, 6), Vector2(11, 8), Vector2(22, 8), Vector2(22, 20), Vector2(2, 20)]), w)
			"gear":
				for i in 8:
					var a := TAU * i / 8.0
					draw_line(c + Vector2(cos(a), sin(a)) * 7, c + Vector2(cos(a), sin(a)) * 11, w, 3.5)
				draw_arc(c, 7, 0, TAU, 24, w, 3.0, true)
			"people":
				draw_circle(Vector2(9, 8), 4, w)
				draw_circle(Vector2(17, 9), 3, w)
				draw_colored_polygon(PackedVector2Array([Vector2(2, 21), Vector2(4, 14), Vector2(14, 14), Vector2(16, 21)]), w)
				draw_colored_polygon(PackedVector2Array([Vector2(15, 14), Vector2(20, 14), Vector2(22, 20), Vector2(17, 20)]), w)
			"power":
				draw_arc(c, 9, -PI * 0.35, PI * 1.35, 28, w, 2.5, true)
				draw_line(Vector2(12, 2), Vector2(12, 11), w, 2.5)
