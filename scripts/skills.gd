class_name Skills
extends RefCounted
## The tier bought of each skill, and what the next one costs.

const SPAWN_RATE := &"spawn_rate"
const WEAPON_DAMAGE := &"weapon_damage"
const MAP_SIZE := &"map_size"

## Every skill, in the order the skills tab shows them.
const IDS: Array[StringName] = [SPAWN_RATE, WEAPON_DAMAGE, MAP_SIZE]
const NAMES := {
	SPAWN_RATE: "Spawn rate",
	WEAPON_DAMAGE: "Weapon damage",
	MAP_SIZE: "Map size",
}

var _costs: PackedInt32Array
var _tiers := {}


func _init(costs: PackedInt32Array) -> void:
	_costs = costs


func tier(id: StringName) -> int:
	return _tiers.get(id, 0)


func max_tier() -> int:
	return _costs.size()


func is_maxed(id: StringName) -> bool:
	return tier(id) >= max_tier()


## Gold the next tier costs. Only valid when the skill is not maxed.
func next_cost(id: StringName) -> int:
	return _costs[tier(id)]


func raise(id: StringName) -> void:
	_tiers[id] = tier(id) + 1
