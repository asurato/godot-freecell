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


# 直近に push されたグループを `board` 上で巻き戻す。そのグループは redo スタックへ積む。
# 巻き戻したグループを返す。何も戻すものがなければ null を返す。
func undo(board: BoardModel) -> MoveGroupModel:
	if _undo_stack.is_empty():
		return null
	var group: MoveGroupModel = _undo_stack.pop_back()
	# 各単発移動を逆順に巻き戻す。
	for i in range(group.moves.size() - 1, -1, -1):
		MoverModel.revert_single(board, group.moves[i])
	_redo_stack.append(group)
	return group


# 直近にアンドゥしたグループを `board` 上で再適用する。そのグループは undo スタックへ戻す。
# 再適用したグループを返す。何もやり直すものがなければ null を返す。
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
