## 勝利判定をまとめた静的メソッド集。
class_name WinJudge

## 全ホームセルの最上段がKINGなら true。
static func is_won(board: BoardResource) -> bool:
	for i in BoardResource.HOME_COUNT:
		var top := BoardOps.home_top(board, i)
		if top == null or top.rank != CardResource.RANK_KING:
			return false
	return true
