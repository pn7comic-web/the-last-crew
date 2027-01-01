extends Control
## Settings overlay used by the main menu and the pause menu.
## Emits "closed" when the player leaves the overlay.

signal closed

@onready var _panel: Control = $Center/Panel
@onready var _sensitivity_slider: HSlider = $Center/Panel/VBox/SensitivityRow/SensitivitySlider
@onready var _sensitivity_value: Label = $Center/Panel/VBox/SensitivityRow/SensitivityValue
@onready var _volume_slider: HSlider = $Center/Panel/VBox/VolumeRow/VolumeSlider
@onready var _volume_value: Label = $Center/Panel/VBox/VolumeRow/VolumeValue
@onready var _fullscreen_row: Control = $Center/Panel/VBox/FullscreenRow
@onready var _fullscreen_check: CheckButton = $Center/Panel/VBox/FullscreenRow/FullscreenCheck
@onready var _back_button: Button = $Center/Panel/VBox/BackButton


func _ready() -> void:
	hide()
	_sensitivity_slider.value_changed.connect(_on_sensitivity_changed)
	_volume_slider.value_changed.connect(_on_volume_changed)
	_fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	_back_button.pressed.connect(close)


## Shows the overlay and fills it with the current values.
func open() -> void:
	_sensitivity_slider.set_value_no_signal(GameManager.look_sensitivity)
	_volume_slider.set_value_no_signal(GameManager.master_volume * 100.0)
	_fullscreen_check.set_pressed_no_signal(GameManager.fullscreen)
	_fullscreen_row.visible = not GameManager.is_touch_device()
	_refresh_values()
	show()
	_back_button.grab_focus()


func close() -> void:
	GameManager.save_settings()
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _on_sensitivity_changed(value: float) -> void:
	GameManager.set_look_sensitivity(value)
	_refresh_values()


func _on_volume_changed(value: float) -> void:
	GameManager.set_master_volume(value / 100.0)
	_refresh_values()


func _on_fullscreen_toggled(enabled: bool) -> void:
	GameManager.set_fullscreen(enabled)


func _refresh_values() -> void:
	_sensitivity_value.text = "%.2fx" % GameManager.look_sensitivity
	_volume_value.text = "%d%%" % int(round(GameManager.master_volume * 100.0))
