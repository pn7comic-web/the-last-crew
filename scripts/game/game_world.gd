extends Node3D
## Root of the playable world (scenes/main/GameWorld.tscn).
## Bakes the navigation mesh at load and connects the HUD to the player.

@onready var navigation: NavigationRegion3D = $Navigation
@onready var player: CharacterBody3D = $Player
@onready var hud: CanvasLayer = $HUD
@onready var pause_menu: CanvasLayer = $PauseMenu


func _ready() -> void:
	hud.bind_player(player)
	hud.pause_requested.connect(_on_pause_requested)
	_bake_navigation()


func _on_pause_requested() -> void:
	pause_menu.pause()


## Builds the navigation mesh from the collision shapes under "Navigation".
## The sliding room door has its collision disabled at start, so the mesh
## connects the medical room and the corridor.
func _bake_navigation() -> void:
	if navigation.navigation_mesh == null:
		navigation.navigation_mesh = NavigationMesh.new()
	navigation.bake_navigation_mesh(false)
