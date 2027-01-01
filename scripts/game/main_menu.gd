extends Control
## Title screen controller (scenes/main/MainMenu.tscn).

@onready var _menu_box: Control = $Margin/Layout/Buttons
@onready var _new_game_button: Button = $Margin/Layout/Buttons/NewGameButton
@onready var _settings_button: Button = $Margin/Layout/Buttons/SettingsButton
@onready var _exit_button: Button = $Margin/Layout/Buttons/ExitButton
@onready var _settings_menu: Control = $SettingsMenu


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	_new_game_button.pressed.connect(_on_new_game_pressed)
	_settings_button.pressed.connect(_on_settings_pressed)
	_exit_button.pressed.connect(_on_exit_pressed)
	_settings_menu.closed.connect(_on_settings_closed)
	_settings_menu.hide()
	_new_game_button.grab_focus()


func _on_new_game_pressed() -> void:
	GameManager.start_new_game()


func _on_settings_pressed() -> void:
	_menu_box.hide()
	_settings_menu.open()


func _on_settings_closed() -> void:
	_menu_box.show()
	_settings_button.grab_focus()


func _on_exit_pressed() -> void:
	GameManager.quit_game()
