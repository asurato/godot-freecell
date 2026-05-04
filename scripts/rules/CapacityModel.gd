class_name CapacityModel
extends RefCounted


# Maximum number of cards that can be moved as a group, given the current
# free-cell and tableau-empty counts and the destination column.
#
# Formula: (empty_freecells + 1) * 2^(empty_tableau_cols)
# If the destination is itself an empty tableau column, that column is
# excluded from `empty_tableau_cols`.
static func max_movable(board: BoardModel, dest: ZoneRefModel) -> int:
	var empty_free := board.free_empty_count()
	var empty_cols := board.tableau_empty_count()
	if dest != null and dest.zone == BoardModel.Zone.TABLEAU and board.tableau_is_empty(dest.index):
		empty_cols -= 1
	if empty_cols < 0:
		empty_cols = 0
	return (empty_free + 1) * (1 << empty_cols)


# Returns true iff the run of cards (from bottom to top) is a valid
# opposite-color descending sequence — i.e. each card is one less than
# and opposite-color to the card below it in the run.
static func is_valid_run(run: Array) -> bool:
	if run.is_empty():
		return false
	for i in range(run.size() - 1):
		var lower: CardModel = run[i]
		var upper: CardModel = run[i + 1]
		if not upper.is_one_less_than(lower):
			return false
		if not upper.is_opposite_color(lower):
			return false
	return true


# Validates a multi-card tableau-to-tableau move:
#   - source column has at least `count` cards
#   - the bottom-most `count` cards form a valid opposite-color descending run
#   - count <= max_movable(board, dest)
#   - the bottom card of the run satisfies tableau drop rules at dest
static func is_legal_multi_tableau(board: BoardModel, from_col: int, dest: ZoneRefModel, count: int) -> bool:
	if count <= 0:
		return false
	if dest == null or dest.zone != BoardModel.Zone.TABLEAU:
		return false
	if from_col == dest.index:
		return false

	var src_size := board.tableau_size(from_col)
	if src_size < count:
		return false

	var run: Array = []
	for i in range(src_size - count, src_size):
		run.append(board.tableau_peek(from_col, i))
	if not is_valid_run(run):
		return false

	if count > max_movable(board, dest):
		return false

	# Bottom card of the run must satisfy the destination's tableau rule.
	var bottom: CardModel = run[0]
	if board.tableau_is_empty(dest.index):
		return true
	var top := board.tableau_top(dest.index)
	return bottom.is_one_less_than(top) and bottom.is_opposite_color(top)


# Applies a multi-card tableau-to-tableau move as a sequence of single-card
# moves (using empty free cells and empty tableau columns as buffers).
# Returns the list of single-card MoveModels in apply order. The caller is
# expected to record them as one MoveGroup; reverse-applying them in order
# correctly restores the original board state.
#
# Caller must have verified legality (count <= max_movable, valid run, etc).
static func apply_multi_tableau(board: BoardModel, from_col: int, dest_col: int, count: int) -> Array:
	var moves: Array = []
	if count <= 0:
		return moves
	if count == 1:
		var move := MoverModel.apply_single(board, ZoneRefModel.tableau(from_col), ZoneRefModel.tableau(dest_col))
		moves.append(move)
		return moves

	# Multi-card: stash top (count-1) cards into available buffers, move the
	# bottom card to dest, then unstash in reverse order onto dest.
	var stash: Array = []  # entries: ZoneRefModel where each card was parked
	# Park the top count-1 cards.
	# We distribute to empty free cells first, then to empty tableau columns
	# (excluding from_col and dest_col).
	for i in range(count - 1):
		var park_ref := _find_empty_buffer(board, from_col, dest_col)
		assert(park_ref != null, "Capacity check should have prevented running out of buffers")
		var move := MoverModel.apply_single(board, ZoneRefModel.tableau(from_col), park_ref)
		moves.append(move)
		stash.append(park_ref)

	# Move bottom card directly to dest.
	moves.append(MoverModel.apply_single(board, ZoneRefModel.tableau(from_col), ZoneRefModel.tableau(dest_col)))

	# Unstash in reverse order (LIFO) onto dest.
	for i in range(stash.size() - 1, -1, -1):
		var src: ZoneRefModel = stash[i]
		var move := MoverModel.apply_single(board, src, ZoneRefModel.tableau(dest_col))
		moves.append(move)

	return moves


static func _find_empty_buffer(board: BoardModel, from_col: int, dest_col: int) -> ZoneRefModel:
	for i in range(BoardModel.FREE_COUNT):
		if board.free_is_empty(i):
			return ZoneRefModel.freecell(i)
	for i in range(BoardModel.TABLEAU_COUNT):
		if i == from_col or i == dest_col:
			continue
		if board.tableau_is_empty(i):
			return ZoneRefModel.tableau(i)
	return null
