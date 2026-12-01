class_name RecipeDef
extends Resource
## Receta de fabricación. Ingredientes: claves de recurso ("water", "light"...) o "item:<id>".

@export var id: StringName
@export var result: StringName
@export var result_amount: int = 1
@export var ingredients: Dictionary = {}
## Segundos de fabricación.
@export var time: float = 5.0
## Coste energético en luz almacenada.
@export var energy: float = 0.0
@export var unlock_tech: StringName = &""
@export var min_level: int = 1
