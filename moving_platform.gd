extends AnimatableBody2D

@export var motion_axis := Vector2(0.0, -1.0)
@export var amplitude := 72.0
@export var period := 2.8
@export var phase := 0.0

var _base_position := Vector2.ZERO


func _ready() -> void:
	_base_position = position
	sync_to_physics = true


func _physics_process(_delta: float) -> void:
	if GameState.paused:
		return
	var elapsed := Time.get_ticks_msec() * 0.001
	var angle := elapsed * TAU / period + phase
	position = _base_position + motion_axis.normalized() * sin(angle) * amplitude
