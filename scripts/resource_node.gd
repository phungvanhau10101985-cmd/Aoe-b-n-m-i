class_name ResourceNode
extends Area2D
## Map resource pile: trees, berries, stone, gold.

enum Kind { WOOD, FOOD, STONE, GOLD }

@export var kind: Kind = Kind.WOOD
@export var amount: float = 100.0

var gatherers: Array = []

@onready var _poly: Polygon2D = $Visual
@onready var _sprite: Sprite2D = $Sprite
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
	if _poly:
		_poly.visible = false
	if _sprite == null:
		return
	match kind:
		Kind.WOOD:
			_sprite.texture = Art.tex(Art.TREE)
			_sprite.offset = Vector2(0, -20)
			_sprite.scale = Vector2(1.0, 1.0)
		Kind.FOOD:
			_sprite.texture = Art.tex(Art.BERRIES)
			_sprite.offset = Vector2(0, -8)
		Kind.STONE:
			_sprite.texture = Art.tex(Art.STONE_MINE)
			_sprite.offset = Vector2(0, -8)
		Kind.GOLD:
			_sprite.texture = Art.tex(Art.GOLD_MINE)
			_sprite.offset = Vector2(0, -8)


func _update_label() -> void:
	if _label:
		_label.text = "%d" % int(amount)
