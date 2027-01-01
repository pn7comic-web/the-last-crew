extends CharacterBody3D
## Third-person player controller for THE LAST CREW.
## Movement is relative to the camera. The character model turns toward the
## movement direction and blends between Idle, Walking_A and Running_A.
## Keyboard / gamepad use the project input actions. Touch input is fed in by
## scripts/ui/touch_controls.gd through set_touch_move() and set_touch_sprint().

@export var walk_speed := 2.4
@export var run_speed := 4.4
@export var acceleration := 14.0
@export var deceleration := 18.0
@export var turn_speed := 12.0
@export var gravity_strength := 20.0
@export var animation_blend := 0.18
## The character model is scaled in _ready so it is as tall as this (metres).
@export var character_height := 1.8

## Touch input from the on-screen joystick: x = right, y = back (same as Input.get_vector).
var touch_move := Vector2.ZERO
var touch_sprint := false

@onready var visual_pivot: Node3D = $VisualPivot
@onready var camera_rig: Node3D = $CameraRig
@onready var interaction_system: Node3D = $InteractionSystem

var _animation_player: AnimationPlayer = null
var _current_animation := ""
var _fall_speed := 0.0
var _spawn_position := Vector3.ZERO

## Gear that ships inside Knight.glb. The player starts unarmed, so hide it.
const HIDDEN_GEAR := [
	"1H_Sword", "1H_Sword_Offhand", "2H_Sword",
	"Badge_Shield", "Rectangle_Shield", "Round_Shield", "Spike_Shield",
]
const IDLE_ANIMATION := "Idle"
const WALK_ANIMATION := "Walking_A"
const RUN_ANIMATION := "Running_A"


func _ready() -> void:
	_spawn_position = global_position
	_setup_character()
	if not GameManager.is_touch_device():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back") + touch_move
	input = input.limit_length(1.0)

	var is_sprinting := (Input.is_action_pressed("sprint") or touch_sprint) and input.length() > 0.2

	# Camera-relative movement direction on the floor plane.
	var move_dir := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, camera_rig.rotation.y)
	var target_velocity := Vector3.ZERO
	if input.length() > 0.05:
		var top_speed := run_speed if is_sprinting else walk_speed
		target_velocity = move_dir.normalized() * top_speed * minf(input.length(), 1.0)

	var rate := acceleration if target_velocity.length() > 0.01 else deceleration
	velocity.x = move_toward(velocity.x, target_velocity.x, rate * delta)
	velocity.z = move_toward(velocity.z, target_velocity.z, rate * delta)

	if is_on_floor():
		_fall_speed = 0.0
	else:
		_fall_speed -= gravity_strength * delta
	velocity.y = _fall_speed
	move_and_slide()

	# Safety net: if the player ever falls out of the level, put them back on the spawn point.
	if global_position.y < -8.0:
		global_position = _spawn_position
		velocity = Vector3.ZERO

	# The model faces -Z of VisualPivot, so turn the pivot toward the move direction.
	if move_dir.length() > 0.05:
		var target_yaw := atan2(-move_dir.x, -move_dir.z)
		visual_pivot.rotation.y = lerp_angle(visual_pivot.rotation.y, target_yaw, 1.0 - exp(-turn_speed * delta))

	_update_animation(is_sprinting)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		try_interact()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and not GameManager.is_touch_device():
		# Clicking back into the window captures the mouse again.
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _setup_character() -> void:
	for gear_name in HIDDEN_GEAR:
		var gear := visual_pivot.find_child(gear_name, true, false)
		if gear is Node3D:
			(gear as Node3D).visible = false
	_fit_character_height()
	_animation_player = visual_pivot.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_play_animation(IDLE_ANIMATION)


## Scales the model so it matches the capsule (Knight.glb is about 2.3 units tall).
func _fit_character_height() -> void:
	var bounds := _visible_mesh_bounds(visual_pivot)
	if bounds.size.y > 0.2 and character_height > 0.2:
		var factor := character_height / bounds.size.y
		visual_pivot.scale = Vector3.ONE * factor


func _visible_mesh_bounds(root: Node3D) -> AABB:
	var result := AABB()
	var has_bounds := false
	var to_root := root.global_transform.affine_inverse()
	for child in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := child as MeshInstance3D
		if mesh_instance == null or not mesh_instance.is_visible_in_tree():
			continue
		var box := (to_root * mesh_instance.global_transform) * mesh_instance.get_aabb()
		if has_bounds:
			result = result.merge(box)
		else:
			result = box
			has_bounds = true
	return result


func _update_animation(is_sprinting: bool) -> void:
	var planar_speed := Vector2(velocity.x, velocity.z).length()
	var wanted := IDLE_ANIMATION
	if planar_speed > 0.35:
		wanted = RUN_ANIMATION if is_sprinting else WALK_ANIMATION
	if wanted != _current_animation:
		_play_animation(wanted)
	if _animation_player != null and (wanted == WALK_ANIMATION or wanted == RUN_ANIMATION):
		var base_speed := run_speed if is_sprinting else walk_speed
		_animation_player.speed_scale = clampf(planar_speed / maxf(base_speed, 0.1), 0.6, 1.5)


func _play_animation(animation_name: String) -> void:
	_current_animation = animation_name
	if _animation_player == null:
		return
	var resolved := animation_name
	if not _animation_player.has_animation(resolved):
		resolved = IDLE_ANIMATION if _animation_player.has_animation(IDLE_ANIMATION) else ""
	if resolved == "":
		return
	_animation_player.speed_scale = 1.0
	if _animation_player.current_animation != resolved or not _animation_player.is_playing():
		_animation_player.play(resolved, animation_blend)


## Called by the touch joystick every frame. Vector is in screen axes (x = right, y = down).
func set_touch_move(vector: Vector2) -> void:
	touch_move = vector.limit_length(1.0)


## Called by the touch RUN button (hold to sprint).
func set_touch_sprint(enabled: bool) -> void:
	touch_sprint = enabled


## Tries to use the object that the interaction sensor currently points at.
func try_interact() -> void:
	if interaction_system != null:
		interaction_system.try_interact()


## Prompt text for the HUD. Empty when there is nothing to use.
func get_interaction_prompt() -> String:
	if interaction_system != null:
		return interaction_system.get_prompt()
	return ""


func get_camera_controller() -> Node3D:
	return camera_rig


## Horizontal direction the character is facing.
func get_facing_direction() -> Vector3:
	var forward := -visual_pivot.global_transform.basis.z
	forward.y = 0.0
	if forward.length() < 0.01:
		return Vector3.FORWARD
	return forward.normalized()


## Name of the animation that the controller wants to play right now (used by tests).
func get_current_animation() -> String:
	return _current_animation


func has_animation_player() -> bool:
	return _animation_player != null
