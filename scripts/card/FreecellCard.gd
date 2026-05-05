@tool
class_name FreecellCard
extends Card

# Records the global mouse position at press time. If release happens within
# DRAG_THRESHOLD pixels of it, we treat the gesture as a click (not a drag) and
# skip the return-to-original tween so the user does not see the card briefly
# float back toward its source pile before a double-click handler kicks in.
const DRAG_THRESHOLD := 4.0

var _press_global_mouse: Vector2
var _was_dragged: bool = false


func _handle_mouse_pressed() -> void:
	_press_global_mouse = get_global_mouse_position()
	_was_dragged = false
	super._handle_mouse_pressed()


func _process(delta: float) -> void:
	super._process(delta)
	if current_state == DraggableObject.DraggableState.HOLDING:
		if get_global_mouse_position().distance_to(_press_global_mouse) > DRAG_THRESHOLD:
			_was_dragged = true


func return_card() -> void:
	# If a forward move (e.g. double-click → freecell) is already tweening to
	# a new destination, leave it alone — re-snapping or re-tweening "back to
	# original" would actually pull the card back to its source position
	# because original_destination updates only when that tween finishes.
	if is_moving_to_destination and not is_returning_to_original:
		return
	if not _was_dragged:
		_snap_to_original()
		return
	super.return_card()


func _snap_to_original() -> void:
	# Mirror enough of move()/_finish_move() to leave the object in IDLE at
	# its resting place without playing a tween.
	if move_tween and move_tween.is_valid():
		move_tween.kill()
		move_tween = null
	global_position = original_destination
	rotation = original_rotation
	is_moving_to_destination = false
	is_returning_to_original = false
	change_state(DraggableObject.DraggableState.IDLE)
