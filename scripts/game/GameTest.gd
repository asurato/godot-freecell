extends "res://addons/gut/test.gd"


func _card(suit: int, rank: int) -> CardModel:
	return CardModel.new(suit, rank)


func test_new_game_sets_up_dealt_board():
	var g = GameModel.new()
	g.new_game(42)
	assert_eq(g.current_seed(), 42)
	# 28 cards in cols 0-3 (7 each), 24 in cols 4-7 (6 each)
	var total = 0
	for col in range(BoardModel.TABLEAU_COUNT):
		total += g.board().tableau_size(col)
	assert_eq(total, 52)


func test_restart_uses_same_seed():
	var g = GameModel.new()
	g.new_game(100)
	var snapshot = g.board().clone()
	# Make some hand moves to mutate the board.
	g.try_move_single(ZoneRefModel.tableau(0), ZoneRefModel.freecell(0))
	g.restart()
	assert_eq(g.current_seed(), 100)
	assert_true(g.board().equals(snapshot))


func test_try_move_single_legal_succeeds_and_records_move():
	var g = GameModel.new()
	g.new_game(42)
	var ok = g.try_move_single(ZoneRefModel.tableau(0), ZoneRefModel.freecell(0))
	assert_true(ok)
	assert_eq(g.session_stats().moves, 1)
	assert_true(g.session_stats().is_running())
	assert_true(g.can_undo())


func test_try_move_single_illegal_does_nothing():
	var g = GameModel.new()
	g.new_game(42)
	# Same source as dest → illegal.
	var ok = g.try_move_single(ZoneRefModel.tableau(0), ZoneRefModel.tableau(0))
	assert_false(ok)
	assert_eq(g.session_stats().moves, 0)
	assert_false(g.can_undo())


func test_undo_restores_board_but_keeps_moves_count():
	var g = GameModel.new()
	g.new_game(42)
	var snapshot = g.board().clone()
	g.try_move_single(ZoneRefModel.tableau(0), ZoneRefModel.freecell(0))
	g.try_move_single(ZoneRefModel.tableau(1), ZoneRefModel.freecell(1))
	assert_eq(g.session_stats().moves, 2)
	g.undo()
	g.undo()
	assert_true(g.board().equals(snapshot))
	# Moves count must NOT decrease (per spec §3.6).
	assert_eq(g.session_stats().moves, 2)


func test_redo_replays_undone_moves():
	var g = GameModel.new()
	g.new_game(42)
	g.try_move_single(ZoneRefModel.tableau(0), ZoneRefModel.freecell(0))
	var after_first = g.board().clone()
	g.undo()
	assert_true(g.can_redo())
	g.redo()
	assert_true(g.board().equals(after_first))


func test_new_move_clears_redo():
	var g = GameModel.new()
	g.new_game(42)
	g.try_move_single(ZoneRefModel.tableau(0), ZoneRefModel.freecell(0))
	g.undo()
	assert_true(g.can_redo())
	g.try_move_single(ZoneRefModel.tableau(1), ZoneRefModel.freecell(1))
	assert_false(g.can_redo())


func test_double_click_sends_to_home_when_possible():
	var g = GameModel.new()
	# Build a tiny board: an Ace on tableau col 0.
	g._board = BoardModel.new()
	g._board.tableau_push(0, _card(CardModel.Suit.SPADES, 1))
	var ok = g.try_double_click(ZoneRefModel.tableau(0))
	assert_true(ok)
	assert_true(g.board().tableau_is_empty(0))
	# Card landed on some home cell.
	var found = false
	for i in range(BoardModel.HOME_COUNT):
		if not g.board().home_is_empty(i):
			found = true
	assert_true(found)


func test_double_click_falls_back_to_freecell():
	var g = GameModel.new()
	g._board = BoardModel.new()
	# A 9 cannot go home (no Ace yet) but should drop into a free cell.
	g._board.tableau_push(0, _card(CardModel.Suit.HEARTS, 9))
	var ok = g.try_double_click(ZoneRefModel.tableau(0))
	assert_true(ok)
	assert_true(g.board().tableau_is_empty(0))
	# Some freecell now holds the 9.
	var found = false
	for i in range(BoardModel.FREE_COUNT):
		if not g.board().free_is_empty(i):
			found = true
	assert_true(found)


func test_double_click_does_nothing_when_unable():
	var g = GameModel.new()
	g._board = BoardModel.new()
	# Fill all free cells, no aces, no homes.
	for i in range(BoardModel.FREE_COUNT):
		g._board.free_set(i, _card(CardModel.Suit.SPADES, 13))
	g._board.tableau_push(0, _card(CardModel.Suit.HEARTS, 9))
	var ok = g.try_double_click(ZoneRefModel.tableau(0))
	assert_false(ok)
	assert_false(g.board().tableau_is_empty(0))


func test_winning_move_marks_won_and_records_cumulative():
	var g = GameModel.new()
	g._board = BoardModel.new()
	# Pre-fill 3 home cells to K, leave 1 home cell at Q with K queued in tableau.
	for i in range(3):
		var suit = i
		for r in range(1, 14):
			g._board.home_push(i, _card(suit, r))
	# 4th suit: home has up to Q (12), and K is on tableau col 0.
	for r in range(1, 13):
		g._board.home_push(3, _card(CardModel.Suit.CLUBS, r))
	g._board.tableau_push(0, _card(CardModel.Suit.CLUBS, 13))

	assert_false(g.is_won())
	assert_eq(g.cumulative_stats().played, 0)

	var ok = g.try_move_single(ZoneRefModel.tableau(0), ZoneRefModel.home(3))
	assert_true(ok)
	assert_true(g.is_won())
	assert_eq(g.cumulative_stats().played, 1)
	assert_eq(g.cumulative_stats().won, 1)
	# Session timer stops on win.
	assert_false(g.session_stats().is_running())
	# After winning, undo/redo and further moves are forbidden.
	assert_false(g.can_undo())
	assert_false(g.try_move_single(ZoneRefModel.tableau(0), ZoneRefModel.tableau(1)))


func test_unfinished_new_game_is_counted_as_loss():
	var g = GameModel.new()
	g.new_game(42)
	g.try_move_single(ZoneRefModel.tableau(0), ZoneRefModel.freecell(0))
	# Start a new game without winning.
	g.new_game(43)
	assert_eq(g.cumulative_stats().played, 1)
	assert_eq(g.cumulative_stats().won, 0)


func test_unfinished_restart_is_counted_as_loss():
	var g = GameModel.new()
	g.new_game(42)
	g.try_move_single(ZoneRefModel.tableau(0), ZoneRefModel.freecell(0))
	g.restart()
	assert_eq(g.cumulative_stats().played, 1)
	assert_eq(g.cumulative_stats().won, 0)


func test_no_moves_no_count():
	var g = GameModel.new()
	g.new_game(42)
	g.new_game(43)
	# No moves were made in the first game; should not count as played.
	assert_eq(g.cumulative_stats().played, 0)


func test_tick_advances_session_timer():
	var g = GameModel.new()
	g.new_game(42)
	g.try_move_single(ZoneRefModel.tableau(0), ZoneRefModel.freecell(0))
	g.tick(1.5)
	g.tick(0.5)
	assert_eq(g.session_stats().elapsed_seconds, 2.0)


func test_external_cumulative_stats_persists_across_games():
	var c = CumulativeStatsModel.new()
	c.played = 5
	c.won = 2
	var g = GameModel.new(c)
	g.new_game(42)
	g.try_move_single(ZoneRefModel.tableau(0), ZoneRefModel.freecell(0))
	g.new_game(43)
	# 5 prior + 1 loss this run = 6 played, 2 won.
	assert_eq(c.played, 6)
	assert_eq(c.won, 2)


func test_auto_complete_plan_empty_when_not_eligible():
	var g = GameModel.new()
	g.new_game(42)
	assert_eq(g.auto_complete_plan().size(), 0)


func test_apply_auto_complete_finishes_eligible_game():
	var g = GameModel.new()
	# Build an eligible board: 4 cols of single-suit descending stacks.
	g._board = BoardModel.new()
	for col in range(4):
		var suit = col
		for r in range(13, 0, -1):
			g._board.tableau_push(col, _card(suit, r))
	var n = g.apply_auto_complete()
	assert_eq(n, 52)
	assert_true(g.is_won())
