class_name MoverModel
extends RefCounted


# Applies a single-card move to the board (no legality check — caller must verify).
# Returns a MoveModel describing what was moved.
static func apply_single(board: BoardModel, from: ZoneRefModel, to: ZoneRefModel) -> MoveModel:
	var card := _take(board, from)
	_place(board, to, card)
	return MoveModel.new(card, from, to)


# Inverse of apply_single. Used by undo.
static func revert_single(board: BoardModel, move: MoveModel) -> void:
	# Take the card off the destination and put it back on the source.
	var card := _take(board, move.to)
	_place(board, move.from, card)


static func _take(board: BoardModel, ref: ZoneRefModel) -> CardModel:
	match ref.zone:
		BoardModel.Zone.TABLEAU:
			return board.tableau_pop(ref.index)
		BoardModel.Zone.FREE:
			var c := board.free_get(ref.index)
			board.free_clear(ref.index)
			return c
		BoardModel.Zone.HOME:
			return board.home_pop(ref.index)
	return null


static func _place(board: BoardModel, ref: ZoneRefModel, card: CardModel) -> void:
	match ref.zone:
		BoardModel.Zone.TABLEAU:
			board.tableau_push(ref.index, card)
		BoardModel.Zone.FREE:
			board.free_set(ref.index, card)
		BoardModel.Zone.HOME:
			board.home_push(ref.index, card)
