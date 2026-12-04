class_name ToggleSwitch
extends Button
## Interruptor deslizante de cristal (sustituye a la casilla clásica).

var _knob := 0.0


func _init() -> void:
	toggle_mode = true
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(54, 26)
	flat = true
	toggled.connect(func(_on): Audio.play("click"))


func _process(delta: float) -> void:
	var target := 1.0 if button_pressed else 0.0
	if not is_equal_approx(_knob, target):
		_knob = move_toward(_knob, target, delta * 8.0)
		queue_redraw()


func _draw() -> void:
	var h := size.y
	var rect := Rect2(Vector2(0, 0), Vector2(size.x, h))
	var on := Color(0.25, 0.9, 0.5).lerp(Color(0.3, 0.95, 1.0), 0.2)
	var sb := Aero.flat(Color(0.05, 0.15, 0.13, 0.9).lerp(on, _knob), Color(0.6, 1.0, 0.85, 0.6), int(h * 0.5), 1, 0)
	draw_style_box(sb, rect)
	var kx := lerpf(h * 0.5, size.x - h * 0.5, _knob)
	draw_circle(Vector2(kx, h * 0.5), h * 0.38, Color(0.97, 1.0, 0.98))
	draw_circle(Vector2(kx - h * 0.08, h * 0.4), h * 0.14, Color(1, 1, 1, 0.9))
