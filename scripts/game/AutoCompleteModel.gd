class_name AutoCompleteModel
extends RefCounted


# Returns true if every remaining card on the board can be sent to a home
# cell in some order — specifically, when:
#   - every non-empty tableau column's top card is the next-rank card of the
#     home cell with that suit, OR
#   - every free-cell card likewise has a home cell ready to accept it
# in such a way that all 52 cards reach home with no further player decisions.
#
# Practical sufficient condition (per spec §3.5): the entire remaining state
# can be drained by repeatedly sending the lowest-rank acceptable top.
static func is_eligible(board: BoardModel) -> bool:
	# Trivial: already won.
	if WinModel.is_won(board):
		return false  # already done — nothing to plan
	# Eligibility = the planner can produce a sequence that ends in a win.
	# We compute the plan; if non-empty and reaches a won state, eligible.
	var plan := plan(board)
	if plan.is_empty():
		return false
	# Verify by applying on a clone.
	var clone := board.clone()
	for move_spec in plan:
		MoverModel.apply_single(clone, move_spec.from, move_spec.to)
	return WinModel.is_won(clone)


# Generates an ordered list of single-card moves that, when applied to
# `board`, will fill all home cells. Returns an empty array if no such
# sequence exists.
#
# Each entry is a MoveModel-like dict-of-refs: { card, from, to }.
# We use plain MoveModel objects so the result can be applied directly
# via MoverModel.apply_single(board, m.from, m.to).
static func plan(board: BoardModel) -> Array:
	var work := board.clone()
	var moves: Array = []

	# Repeatedly find any top card (tableau or freecell) that can legally
	# be sent home; if at any pass we find none, halt.
	var safety := 200  # absolute upper bound on iterations
	while not WinModel.is_won(work) and safety > 0:
		safety -= 1
		var found := false

		# Try tableaux.
		for col in range(BoardModel.TABLEAU_COUNT):
			if work.tableau_is_empty(col):
				continue
			var card := work.tableau_top(col)
			var home_idx := _find_home_target(work, card)
			if home_idx >= 0:
				var move := MoverModel.apply_single(work, ZoneRefModel.tableau(col), ZoneRefModel.home(home_idx))
				moves.append(move)
				found = true
				break

		if found:
			continue

		# Try free cells.
		for idx in range(BoardModel.FREE_COUNT):
			if work.free_is_empty(idx):
				continue
			var card := work.free_get(idx)
			var home_idx := _find_home_target(work, card)
			if home_idx >= 0:
				var move := MoverModel.apply_single(work, ZoneRefModel.freecell(idx), ZoneRefModel.home(home_idx))
				moves.append(move)
				found = true
				break

		if not found:
			# Stuck: cannot finish.
			return []

	if WinModel.is_won(work):
		return moves
	return []


# Finds a home cell index where `card` can legally be placed, or -1 if none.
static func _find_home_target(board: BoardModel, card: CardModel) -> int:
	for i in range(BoardModel.HOME_COUNT):
		if board.home_is_empty(i):
			if card.rank == CardModel.RANK_ACE:
				return i
		else:
			var top := board.home_top(i)
			if top.suit == card.suit and top.is_one_less_than(card):
				return i
	return -1
