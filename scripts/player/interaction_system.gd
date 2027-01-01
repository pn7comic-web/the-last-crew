extends Node3D
## Finds the interactable object the player is closest to (within reach of the
## "Sensor" Area3D child) and uses it when the player presses Interact.
## Works with any Area3D in the "interactable" group that has the methods
## can_interact(), get_prompt() and interact() - see interactable.gd and door.gd.

signal prompt_changed(prompt: String)

@onready var _sensor: Area3D = $Sensor

var _current: Node = null
var _current_prompt := ""


func _physics_process(_delta: float) -> void:
	var actor := get_parent() as Node3D
	var facing := Vector3.FORWARD
	if actor != null and actor.has_method("get_facing_direction"):
		facing = actor.get_facing_direction()
	# Prefer whatever is in front of the character at chest height.
	var focus := global_position + Vector3.UP * 1.0 + facing * 0.55

	var best: Node = null
	var best_score := INF
	for area in _sensor.get_overlapping_areas():
		if not is_instance_valid(area) or not area.is_in_group("interactable"):
			continue
		if not area.has_method("can_interact") or not area.has_method("get_prompt"):
			continue
		if not area.can_interact(actor):
			continue
		var score: float = (area as Node3D).global_position.distance_to(focus)
		if score < best_score:
			best_score = score
			best = area

	var prompt := ""
	if best != null:
		prompt = str(best.get_prompt(actor))

	if best != _current or prompt != _current_prompt:
		_current = best
		_current_prompt = prompt
		prompt_changed.emit(prompt)


## Uses the current target, if there is one.
func try_interact() -> bool:
	if _current == null or not is_instance_valid(_current):
		return false
	if not _current.has_method("interact"):
		return false
	_current.interact(get_parent())
	return true


func get_prompt() -> String:
	return _current_prompt


func get_target() -> Node:
	return _current
