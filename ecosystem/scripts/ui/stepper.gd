class_name Stepper
extends HBoxContainer
## Selector "< valor >" como en el concepto de ajustes.

signal value_changed(index: int)

var options: Array = []
var index := 0
var _label: Label


func _init(opts: Array = [], start := 0) -> void:
	options = opts
	index = clampi(start, 0, maxi(opts.size() - 1, 0))
	add_theme_constant_override("separation", 6)
	var prev := Aero.button("<", func(): _step(-1))
	var next := Aero.button(">", func(): _step(1))
	prev.custom_minimum_size = Vector2(34, 30)
	next.custom_minimum_size = Vector2(34, 30)
	_label = Aero.label("", 15, Aero.TEXT, true)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.custom_minimum_size.x = 150
	add_child(prev)
	add_child(_label)
	add_child(next)
	_refresh()


func set_index(i: int) -> void:
	index = clampi(i, 0, options.size() - 1)
	_refresh()


func _step(d: int) -> void:
	index = posmod(index + d, options.size())
	_refresh()
	value_changed.emit(index)


func _refresh() -> void:
	_label.text = str(options[index]) if options.size() > 0 else ""
