class_name ItemDef
extends Resource
## Definición de un objeto de inventario (ItemData). Los datos viven en data/items.tres.

enum Rarity { COMMON, UNCOMMON, RARE, EPIC, LEGENDARY, MYTHIC }

@export var id: StringName
@export var display_name: String = ""
@export_multiline var description: String = ""
## material, consumable, seed, collectible
@export var category: StringName = &"material"
@export var rarity: int = Rarity.COMMON
@export var max_stack: int = 50
## "asset:<id_poly_haven>" o un modelo procedural (leaves, shard, mushroom, algae...).
@export var model: String = ""
@export var model_height: float = 0.4
@export var color: Color = Color(0.6, 1.0, 0.8)
## Efecto al usarlo: plant_growth, plant_bloom, give_light, structure_boost, perm_essence,
## perm_biodiv, hatch, give_essence, give_oxygen. Vacío = solo material.
@export var use_effect: StringName = &""
@export var effect_value: float = 0.0
## Esencia que se obtiene al reciclarlo.
@export var value: float = 1.0
