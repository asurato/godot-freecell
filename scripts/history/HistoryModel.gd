class_name HistoryModel
extends RefCounted

var _undo_stack: Array = []
var _redo_stack: Array = []


func push(group: MoveGroupModel) -> void:
	if group == null or group.is_empty():
		return
	_undo_stack.append(group)
	_redo_stack.clear()


func can_undo() -> bool:
	return not _undo_stack.is_empty()


func can_redo() -> bool:
	return not _redo_stack.is_empty()


# Reverts the last pushed group on `board`. Pushes that group onto the redo
# stack. Returns the group reverted, or null if there's nothing to undo.
func undo(board: BoardModel) -> MoveGroupModel:
	if _undo_stack.is_empty():
		return null
	var group: MoveGroupModel = _undo_stack.pop_back()
	# Revert moves in reverse order.
	for i in range(group.moves.size() - 1, -1, -1):
		MoverModel.revert_single(board, group.moves[i])
	_redo_stack.append(group)
	return group


# Re-applies the last undone group on `board`. Pushes it back onto the undo
# stack. Returns the group reapplied, or null if there's nothing to redo.
func redo(board: BoardModel) -> MoveGroupModel:
	if _redo_stack.is_empty():
		return null
	var group: MoveGroupModel = _redo_stack.pop_back()
	for m in group.moves:
		MoverModel.apply_single(board, m.from, m.to)
	_undo_stack.append(group)
	return group


func clear() -> void:
	_undo_stack.clear()
	_redo_stack.clear()


func undo_depth() -> int:
	return _undo_stack.size()


func redo_depth() -> int:
	return _redo_stack.size()
