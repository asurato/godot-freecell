class_name SessionStatsModel
extends RefCounted

var elapsed_seconds: float = 0.0
var moves: int = 0
var _running: bool = false


# Reset to a fresh game state.
func reset() -> void:
	elapsed_seconds = 0.0
	moves = 0
	_running = false


# Advance the timer. No-op when not running.
func tick(delta: float) -> void:
	if _running:
		elapsed_seconds += delta


# Record one user-level move. The timer starts on the first call.
# Aborted by spec: undo never decrements moves.
func record_move() -> void:
	moves += 1
	if not _running:
		_running = true


# Stop the timer (e.g. on win). Idempotent.
func stop() -> void:
	_running = false


func is_running() -> bool:
	return _running


# Format elapsed time as MM:SS, or H:MM:SS once it crosses an hour.
func format_elapsed() -> String:
	var total := int(elapsed_seconds)
	var hours := total / 3600
	var minutes := (total % 3600) / 60
	var seconds := total % 60
	if hours > 0:
		return "%d:%02d:%02d" % [hours, minutes, seconds]
	return "%02d:%02d" % [minutes, seconds]
