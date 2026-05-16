## HistoryResource のアンドゥ／リドゥ操作をまとめた静的メソッド集。
class_name HistoryOps

## 1アクション分の moves を undo_stack に積み、redo_stack をクリアする。
static func push(history: HistoryResource, moves: Array[MoveResource]) -> void:
	history.undo_stack.append(moves)
	history.redo_stack.clear()


## undo を実行し、逆適用した moves を返す。undo_stack が空なら空配列。
static func undo(board: BoardResource, history: HistoryResource) -> Array[MoveResource]:
	if history.undo_stack.is_empty():
		return []
	var moves: Array[MoveResource] = history.undo_stack.pop_back()
	if moves.size() == 1:
		Mover.revert_single(board, moves[0])
	else:
		Mover.revert_multi(board, moves)
	history.redo_stack.append(moves)
	return moves

## redo を実行し、再適用した moves を返す。redo_stack が空なら空配列。
static func redo(board: BoardResource, history: HistoryResource) -> Array[MoveResource]:
	if history.redo_stack.is_empty():
		return []
	var moves: Array[MoveResource] = history.redo_stack.pop_back()
	if moves.size() == 1:
		Mover.apply_single(board, moves[0].from, moves[0].to)
	else:
		Mover.apply_multi_from_moves(board, moves)
	history.undo_stack.append(moves)
	return moves

## undo/redo スタックを両方クリアする。
static func clear(history: HistoryResource) -> void:
	history.undo_stack.clear()
	history.redo_stack.clear()

## undo_stack に積みがあれば true。
static func can_undo(history: HistoryResource) -> bool:
	return not history.undo_stack.is_empty()

## redo_stack に積みがあれば true。
static func can_redo(history: HistoryResource) -> bool:
	return not history.redo_stack.is_empty()
