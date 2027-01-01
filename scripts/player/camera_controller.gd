extends Node3D
## Third-person orbit camera for THE LAST CREW.
## Attach to "CameraRig" (a child of the player). Yaw turns this node, pitch
## turns the SpringArm3D child. The SpringArm3D carries a sphere shape and
## pulls the Camera3D toward the player when a wall or prop is in the way,
## so the camera never ends up inside geometry.

@export var mouse_sensitivity := 0.0026
@export var touch_sensitivity := 0.006
@export var stick_sensitivity := 2.4
@export var min_pitch := -1.15
@export var max_pitch := 0.5
@export var start_pitch := -0.2
@export var smoothing := 16.0

@onready var spring_arm: SpringArm3D = $SpringArm3D

var _yaw := 0.0
var _pitch := -0.2
var _yaw_target := 0.0
var _pitch_target := -0.2


func _ready() -> void:
	add_to_group("camera_rig")
	_pitch = clampf(start_pitch, min_pitch, max_pitch)
	_pitch_target = _pitch
	_apply_rotation()
	# Never let the spring arm collide with the body it is attached to.
	var body := get_parent()
	if body is CollisionObject3D:
		spring_arm.add_excluded_object((body as CollisionObject3D).get_rid())


func _process(delta: float) -> void:
	var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if stick.length() > 0.18:
		_yaw_target -= stick.x * stick_sensitivity * delta
		_pitch_target = clampf(_pitch_target - stick.y * stick_sensitivity * delta, min_pitch, max_pitch)

	var weight := 1.0 - exp(-smoothing * delta)
	_yaw = lerpf(_yaw, _yaw_target, weight)
	_pitch = lerpf(_pitch, _pitch_target, weight)
	_apply_rotation()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var amount: float = mouse_sensitivity * GameManager.look_sensitivity
		_yaw_target -= event.relative.x * amount
		_pitch_target = clampf(_pitch_target - event.relative.y * amount, min_pitch, max_pitch)
		get_viewport().set_input_as_handled()


## Camera look input from touch drag. Positive x drags right, positive y drags down.
func add_look_input(relative: Vector2) -> void:
	var amount: float = touch_sensitivity * GameManager.look_sensitivity
	_yaw_target -= relative.x * amount
	_pitch_target = clampf(_pitch_target - relative.y * amount, min_pitch, max_pitch)


## Sets the camera yaw immediately (radians). Used at spawn and by tests.
func set_yaw(angle: float, instant := true) -> void:
	_yaw_target = angle
	if instant:
		_yaw = angle
		_apply_rotation()


func get_yaw() -> float:
	return _yaw_target


## Current distance between the camera and the pivot after collision. Smaller
## than the spring length when something blocks the view.
func get_arm_length() -> float:
	return spring_arm.get_hit_length()


func _apply_rotation() -> void:
	rotation = Vector3(0.0, _yaw, 0.0)
	spring_arm.rotation = Vector3(_pitch, 0.0, 0.0)
