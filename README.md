# THE LAST CREW

A Se7enverse Games Production.

An original 3D horror survival adventure game.

## Game Information
- Engine: Godot 4 (built and tested with Godot 4.8 stable; project features are set to 4.3 so a newer editor opens it without trouble)
- Programming Language: GDScript
- Renderer: Mobile
- Platforms: Android and Windows PC (orientation: sensor landscape)
- Camera: Third-person
- Genre: Horror, Survival, Adventure and Social Deduction
- Development Priority: Single-player story mode first.

## Story
A group of survivors awaken inside an abandoned underground research facility. Something has gone terribly wrong, and not everyone can be trusted.

## Development Status
**Foundation build v0.1.0** - first playable third-person foundation.

What works now:
- Main menu with New Game, Settings and Exit.
- Playable medical room connected to a corridor (walls, floor, ceiling, doors, medical bed, lab bench, supply cabinet, sink counter, stool, IV stand, chair, gurney, crates, debris, pipes, signs, flickering cold lights and red emergency lights).
- Third-person player: camera-relative movement, orbit camera with collision, walk and run, idle/walk/run animations from the character GLB, interaction with objects.
- Automatic sliding door between the room and the corridor, plus sealed doors that explain why they stay closed.
- Pause menu with Resume, Settings and Main Menu.
- Settings (look sensitivity, master volume, full screen on PC) saved to `user://settings.cfg`.
- Touch controls on Android (left joystick, right-side drag to look, USE, RUN, pause button). Keyboard, mouse and gamepad also work.
- Navigation mesh baked at level load from the real collision shapes. It connects the medical room and the corridor.

Not built yet (planned next): story campaign, save system, inventory, NPCs/AI, audio, Android export preset.

## Controls

| Action | Keyboard / Mouse | Gamepad | Touch (Android) |
| --- | --- | --- | --- |
| Move | W A S D or arrow keys | Left stick | Left joystick |
| Look | Mouse (click the window to capture) | Right stick | Drag on the right side of the screen |
| Run | Hold Shift | Hold RB | Hold RUN |
| Interact | E | X | USE |
| Pause | Esc | Start | Pause button (top right) |

## How to Open in Godot Android Editor

1. Install the **Godot 4 Android Editor** (4.3 or newer; this build was tested with 4.8 stable).
2. Get the project files onto the phone. Two easy ways:
   - In the GitHub app or browser, open this repository, choose **Code > Download ZIP**, then unpack it with a file manager (for example ZArchiver) to `/storage/emulated/0/GodotProjects/TheLastCrew`. The folder must contain `project.godot` directly.
   - Or clone the repository with a Git client on the phone.
3. Open the Godot Android Editor. In the Project Manager choose **Import**, then select `project.godot` inside the `TheLastCrew` folder. (If the editor asks for the project file, browse to `GodotProjects/TheLastCrew/project.godot`.)
4. Wait for the first import to finish (the character `Knight.glb` is imported once).
5. Press the **Play** button to run the project. The main scene is `scenes/main/MainMenu.tscn`. Press **NEW GAME** to enter the medical room.
6. To work on a scene, open it from the FileSystem dock, for example `scenes/environment/MedicalRoom.tscn` or `scenes/player/Player.tscn`.

Notes for the phone editor:
- The project uses the **Mobile** renderer and small textures, so it is light for a phone GPU.
- Exporting an APK needs Android export templates and a keystore on the phone. No export preset is included yet.

## Project Structure

```
project.godot                  Project settings (name, mobile renderer, landscape, input map, autoloads)
icon.svg                       Project icon
scenes/
  main/
    MainMenu.tscn              Title screen (New Game, Settings, Exit)
    GameWorld.tscn             Playable world: navigation region, room + corridor, player, HUD, pause menu
  player/
    Player.tscn                CharacterBody3D + character GLB + camera rig + interaction sensor
  environment/
    MedicalRoom.tscn           Medical room: structure, furniture, door, lights, interactables
    Corridor.tscn              Corridor: structure, pipes, signs, sealed doors, props, lights
  ui/
    HUD.tscn                   Prompt, message panel, touch controls
    PauseMenu.tscn             Pause overlay with Resume / Settings / Main Menu
    SettingsMenu.tscn          Settings overlay shared by main menu and pause menu
scripts/
  game/
    game_manager.gd            Autoload: settings, scene changes, message bus (GameManager)
    game_world.gd              Bakes the navigation mesh, wires HUD and pause menu
    main_menu.gd               Main menu logic
    pause_menu.gd              Pause / resume logic
    settings_menu.gd           Settings sliders and checkbox
    flicker_light.gd           Flicker for emergency and failing lights
  player/
    player_controller.gd       Third-person movement, walking/running, animation, interaction input
    camera_controller.gd       Orbit camera, mouse/touch/gamepad look, camera collision (SpringArm3D)
    interaction_system.gd      Finds the closest interactable and uses it
  interactions/
    interactable.gd            class_name Interactable: simple usable objects (prompt + message, optional one-time use)
    door.gd                    class_name Door: auto sliding door and sealed doors
  ui/
    hud.gd                     Interaction prompt, messages, HUD wiring
    touch_controls.gd          On-screen joystick and buttons for Android
assets/
  characters/kaykit_knight/    Knight.glb (CC0), licence and source notes
  environments/                (empty, for future environment assets)
  audio/                       (empty, for future audio assets)
resources/
  materials/                   20 shared StandardMaterial3D resources (.tres)
tests/
  smoke_test.tscn / .gd        Headless automated test of the foundation
```

## Running the Automated Test

From a terminal in the project folder (desktop Godot 4.x):

```
godot --headless --path . --fixed-fps 60 res://tests/smoke_test.tscn
```

The test loads the real scenes and checks 84 items: project settings and input map, scene loading and script attachment, menu buttons and settings, player floor contact, camera follow, camera collision, idle/walk/run animation, walk and sprint speed, touch joystick input, navigation mesh and room-to-corridor path, the sliding door, interaction messages, the pause menu, and the MainMenu -> New Game scene change. Exit code is 0 when every check passes.

## Character Asset

`assets/characters/kaykit_knight/Knight.glb` is from **KayKit - Character Pack: Adventurers (v1.0)** by Kay Lousberg, released under **CC0 1.0 Universal** (public domain). See `assets/characters/kaykit_knight/LICENSE.txt` and `SOURCE.txt`.

It is a stylised low-poly, rigged and animated human character (3.6 MB GLB, small gradient texture). It is not a finished realistic character. The controller hides the sword and shield meshes that ship in the GLB and scales the model to about 1.8 m. The game plays the `Idle`, `Walking_A` and `Running_A` animations from the GLB.
