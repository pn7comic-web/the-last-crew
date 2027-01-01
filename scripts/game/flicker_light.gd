extends OmniLight3D
## Flickers an emergency light. Attach to an OmniLight3D to sell the mood of
## an abandoned facility with failing power.

@export var base_energy := 1.5
@export var flicker_amount := 0.45
@export var flicker_speed := 7.0
@export var drop_out_period := 6.5
@export var time_offset := 0.0

var _time := 0.0


func _ready() -> void:
	_time = time_offset
	light_energy = base_energy


func _process(delta: float) -> void:
	_time += delta
	var wave := sin(_time * flicker_speed) * 0.5 + sin(_time * flicker_speed * 2.37 + 1.7) * 0.3 + sin(_time * flicker_speed * 0.41 + 0.3) * 0.2
	var factor := 1.0 - flicker_amount * (0.5 + 0.5 * wave)
	if drop_out_period > 0.0 and fmod(_time, drop_out_period) < 0.07:
		factor *= 0.12
	light_energy = maxf(base_energy * factor, 0.02)
