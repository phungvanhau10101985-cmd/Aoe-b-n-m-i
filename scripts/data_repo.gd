extends Node
## Loads Bước 1 JSON tables from res://data/

var units: Dictionary = {} ## key -> dict
var buildings: Dictionary = {}
var technologies: Dictionary = {}
var civ_mapping: Dictionary = {}
var economy: Dictionary = {}

func _ready() -> void:
	_load_all()


func _load_all() -> void:
	units = _index_by_key(_read_json("res://data/units.json").get("units", []), "key")
	buildings = _index_by_key(_read_json("res://data/buildings.json").get("buildings", []), "key")
	technologies = _index_by_key(_read_json("res://data/technologies.json").get("technologies", []), "key")
	var civ_doc := _read_json("res://data/civ-mapping.json")
	for m in civ_doc.get("mappings", []):
		civ_mapping[m["faction_key"]] = m
	economy = _read_json("res://data/economy.json")
	print("[DataRepo] units=%d buildings=%d techs=%d" % [units.size(), buildings.size(), technologies.size()])


func _read_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Missing data file: %s" % path)
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Invalid JSON: %s" % path)
		return {}
	return parsed


func _index_by_key(arr: Array, key_field: String) -> Dictionary:
	var out := {}
	for item in arr:
		if typeof(item) == TYPE_DICTIONARY and item.has(key_field):
			out[item[key_field]] = item
	return out


func unit(key: String) -> Dictionary:
	return units.get(key, {})


func building(key: String) -> Dictionary:
	return buildings.get(key, {})


func villager_food_cost() -> int:
	var base: int = int(unit("villager").get("cost", {}).get("food", 50))
	var mul: float = float(economy.get("civ", {}).get("villager_cost_multiplier", 1.0))
	return int(round(base * mul))


func gather_rate(kind: String) -> float:
	return float(economy.get("gather_rates", {}).get(kind, 0.45))


func carry_cap(resource: String) -> int:
	return int(economy.get("carry_capacity", {}).get(resource, 10))
