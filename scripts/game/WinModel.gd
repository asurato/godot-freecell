class_name WinModel
extends RefCounted


# Returns true when all four home cells contain a King on top
# (i.e. all 13 cards of each suit have been moved home).
static func is_won(board: BoardModel) -> bool:
	for i in range(BoardModel.HOME_COUNT):
		if board.home_is_empty(i):
			return false
		if board.home_top(i).rank != CardModel.RANK_KING:
			return false
	return true
