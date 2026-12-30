extends Node

## Deterministic Simulation Clock for Sailing Sim
## Tracks simulation time, physics ticks, and time scaling independent of system wall clock.

signal sim_tick(current_sim_time: float, delta_sim_time: float)
signal time_scale_changed(new_scale: float)
signal sim_paused(is_paused: bool)

## Deterministic accumulated simulation time in seconds
@export var sim_time: float = 0.0

## Multiplier on simulation time progression (1.0 = real-time, 0.5 = half speed, etc.)
@export var time_scale: float = 1.0:
	set(value):
		var clamped: float = maxf(0.0, value)
		if not is_equal_approx(time_scale, clamped):
			time_scale = clamped
			time_scale_changed.emit(time_scale)

## Total number of physics ticks simulated
var tick_count: int = 0

## Whether simulation clock advancement is paused
var paused: bool = false:
	set(value):
		if paused != value:
			paused = value
			sim_paused.emit(paused)


func _physics_process(delta: float) -> void:
	if paused:
		return
	var sim_delta: float = delta * time_scale
	sim_time += sim_delta
	tick_count += 1
	sim_tick.emit(sim_time, sim_delta)


func set_time_scale(new_scale: float) -> void:
	time_scale = new_scale


func pause() -> void:
	paused = true


func resume() -> void:
	paused = false


func toggle_pause() -> void:
	paused = not paused


func reset(new_sim_time: float = 0.0) -> void:
	sim_time = new_sim_time
	tick_count = 0
