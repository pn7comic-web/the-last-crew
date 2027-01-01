class_name Door
extends AnimatableBody3D
## Sliding door for THE LAST CREW.
## - auto_open = true: the door opens when the player enters its "Trigger" area
##   and closes again after the player leaves.
## - locked = true: the door never moves and shows a message when used.
## The child "Interactable" (Area3D with interactable.gd) lets the player open
## or close the door by hand. When the door is open its collision shape is off,
## so the player can walk through the doorway.
##
## The auto door starts closed but with its collision OFF. The navigation mesh
## is baked at level load, so it sees an open doorway from the start.

@export var locked := false
@export var auto_open := true
@export var slide_offset := Vector3(1.56, 0.0, 0.0)
@export var slide_time := 0.6
@export var close_delay := 0.7
@export var locked_message := "The door is sealed."
@export var open_prompt := "Open door"
@export var close_prompt := "Close door"
@export var locked_prompt := "Try door"

@onready var _interact_area: Interactable = get_node_or_null("Interactable") as Interactable
@onready var _trigger: Area3D = get_node_or_null("Trigger") as Area3D
@onready var _collision: CollisionShape3D = get_node_or_null("CollisionShape3D") as CollisionShape3D

var is_open := false

var _busy := false
var _closed_position := Vector3.ZERO
var _open_position := Vector3.ZERO
var _close_timer := 0.0


func _ready() -> void:
	_closed_position = position
	_open_position = position + slide_offset
	if _collision != null:
		_collision.disabled = auto_open and not locked
	if _interact_area != null:
		_interact_area.interacted.connect(_on_interact_requested)
	_refresh_prompt()


func _physics_process(delta: float) -> void:
	if locked or not auto_open or _trigger == null or _busy:
		return
	# Only the player keeps the door open. The trigger also touches the door's
	# own body collider, so filter for the player group.
	var occupied := false
	for body in _trigger.get_overlapping_bodies():
		if body.is_in_group("player"):
			occupied = true
			break
	if occupied:
		_close_timer = close_delay
		if not is_open:
			open()
	elif is_open:
		_close_timer -= delta
		if _close_timer <= 0.0:
			close()


## Slides the door open. Does nothing when locked or already open.
func open() -> void:
	if locked or is_open or _busy:
		return
	is_open = true
	_busy = true
	_refresh_prompt()
	if _collision != null:
		_collision.set_deferred("disabled", true)
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "position", _open_position, slide_time)
	await tween.finished
	_busy = false


## Slides the door closed. Does nothing when locked or already closed.
func close() -> void:
	if locked or not is_open or _busy:
		return
	is_open = false
	_busy = true
	_refresh_prompt()
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "position", _closed_position, slide_time)
	await tween.finished
	if _collision != null:
		_collision.set_deferred("disabled", false)
	_busy = false


## True while the door panel is moving.
func is_moving() -> bool:
	return _busy


func _on_interact_requested(_actor: Node3D) -> void:
	if locked:
		GameManager.post_message(locked_message)
	elif is_open:
		close()
	else:
		open()


func _refresh_prompt() -> void:
	if _interact_area == null:
		return
	if locked:
		_interact_area.prompt_text = locked_prompt
	else:
		_interact_area.prompt_text = close_prompt if is_open else open_prompt
