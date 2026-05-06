class_name WinModel
extends RefCounted


# 4 つのホームセルすべてで一番上が K になっているとき true を返す
# （つまり各スートの 13 枚がすべてホームへ送られている状態）。
static func is_won(board: BoardModel) -> bool:
	for i in range(BoardModel.HOME_COUNT):
		if board.home_is_empty(i):
			return false
		if board.home_top(i).rank != CardModel.RANK_KING:
			return false
	return true
