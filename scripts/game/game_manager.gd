extends Node
## Global game manager for THE LAST CREW. Autoloaded as "GameManager".
## It owns player settings (saved to user://settings.cfg), scene changes and the
## on-screen message bus that interactables use to talk to the HUD.

signal message_requested(text: String)
signal settings_changed

const SETTINGS_PATH := "user://settings.cfg"
const MAIN_MENU_SCENE := "res://scenes/main/MainMenu.tscn"
const GAME_WORLD_SCENE := "res://scenes/main/GameWorld.tscn"

var look_sensitivity := 1.0
var master_volume := 0.8
var fullscreen := false

var _touch_device := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_touch_device = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	_load_settings()
	_apply_settings()


## True on Android phones and tablets. False on desktop PCs.
func is_touch_device() -> bool:
	return _touch_device


func set_look_sensitivity(value: float) -> void:
	look_sensitivity = clampf(value, 0.25, 3.0)
	settings_changed.emit()


func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	_apply_audio()
	settings_changed.emit()


func set_fullscreen(enabled: bool) -> void:
	fullscreen = enabled
	_apply_display()
	settings_changed.emit()


func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("controls", "look_sensitivity", look_sensitivity)
	config.set_value("audio", "master_volume", master_volume)
	config.set_value("display", "fullscreen", fullscreen)
	config.save(SETTINGS_PATH)


## Loads the game world from scratch. Used by the New Game button.
func start_new_game() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(GAME_WORLD_SCENE)


## Leaves the current game and returns to the title screen.
func go_to_main_menu() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func quit_game() -> void:
	save_settings()
	get_tree().quit()


## Shows a short message on the HUD (used by interactables and doors).
func post_message(text: String) -> void:
	if text != "":
		message_requested.emit(text)


func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	look_sensitivity = clampf(float(config.get_value("controls", "look_sensitivity", 1.0)), 0.25, 3.0)
	master_volume = clampf(float(config.get_value("audio", "master_volume", 0.8)), 0.0, 1.0)
	fullscreen = bool(config.get_value("display", "fullscreen", false))


func _apply_settings() -> void:
	_apply_audio()
	_apply_display()


func _apply_audio() -> void:
	var bus := AudioServer.get_bus_index("Master")
	if bus < 0:
		return
	AudioServer.set_bus_mute(bus, master_volume <= 0.001)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(master_volume, 0.001)))


func _apply_display() -> void:
	# Fullscreen is a desktop (Windows) option. Android is always fullscreen.
	if _touch_device:
		return
	var is_fullscreen := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if fullscreen and not is_fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif not fullscreen and is_fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
