class_name ResourceNode
extends Area2D
## Map resource pile: trees, berries, stone, gold.

enum Kind { WOOD, FOOD, STONE, GOLD }

@export var kind: Kind = Kind.WOOD
@export var amount: float = 100.0

var gatherers: Array = []

@onready var _poly: Polygon2D = $Visual
@onready var _label: Label = $Label


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	_style()
	_update_label()
	add_to_group("resource_nodes")


func resource_name() -> String:
	match kind:
		Kind.WOOD: return "wood"
		Kind.FOOD: return "food"
		Kind.STONE: return "stone"
		Kind.GOLD: return "gold"
	return "wood"


func gather_task() -> String:
	match kind:
		Kind.WOOD: return "wood"
		Kind.FOOD: return "forage"
		Kind.STONE: return "stone"
		Kind.GOLD: return "gold"
	return "wood"


func take(amount_take: float) -> float:
	var got := mini(amount, amount_take)
	amount -= got
	_update_label()
	if amount <= 0.01:
		queue_free()
	return got


func _style() -> void:
	var color := Color.WHITE
	var pts := Iso.diamond_points(22, 14)
	match kind:
		Kind.WOOD:
			color = Color(0.25, 0.45, 0.18)
			pts = PackedVector2Array([Vector2(0, -28), Vector2(14, -8), Vector2(8, 10), Vector2(-8, 10), Vector2(-14, -8)])
		Kind.FOOD:
			color = Color(0.75, 0.2, 0.35)
			pts = Iso.diamond_points(16, 12)
		Kind.STONE:
			color = Color(0.55, 0.55, 0.58)
			pts = PackedVector2Array([Vector2(-12, 0), Vector2(-4, -14), Vector2(10, -10), Vector2(14, 4), Vector2(0, 12), Vector2(-14, 8)])
		Kind.GOLD:
			color = Color(0.9, 0.75, 0.15)
			pts = Iso.diamond_points(14, 10)
	_poly.polygon = pts
	_poly.color = color


func _update_label() -> void:
	if _label:
		_label.text = "%d" % int(amount)
