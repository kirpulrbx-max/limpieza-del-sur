class_name LogoMark
extends Control
## Emblema de ECOSYSTEM: una hoja viva dentro de una burbuja de cristal (dibujado por código).

@export var animate := true
var _t := 0.0


func _init(s: float = 64.0) -> void:
	custom_minimum_size = Vector2(s, s)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if animate and is_visible_in_tree():
		_t += delta
		queue_redraw()


func _draw() -> void:
	var r := minf(size.x, size.y) * 0.5 * 0.92
	var c := size * 0.5
	# Halo y cuerpo de la burbuja
	for i in 6:
		draw_circle(c, r * (1.0 + 0.04 * i), Color(0.2, 1.0, 0.7, 0.05 - 0.007 * i))
	draw_circle(c, r, Color(0.02, 0.2, 0.16, 0.55))
	draw_circle(c, r * 0.97, Color(0.1, 0.45, 0.4, 0.18))
	draw_arc(c, r, 0, TAU, 96, Color(0.55, 1.0, 0.95, 0.9), maxf(1.5, r * 0.045), true)
	draw_arc(c, r * 0.9, PI * 0.95, PI * 1.55, 48, Color(1, 1, 1, 0.55), maxf(1.0, r * 0.05), true)
	draw_arc(c, r * 0.9, PI * 0.05, PI * 0.35, 24, Color(0.6, 1.0, 0.9, 0.35), maxf(1.0, r * 0.03), true)
	# Hoja: dos curvas que se unen en la punta
	var sway := sin(_t * 1.2) * 0.04
	var base := c + Vector2(-r * 0.32, r * 0.42)
	var tip := c + Vector2(r * 0.42, -r * 0.48)
	var axis := (tip - base)
	var n := Vector2(-axis.y, axis.x).normalized()
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for i in 25:
		var t := float(i) / 24.0
		var w := sin(PI * pow(t, 0.85)) * r * (0.36 + sway)
		pts.append(base + axis * t + n * w)
		cols.append(Color(0.25, 0.85, 0.3).lerp(Color(0.75, 1.0, 0.45), t))
	for i in 25:
		var t := 1.0 - float(i) / 24.0
		var w := sin(PI * pow(t, 0.85)) * r * (0.2 - sway)
		pts.append(base + axis * t - n * w)
		cols.append(Color(0.1, 0.6, 0.25).lerp(Color(0.45, 0.95, 0.4), t))
	draw_polygon(pts, cols)
	# Nervio central y nervios laterales
	draw_line(base - axis * 0.08, tip - axis * 0.05, Color(0.85, 1.0, 0.8, 0.85), maxf(1.0, r * 0.03), true)
	for i in 4:
		var t := 0.25 + 0.17 * i
		var p := base + axis * t
		draw_line(p, p + (axis.normalized() * 0.5 + n).normalized() * r * 0.2 * (1.0 - t * 0.5), Color(0.85, 1.0, 0.8, 0.45), maxf(1.0, r * 0.018), true)
	# Gotas de agua alrededor
	for i in 3:
		var a := -0.6 + i * 0.5 + sin(_t + i) * 0.03
		var bp := c + Vector2(cos(a), sin(a)) * r * (1.08 + 0.06 * i)
		draw_circle(bp, r * (0.05 - 0.01 * i), Color(0.7, 1.0, 1.0, 0.6))
		draw_circle(bp - Vector2(r * 0.012, r * 0.012), r * 0.015, Color(1, 1, 1, 0.8))
