class_name RuleJudgeModel
extends RefCounted


# Decides legality of moving a single card from `from` to `to` on `board`.
# Multi-card moves are handled in a separate model (capacity + run validation).
static func is_legal_single(board: BoardModel, from: ZoneRefModel, to: ZoneRefModel) -> bool:
	if from == null or to == null or board == null:
		return false
	if from.zone == to.zone and from.index == to.index:
		return false

	var card := _peek_top(board, from)
	if card == null:
		return false

	# Source restrictions
	if from.zone == BoardModel.Zone.HOME:
		# Spec §2.3.4: cards in home cells cannot be moved out.
		return false

	# Destination rules
	match to.zone:
		BoardModel.Zone.TABLEAU:
			return _can_drop_on_tableau(board, to.index, card)
		BoardModel.Zone.FREE:
			return _can_drop_on_free(board, to.index)
		BoardModel.Zone.HOME:
			return _can_drop_on_home(board, to.index, card)
	return false


static func _peek_top(board: BoardModel, ref: ZoneRefModel) -> CardModel:
	match ref.zone:
		BoardModel.Zone.TABLEAU:
			return board.tableau_top(ref.index)
		BoardModel.Zone.FREE:
			return board.free_get(ref.index)
		BoardModel.Zone.HOME:
			return board.home_top(ref.index)
	return null


static func _can_drop_on_tableau(board: BoardModel, col: int, card: CardModel) -> bool:
	if board.tableau_is_empty(col):
		return true
	var top := board.tableau_top(col)
	# card must be one less than top, and opposite color.
	return card.is_one_less_than(top) and card.is_opposite_color(top)


static func _can_drop_on_free(board: BoardModel, idx: int) -> bool:
	return board.free_is_empty(idx)


static func _can_drop_on_home(board: BoardModel, idx: int, card: CardModel) -> bool:
	if board.home_is_empty(idx):
		return card.rank == CardModel.RANK_ACE
	var top := board.home_top(idx)
	# Same suit, ascending by 1.
	return card.suit == top.suit and top.is_one_less_than(card)
