class_name ItemIcon
extends Control
## Icono de objeto: textura renderizada del modelo 3D (Icons) con aura de rareza.
## Sin GPU dibuja un icono vectorial de respaldo con el color del objeto.

var item_id := ""


func _init(id: String = "", s: float = 48.0) -> void:
	item_id = id
	custom_minimum_size = Vector2(s, s)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	if has_node("/root/Icons"):
		Icons.icon_ready.connect(func(id):
			if id == item_id:
				queue_redraw())


func set_item(id: String) -> void:
	item_id = id
	queue_redraw()


func _draw() -> void:
	if item_id == "":
		return
	var d := DB.item(StringName(item_id))
	if d == null:
		return
	var col := Inventory.rarity_color(d.rarity)
	var ctr := size * 0.5
	var r := minf(size.x, size.y) * 0.5
	draw_circle(ctr, r * 0.92, Color(col, 0.12))
	draw_arc(ctr, r * 0.92, 0, TAU, 40, Color(col, 0.35), 1.5, true)
	var tex: Texture2D = Icons.icon(item_id) if has_node("/root/Icons") else null
	if tex:
		draw_texture_rect(tex, Rect2(Vector2.ZERO, size), false)
	else:
		draw_circle(ctr, r * 0.5, d.color)
		draw_circle(ctr - Vector2(r * 0.15, r * 0.15), r * 0.18, Color(1, 1, 1, 0.5))
