extends CanvasLayer
## In-game HUD: interaction prompt, short messages and the touch controls.
## Lives in scenes/ui/HUD.tscn and is wired to the player by game_world.gd.

signal pause_requested

@onready var _prompt_panel: PanelContainer = $PromptPanel
@onready var _prompt_label: Label = $PromptPanel/PromptLabel
@onready var _message_panel: PanelContainer = $MessagePanel
@onready var _message_label: Label = $MessagePanel/MessageLabel
@onready var _message_timer: Timer = $MessageTimer
@onready var _touch_controls: Control = $TouchControls

var _player: Node = null
var _last_prompt := ""


func _ready() -> void:
	_prompt_panel.hide()
	_message_panel.hide()
	_message_timer.timeout.connect(_message_panel.hide)
	GameManager.message_requested.connect(_on_message_requested)
	_touch_controls.pause_requested.connect(_on_touch_pause_pressed)


## Called by game_world.gd after the world is built.
func bind_player(player: Node) -> void:
	_player = player
	_touch_controls.bind_player(player)


func _process(_delta: float) -> void:
	var prompt := ""
	if _player != null and is_instance_valid(_player):
		prompt = str(_player.get_interaction_prompt())
	if prompt == _last_prompt:
		return
	_last_prompt = prompt
	if prompt == "":
		_prompt_panel.hide()
	else:
		# Keyboard hint on desktop. Touch players press the USE button.
		_prompt_label.text = prompt if GameManager.is_touch_device() else "[E]  " + prompt
		_prompt_panel.show()


func _on_message_requested(text: String) -> void:
	_message_label.text = text
	_message_panel.show()
	_message_timer.start()


func _on_touch_pause_pressed() -> void:
	pause_requested.emit()
