extends Node
## Headless smoke test for THE LAST CREW foundation build.
##
## Run it from the project folder with:
##   godot --headless --path . --fixed-fps 60 res://tests/smoke_test.tscn
##
## It loads the real scenes, runs the real game loop and checks the core
## features: menu buttons, settings, player movement, walking/running
## animation, camera follow + collision, interaction, sliding/locked doors,
## pause menu, navigation mesh and the MainMenu -> New Game scene change.
## Exit code is 0 when every check passes.

var _checks := 0
var _failures: Array[String] = []
var _last_message := ""
var _message_count := 0


func _ready() -> void:
	GameManager.message_requested.connect(_on_message)
	await _run()
	print("")
	print("RESULT: %d checks, %d failed" % [_checks, _failures.size()])
	for failure in _failures:
		print("  FAILED: " + failure)
	get_tree().quit(0 if _failures.is_empty() else 1)


func _on_message(text: String) -> void:
	_last_message = text
	_message_count += 1


func check(condition: bool, label: String) -> void:
	_checks += 1
	if condition:
		print("PASS  " + label)
	else:
		print("FAIL  " + label)
		_failures.append(label)


func _wait_seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds, true).timeout


func _run() -> void:
	print("== 1. project settings and input map ==")
	check(ProjectSettings.get_setting("application/config/name") == "THE LAST CREW", "project name is THE LAST CREW")
	check(ProjectSettings.get_setting("rendering/renderer/rendering_method") == "mobile", "renderer is 'mobile'")
	check(int(ProjectSettings.get_setting("display/window/handheld/orientation")) == 4, "handheld orientation is sensor landscape")
	check(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/main/MainMenu.tscn", "main scene is MainMenu.tscn")
	for action in ["move_forward", "move_back", "move_left", "move_right", "sprint", "interact", "pause"]:
		check(InputMap.has_action(action) and InputMap.action_get_events(action).size() > 0, "input action '%s' exists with events" % action)
	check(get_node_or_null("/root/GameManager") != null, "GameManager autoload is present")

	print("== 2. scenes load and scripts are attached ==")
	for path in [
		"res://scenes/main/MainMenu.tscn",
		"res://scenes/main/GameWorld.tscn",
		"res://scenes/player/Player.tscn",
		"res://scenes/environment/MedicalRoom.tscn",
		"res://scenes/environment/Corridor.tscn",
		"res://scenes/ui/HUD.tscn",
		"res://scenes/ui/PauseMenu.tscn",
		"res://scenes/ui/SettingsMenu.tscn",
	]:
		check(load(path) is PackedScene, "loads " + path)

	var player_scene: PackedScene = load("res://scenes/player/Player.tscn")
	var player_probe = player_scene.instantiate()
	check(_script_is(player_probe, "player_controller.gd"), "player_controller.gd is attached to the Player root")
	check(_script_is(player_probe.get_node("CameraRig"), "camera_controller.gd"), "camera_controller.gd is attached to CameraRig")
	check(_script_is(player_probe.get_node("InteractionSystem"), "interaction_system.gd"), "interaction_system.gd is attached to InteractionSystem")
	player_probe.free()

	var menu_scene: PackedScene = load("res://scenes/main/MainMenu.tscn")
	var menu_probe = menu_scene.instantiate()
	check(_script_is(menu_probe, "main_menu.gd"), "main_menu.gd is attached to the MainMenu root")
	menu_probe.free()

	print("== 3. main menu: New Game / Settings / Exit ==")
	var menu = menu_scene.instantiate()
	add_child(menu)
	await get_tree().process_frame
	var new_game_button: Button = menu.find_child("NewGameButton", true, false)
	var settings_button: Button = menu.find_child("SettingsButton", true, false)
	var exit_button: Button = menu.find_child("ExitButton", true, false)
	check(new_game_button != null and new_game_button.text == "NEW GAME", "New Game button exists")
	check(settings_button != null and settings_button.text == "SETTINGS", "Settings button exists")
	check(exit_button != null and exit_button.text == "EXIT", "Exit button exists")
	var settings_menu: Control = menu.find_child("SettingsMenu", true, false)
	check(settings_menu != null and not settings_menu.visible, "settings overlay starts hidden")
	settings_button.pressed.emit()
	await get_tree().process_frame
	check(settings_menu.visible, "Settings button opens the settings overlay")
	var sens_slider: HSlider = settings_menu.find_child("SensitivitySlider", true, false)
	var vol_slider: HSlider = settings_menu.find_child("VolumeSlider", true, false)
	check(sens_slider != null and vol_slider != null, "settings sliders exist")
	sens_slider.value = 1.5
	check(is_equal_approx(GameManager.look_sensitivity, 1.5), "sensitivity slider changes GameManager.look_sensitivity")
	vol_slider.value = 60.0
	check(is_equal_approx(GameManager.master_volume, 0.6), "volume slider changes GameManager.master_volume")
	var back_button: Button = settings_menu.find_child("BackButton", true, false)
	back_button.pressed.emit()
	await get_tree().process_frame
	check(not settings_menu.visible, "Back button closes the settings overlay")
	check(FileAccess.file_exists("user://settings.cfg"), "settings are saved to user://settings.cfg")
	GameManager.set_look_sensitivity(1.0)
	GameManager.set_master_volume(0.8)
	GameManager.save_settings()
	menu.queue_free()
	await get_tree().process_frame

	print("== 4. game world, player and camera ==")
	var world_scene: PackedScene = load("res://scenes/main/GameWorld.tscn")
	var world = world_scene.instantiate()
	add_child(world)
	for i in 10:
		await get_tree().physics_frame
	var player: CharacterBody3D = world.get_node("Player")
	check(player.is_in_group("player"), "Player is in the 'player' group")
	check(player.is_on_floor(), "player lands on the room floor")
	check(absf(player.global_position.y) < 0.15, "player stands at floor level (y=%.3f)" % player.global_position.y)
	var cam_rig = player.get_camera_controller()
	var camera: Camera3D = cam_rig.get_node("SpringArm3D/Camera3D")
	check(camera.current, "third-person Camera3D is the current camera")
	var rel: Vector3 = camera.global_position - player.global_position
	check(rel.z > 1.0 and camera.global_position.y > player.global_position.y + 0.9, "camera follows behind and above the player (offset=%s)" % str(rel))
	check(player.has_animation_player(), "AnimationPlayer was found inside Knight.glb")
	check(player.get_current_animation() == "Idle", "idle animation plays at start")
	var pivot: Node3D = player.visual_pivot
	check(pivot.scale.y > 0.45 and pivot.scale.y < 1.05, "character model scaled to about 1.8 m (scale=%.3f)" % pivot.scale.y)
	var gear = pivot.find_child("1H_Sword", true, false)
	check(gear == null or not (gear as Node3D).visible, "weapon meshes from the GLB are hidden")
	check(_count_interactables(world) >= 5, "interactable objects exist in the world (%d)" % _count_interactables(world))

	print("== 5. navigation ==")
	var nav_region: NavigationRegion3D = world.get_node("Navigation")
	for i in 4:
		await get_tree().physics_frame
	var navmesh: NavigationMesh = nav_region.navigation_mesh
	var polygon_count := navmesh.get_polygon_count() if navmesh != null else 0
	check(polygon_count > 30, "navigation mesh is baked (%d polygons)" % polygon_count)
	var map: RID = nav_region.get_navigation_map()
	var room_point: Vector3 = NavigationServer3D.map_get_closest_point(map, Vector3(-0.6, 0.0, -0.7))
	check(room_point.distance_to(Vector3(-0.6, 0.0, -0.7)) < 0.6, "navigation space exists in the medical room (%s)" % str(room_point))
	var corridor_point: Vector3 = NavigationServer3D.map_get_closest_point(map, Vector3(0.0, 0.0, 11.0))
	check(corridor_point.distance_to(Vector3(0.0, 0.0, 11.0)) < 0.6, "navigation space exists in the corridor (%s)" % str(corridor_point))
	var path: PackedVector3Array = NavigationServer3D.map_get_path(map, Vector3(-0.6, 0.0, -0.7), Vector3(0.0, 0.0, 12.6), true)
	var reaches := path.size() > 1 and path[path.size() - 1].distance_to(Vector3(0.0, 0.0, 12.6)) < 0.8
	check(reaches, "navigation path connects the medical room to the far corridor (%d points)" % path.size())

	print("== 6. movement, sprint and animation ==")
	var spawn_position: Vector3 = player.global_position
	Input.action_press("move_forward")
	await _wait_seconds(0.5)
	var after_forward: Vector3 = player.global_position
	check(after_forward.z < spawn_position.z - 0.4, "forward input moves the player north (z %.2f -> %.2f)" % [spawn_position.z, after_forward.z])
	check(player.get_current_animation() == "Walking_A", "walk animation plays while moving (anim=%s)" % player.get_current_animation())
	var walk_speed_now := Vector2(player.velocity.x, player.velocity.z).length()
	check(walk_speed_now > 1.5 and walk_speed_now < 3.0, "walk speed is about 2.4 m/s (%.2f)" % walk_speed_now)
	Input.action_release("move_forward")
	await _wait_seconds(0.4)
	Input.action_press("move_back")
	Input.action_press("sprint")
	await _wait_seconds(0.6)
	var run_speed_now := Vector2(player.velocity.x, player.velocity.z).length()
	check(player.global_position.z > after_forward.z + 0.8, "back input moves the player toward the corridor door")
	check(run_speed_now > 3.6, "sprint is faster than walk (%.2f m/s)" % run_speed_now)
	check(player.get_current_animation() == "Running_A", "run animation plays while sprinting (anim=%s)" % player.get_current_animation())
	Input.action_release("move_back")
	Input.action_release("sprint")
	await _wait_seconds(0.6)
	check(Vector2(player.velocity.x, player.velocity.z).length() < 0.3, "player stops when input is released")
	check(player.get_current_animation() == "Idle", "idle animation returns after stopping")
	# Touch joystick path (Android)
	var before_touch_z: float = player.global_position.z
	player.set_touch_move(Vector2(0.0, -1.0))
	await _wait_seconds(0.4)
	player.set_touch_move(Vector2.ZERO)
	check(player.global_position.z < before_touch_z - 0.3, "touch joystick vector moves the player")
	await _wait_seconds(0.5)

	print("== 7. sliding door between room and corridor ==")
	var door: Door = world.get_node("Navigation/MedicalRoom/Doors/RoomDoor")
	var door_collision: CollisionShape3D = door.get_node("CollisionShape3D")
	check(not door.locked and not door.is_open, "room door starts closed and unlocked (auto door)")
	check(door_collision.disabled, "room door collision is off at start, so the navigation mesh sees an open doorway")
	player.global_position = Vector3(0.0, 0.05, 2.6)
	player.velocity = Vector3.ZERO
	await _wait_seconds(1.0)
	check(door.is_open, "room door opens when the player approaches")
	check(door.position.x > 1.0, "door panel slides sideways (x=%.2f)" % door.position.x)
	Input.action_press("move_back")
	await _wait_seconds(1.0)
	Input.action_release("move_back")
	await _wait_seconds(0.2)
	check(player.global_position.z > 4.2, "player walks through the open doorway into the corridor (z=%.2f)" % player.global_position.z)
	player.global_position = Vector3(0.0, 0.05, 6.6)
	player.velocity = Vector3.ZERO
	await _wait_seconds(1.9)
	check(not door.is_open and door.position.x < 0.05, "room door closes again after the player leaves")
	check(not door_collision.disabled, "closed door collision is back on")

	print("== 8. object interaction ==")
	var med_log: Area3D = world.get_node("Navigation/MedicalRoom/Furniture/MedicalBed/MedLog")
	check(med_log.is_in_group("interactable"), "MedLog is in the interactable group")
	player.global_position = Vector3(1.25, 0.05, -1.2)
	player.velocity = Vector3.ZERO
	await _wait_seconds(0.4)
	check(player.get_interaction_prompt() == "Read medical log", "prompt appears near the medical log ('%s')" % player.get_interaction_prompt())
	_last_message = ""
	var used: bool = player.interaction_system.try_interact()
	await get_tree().process_frame
	check(used and _last_message.contains("LOG 04"), "using the medical log posts its message")
	check(world.get_node("HUD/MessagePanel").visible and world.get_node("HUD/MessagePanel/MessageLabel").text.contains("LOG 04"), "HUD shows the interaction message")
	await _wait_seconds(0.3)
	check(player.get_interaction_prompt() == "", "one-time interactable gives no prompt after use")

	var end_door: Door = world.get_node("Navigation/Corridor/Doors/EndDoor")
	check(end_door.locked, "corridor end door is locked")
	player.global_position = Vector3(0.0, 0.05, 12.9)
	player.velocity = Vector3.ZERO
	await _wait_seconds(0.4)
	check(player.get_interaction_prompt() == "Try door", "sealed door shows a prompt ('%s')" % player.get_interaction_prompt())
	_last_message = ""
	player.interaction_system.try_interact()
	await get_tree().process_frame
	check(_last_message.contains("sealed") and not end_door.is_open, "sealed door stays closed and posts a message")

	print("== 9. camera collision ==")
	cam_rig.set_yaw(0.0)
	player.global_position = Vector3(2.0, 0.05, -1.9)
	player.velocity = Vector3.ZERO
	await _wait_seconds(0.3)
	var free_length: float = cam_rig.get_arm_length()
	check(free_length > 3.4, "camera arm is at full length in open space (%.2f m)" % free_length)
	player.global_position = Vector3(-2.0, 0.05, 2.5)
	player.velocity = Vector3.ZERO
	await _wait_seconds(0.3)
	var blocked_length: float = cam_rig.get_arm_length()
	check(blocked_length < 1.6 and blocked_length > 0.1, "camera arm shortens near the south wall (%.2f m)" % blocked_length)

	print("== 10. pause menu ==")
	var pause_menu = world.get_node("PauseMenu")
	pause_menu.pause()
	await get_tree().process_frame
	check(get_tree().paused and pause_menu.is_paused(), "pause() pauses the scene tree")
	check(pause_menu.get_node("Root").visible, "pause overlay is visible")
	check(pause_menu.get_node("Root/Center/Panel/VBox/ResumeButton") != null, "pause menu has a Resume button")
	check(pause_menu.get_node("Root/Center/Panel/VBox/SettingsButton") != null, "pause menu has a Settings button")
	check(pause_menu.get_node("Root/Center/Panel/VBox/MainMenuButton") != null, "pause menu has a Main Menu button")
	var position_before_pause: Vector3 = player.global_position
	Input.action_press("move_forward")
	await _wait_seconds(0.3)
	check(player.global_position.distance_to(position_before_pause) < 0.01, "player does not move while paused")
	Input.action_release("move_forward")
	pause_menu.resume()
	await get_tree().process_frame
	check(not get_tree().paused and not pause_menu.get_node("Root").visible, "resume() unpauses and hides the overlay")

	world.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame

	print("== 11. menu -> New Game flow ==")
	get_tree().current_scene = null
	var menu2 = menu_scene.instantiate()
	add_child(menu2)
	await get_tree().process_frame
	var new_game: Button = menu2.find_child("NewGameButton", true, false)
	new_game.pressed.emit()
	for i in 14:
		await get_tree().process_frame
	var current: Node = get_tree().current_scene
	check(current != null and current.name == "GameWorld", "New Game button loads GameWorld.tscn (%s)" % (str(current.name) if current != null else "null"))
	if current != null and current.name == "GameWorld":
		await _wait_seconds(0.4)
		var loaded_player = current.get_node_or_null("Player")
		check(loaded_player != null and loaded_player.is_on_floor(), "player in the loaded GameWorld stands on the floor")
		check(current.get_node_or_null("Navigation").navigation_mesh.get_polygon_count() > 30, "navigation mesh is baked in the loaded GameWorld")
		current.queue_free()
		await get_tree().process_frame
	menu2.queue_free()


func _script_is(node: Object, script_name: String) -> bool:
	if node == null:
		return false
	var script: Script = node.get_script() as Script
	return script != null and script.resource_path.ends_with(script_name)


func _count_interactables(root: Node) -> int:
	var count := 0
	for node in root.find_children("*", "Area3D", true, false):
		if node.is_in_group("interactable"):
			count += 1
	return count
