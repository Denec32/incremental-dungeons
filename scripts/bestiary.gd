class_name Bestiary
extends RefCounted
## Kills of each enemy, and the upgrade tier of each of its paragraphs.

const GOBLIN := &"goblin"

## Every enemy, in the order the bestiary lists them.
const IDS: Array[StringName] = [GOBLIN]
const NAMES := {GOBLIN: "Goblin"}
const PLURALS := {GOBLIN: "goblins"}
const DESCRIPTIONS := {
	GOBLIN: "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor "
		+ "incididunt ut labore et dolore magna aliqua.",
}
const PARAGRAPHS := 3
## Paragraph 0 is the x2 gold chance.
const DOUBLE_GOLD := 0

var _unlock_kills: PackedInt32Array
var _costs: PackedInt32Array
var _kills := {}
var _tiers := {}


func _init(unlock_kills: PackedInt32Array, costs: PackedInt32Array) -> void:
	_unlock_kills = unlock_kills
	_costs = costs


func kills(id: StringName) -> int:
	return _kills.get(id, 0)


func record_kill(id: StringName) -> void:
	_kills[id] = kills(id) + 1


func is_unlocked(id: StringName, paragraph: int) -> bool:
	return kills(id) >= _unlock_kills[paragraph]


## Kills still needed to unlock a paragraph.
func kills_needed(id: StringName, paragraph: int) -> int:
	return maxi(_unlock_kills[paragraph] - kills(id), 0)


func tier(id: StringName, paragraph: int) -> int:
	return _tiers.get([id, paragraph], 0)


func max_tier() -> int:
	return _costs.size()


func is_maxed(id: StringName, paragraph: int) -> bool:
	return tier(id, paragraph) >= max_tier()


## Gold the next tier costs. Only valid when the paragraph is not maxed.
func next_cost(id: StringName, paragraph: int) -> int:
	return _costs[tier(id, paragraph)]


func raise(id: StringName, paragraph: int) -> void:
	_tiers[[id, paragraph]] = tier(id, paragraph) + 1
