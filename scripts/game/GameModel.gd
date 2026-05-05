class_name GameModel
extends RefCounted

var _board: BoardModel
var _history: HistoryModel
var _session: SessionStatsModel
var _cumulative: CumulativeStatsModel
var _seed: int = 0
var _won: bool = false  # whether current game has reached a winning state
var _counted: bool = false  # whether current game has been counted in cumulative stats


func _init(cumulative: CumulativeStatsModel = null) -> void:
	_history = HistoryModel.new()
	_session = SessionStatsModel.new()
	if cumulative != null:
		_cumulative = cumulative
	else:
		_cumulative = CumulativeStatsModel.new()
	_board = BoardModel.new()


# ---- Game lifecycle ----

func new_game(seed: int) -> void:
	_finalize_unfinished_game()
	_seed = seed
	_board = DealerModel.deal(seed)
	_history.clear()
	_session.reset()
	_won = false
	_counted = false


func restart() -> void:
	new_game(_seed)


# Counts an in-progress game as a loss in cumulative stats, if one was started
# (>=1 move recorded) and not yet counted (won or already finalized).
func _finalize_unfinished_game() -> void:
	if _counted:
		return
	if _session.moves <= 0:
		return
	_cumulative.record_loss()
	_counted = true


# ---- Read-only accessors ----

func board() -> BoardModel:
	return _board


func session_stats() -> SessionStatsModel:
	return _session


func cumulative_stats() -> CumulativeStatsModel:
	return _cumulative


func current_seed() -> int:
	return _seed


func is_won() -> bool:
	return _won


func can_undo() -> bool:
	return _history.can_undo() and not _won


func can_redo() -> bool:
	return _history.can_redo() and not _won


# ---- User commands ----

# Try a single-card move. Returns true on success.
func try_move_single(from: ZoneRefModel, to: ZoneRefModel) -> bool:
	if _won:
		return false
	if not RuleJudgeModel.is_legal_single(_board, from, to):
		return false
	var move := MoverModel.apply_single(_board, from, to)
	_history.push(MoveGroupModel.new([move]))
	_session.record_move()
	_check_win_after_move()
	return true


# Try a multi-card tableau-to-tableau move of the bottom-most `count` cards
# from `from_col` to `dest`. Returns true on success.
func try_move_multi(from_col: int, dest: ZoneRefModel, count: int) -> bool:
	if _won:
		return false
	if not CapacityModel.is_legal_multi_tableau(_board, from_col, dest, count):
		return false
	var moves := CapacityModel.apply_multi_tableau(_board, from_col, dest.index, count)
	_history.push(MoveGroupModel.new(moves))
	_session.record_move()
	_check_win_after_move()
	return true


# Double-click handling: try home first, then freecell, on the top card of `from`.
# Returns true on success.
func try_double_click(from: ZoneRefModel) -> bool:
	if _won:
		return false
	# Try each home cell index.
	for i in range(BoardModel.HOME_COUNT):
		if RuleJudgeModel.is_legal_single(_board, from, ZoneRefModel.home(i)):
			return try_move_single(from, ZoneRefModel.home(i))
	# Then try free cells (only meaningful if source is tableau).
	if from.zone == BoardModel.Zone.TABLEAU:
		for i in range(BoardModel.FREE_COUNT):
			if _board.free_is_empty(i):
				return try_move_single(from, ZoneRefModel.freecell(i))
	return false


func undo() -> bool:
	return undo_group() != null


# Performs the undo and returns the reverted MoveGroupModel (or null if none).
# Exposed so the view layer can animate only the affected cards instead of
# re-rendering the entire board.
func undo_group() -> MoveGroupModel:
	if not can_undo():
		return null
	return _history.undo(_board)


func redo() -> bool:
	return redo_group() != null


# Performs the redo and returns the reapplied MoveGroupModel (or null if none).
func redo_group() -> MoveGroupModel:
	if not can_redo():
		return null
	var group := _history.redo(_board)
	# Redo can re-trigger a win.
	_check_win_after_move()
	return group


func tick(delta: float) -> void:
	_session.tick(delta)


# Send all cards that are safe to auto-send to home cells, repeatedly,
# until no more safe moves exist. Each card sent counts as one move and
# is recorded as its own history group, so undo backs them off one at a
# time. Returns the number of cards sent.
func auto_send_safe_until_done() -> int:
	if _won:
		return 0
	var sent := 0
	var safety := 60  # at most 52 cards can ever be sent
	while safety > 0:
		safety -= 1
		var spec := SafeAutoSendModel.find_one(_board)
		if spec.is_empty():
			break
		var move := MoverModel.apply_single(_board, spec.from, spec.to)
		_history.push(MoveGroupModel.new([move]))
		_session.record_move()
		sent += 1
		_check_win_after_move()
		if _won:
			break
	return sent


# Returns the planned single-card moves for auto-complete, or empty array.
# Application is the caller's responsibility (so it can be visualized).
func auto_complete_plan() -> Array:
	if _won:
		return []
	if not AutoCompleteModel.is_eligible(_board):
		return []
	return AutoCompleteModel.plan(_board)


# Applies an entire auto-complete plan in one MoveGroup. Returns the count of
# moves applied (0 if not eligible).
func apply_auto_complete() -> int:
	var plan := auto_complete_plan()
	if plan.is_empty():
		return 0
	# The plan was generated from a clone, but the actual moves are the same
	# sequence. Apply on the live board fresh.
	var applied: Array = []
	for m in plan:
		var move := MoverModel.apply_single(_board, m.from, m.to)
		applied.append(move)
	_history.push(MoveGroupModel.new(applied))
	_session.record_move()  # one user-action
	_check_win_after_move()
	return applied.size()


func _check_win_after_move() -> void:
	if WinModel.is_won(_board):
		_won = true
		_session.stop()
		if not _counted:
			_cumulative.record_win()
			_counted = true
