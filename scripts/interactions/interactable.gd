class_name Interactable
extends Area3D
## A thing the player can use: a medical log, a supply cabinet, a console.
## The node sits on physics layer 2 ("interactable") and needs a CollisionShape3D
## child (a sphere is a good fit). The player's InteractionSystem finds it through
## the "interactable" group.
##
## Use the exported fields for simple one-off props. For special behaviour
## (like door.gd) override _on_interact() or connect to the "interacted" signal.

signal interacted(actor: Node3D)

## Text shown in the HUD prompt while the player is in reach.
@export var prompt_text := "Use"
## Message shown on the HUD after the interaction. Leave empty for none.
@export var use_message := ""
## When true the object can be used only once and then stops showing a prompt.
@export var once := false
## When false the object ignores the player.
@export var enabled := true

var _used := false


func _ready() -> void:
	add_to_group("interactable")
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = true


func can_interact(_actor: Node3D) -> bool:
	return enabled and not (once and _used)


func get_prompt(_actor: Node3D) -> String:
	return prompt_text


func interact(actor: Node3D) -> void:
	if not can_interact(actor):
		return
	if once:
		_used = true
	_on_interact(actor)
	interacted.emit(actor)
	if use_message != "":
		GameManager.post_message(use_message)


## Override point for subclasses.
func _on_interact(_actor: Node3D) -> void:
	pass
