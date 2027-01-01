extends CanvasLayer
## Pause menu shown on top of the game world (scenes/ui/PauseMenu.tscn).
## The layer keeps processing while the scene tree is paused, so the
## pause action can always open and close it.

signal paused
signal resumed

@onready var _root: Control = $Root
@onready var _menu_panel: Control = $Root/Center/Panel
@onready var _resume_button: Button = $Root/Center/Panel/VBox/ResumeButton
@onready var _settings_button: Button = $Root/Center/Panel/VBox/SettingsButton
@onready var _main_menu_button: Button = $Root/Center/Panel/VBox/MainMenuButton
@onready var _settings_menu: Control = $Root/SettingsMenu


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root.hide()
	_resume_button.pressed.connect(resume)
	_settings_button.pressed.connect(_on_settings_pressed)
	_main_menu_button.pressed.connect(_on_main_menu_pressed)
	_settings_menu.closed.connect(_on_settings_closed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		# When the settings overlay is open, SettingsMenu closes itself.
		if _settings_menu.visible:
			return
		get_viewport().set_input_as_handled()
		if is_paused():
			resume()
		else:
			pause()


func is_paused() -> bool:
	return get_tree().paused


func pause() -> void:
	if is_paused():
		return
	get_tree().paused = true
	_root.show()
	_menu_panel.show()
	_settings_menu.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_resume_button.grab_focus()
	paused.emit()


func resume() -> void:
	if not is_paused():
		return
	get_tree().paused = false
	_root.hide()
	_settings_menu.hide()
	if not GameManager.is_touch_device():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	resumed.emit()


func _on_settings_pressed() -> void:
	_menu_panel.hide()
	_settings_menu.open()


func _on_settings_closed() -> void:
	_menu_panel.show()
	_settings_button.grab_focus()


func _on_main_menu_pressed() -> void:
	GameManager.go_to_main_menu()
