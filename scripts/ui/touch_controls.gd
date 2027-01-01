extends Control
## On-screen controls for touch devices (Android).
## Left part of the screen: movement joystick.
## Right part of the screen: drag to look around.
## Buttons: USE (interact), RUN (hold to sprint), and PAUSE in the top right.
## The controls are drawn in code so the HUD needs no extra textures.

signal pause_requested

const JOY_RADIUS := 86.0
const JOY_KNOB_RADIUS := 38.0
const JOY_DEADZONE := 0.12
const LOOK_ZONE_START := 0.42
const INTERACT_RADIUS := 56.0
const RUN_RADIUS := 44.0
const PAUSE_RADIUS := 30.0

## Show the touch controls on desktop too (useful when testing in the editor).
@export var force_show := false

var _player: Node = null
var _camera_rig: Node = null

var _joy_index := -1
var _joy_vector := Vector2.ZERO
var _look_index := -1
var _look_last := Vector2.ZERO
var _run_index := -1
var _interact_index := -1

var _joy_center := Vector2.ZERO
var _interact_center := Vector2.ZERO
var _run_center := Vector2.ZERO
var _pause_center := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = force_show or GameManager.is_touch_device()
	resized.connect(_update_layout)
	_update_layout()
	if visible:
		queue_redraw()


## Called by the HUD after the world is built.
func bind_player(player: Node) -> void:
	_player = player
	_camera_rig = null
	if player != null and player.has_method("get_camera_controller"):
		_camera_rig = player.get_camera_controller()


func _update_layout() -> void:
	_joy_center = Vector2(150.0, size.y - 170.0)
	_interact_center = Vector2(size.x - 118.0, size.y - 132.0)
	_run_center = Vector2(size.x - 240.0, size.y - 196.0)
	_pause_center = Vector2(size.x - 58.0, 58.0)
	queue_redraw()


func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var font: Font = ThemeDB.fallback_font

	# Movement joystick.
	draw_circle(_joy_center, JOY_RADIUS, Color(1.0, 1.0, 1.0, 0.06))
	draw_arc(_joy_center, JOY_RADIUS, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, 0.28), 2.0, true)
	var knob: Vector2 = _joy_center + _joy_vector * JOY_RADIUS
	draw_circle(knob, JOY_KNOB_RADIUS, Color(1.0, 1.0, 1.0, 0.2))
	draw_arc(knob, JOY_KNOB_RADIUS, 0.0, TAU, 40, Color(1.0, 1.0, 1.0, 0.5), 2.0, true)

	# Action buttons.
	_draw_button(font, _interact_center, INTERACT_RADIUS, "USE", _interact_index != -1)
	_draw_button(font, _run_center, RUN_RADIUS, "RUN", _run_index != -1)
	_draw_button(font, _pause_center, PAUSE_RADIUS, "II", false)


func _draw_button(font: Font, center: Vector2, radius: float, label: String, held: bool) -> void:
	var fill_alpha := 0.18 if held else 0.08
	draw_circle(center, radius, Color(1.0, 1.0, 1.0, fill_alpha))
	draw_arc(center, radius, 0.0, TAU, 40, Color(1.0, 1.0, 1.0, 0.55 if held else 0.32), 2.0, true)
	var font_size := 18
	var text_size: Vector2 = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	draw_string(font, center + Vector2(-text_size.x * 0.5, font_size * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1.0, 1.0, 1.0, 0.88))


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_touch_down(touch.index, touch.position)
		else:
			_touch_up(touch.index)
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _joy_index:
			_update_joystick(drag.position)
		elif drag.index == _look_index:
			var relative: Vector2 = drag.position - _look_last
			_look_last = drag.position
			if _camera_rig != null:
				_camera_rig.add_look_input(relative)


func _touch_down(index: int, point: Vector2) -> void:
	if point.distance_to(_pause_center) <= PAUSE_RADIUS * 1.4:
		pause_requested.emit()
		return
	if _player != null and point.distance_to(_interact_center) <= INTERACT_RADIUS * 1.3:
		_interact_index = index
		_player.try_interact()
		queue_redraw()
		return
	if _player != null and point.distance_to(_run_center) <= RUN_RADIUS * 1.35 and _run_index == -1:
		_run_index = index
		_player.set_touch_sprint(true)
		queue_redraw()
		return
	if point.x < size.x * LOOK_ZONE_START and _joy_index == -1:
		_joy_index = index
		_update_joystick(point)
		return
	if point.x >= size.x * LOOK_ZONE_START and _look_index == -1:
		_look_index = index
		_look_last = point


func _touch_up(index: int) -> void:
	if index == _joy_index:
		_joy_index = -1
		_joy_vector = Vector2.ZERO
		if _player != null:
			_player.set_touch_move(Vector2.ZERO)
		queue_redraw()
	elif index == _look_index:
		_look_index = -1
	elif index == _run_index:
		_run_index = -1
		if _player != null:
			_player.set_touch_sprint(false)
		queue_redraw()
	elif index == _interact_index:
		_interact_index = -1
		queue_redraw()


func _update_joystick(point: Vector2) -> void:
	var offset: Vector2 = (point - _joy_center) / JOY_RADIUS
	_joy_vector = offset.limit_length(1.0)
	if _joy_vector.length() < JOY_DEADZONE:
		_joy_vector = Vector2.ZERO
	if _player != null:
		_player.set_touch_move(_joy_vector)
	queue_redraw()
