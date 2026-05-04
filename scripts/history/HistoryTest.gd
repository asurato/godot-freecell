extends "res://addons/gut/test.gd"


func _card(suit: int, rank: int) -> CardModel:
	return CardModel.new(suit, rank)


func _apply_and_record(board: BoardModel, history: HistoryModel, from: ZoneRefModel, to: ZoneRefModel) -> MoveModel:
	var move = MoverModel.apply_single(board, from, to)
	history.push(MoveGroupModel.new([move]))
	return move


func test_initial_state():
	var h = HistoryModel.new()
	assert_false(h.can_undo())
	assert_false(h.can_redo())
	assert_eq(h.undo_depth(), 0)
	assert_eq(h.redo_depth(), 0)


func test_push_and_undo_round_trip_single_move():
	var b = BoardModel.new()
	b.tableau_push(0, _card(CardModel.Suit.SPADES, 5))
	var snapshot = b.clone()
	var h = HistoryModel.new()

	_apply_and_record(b, h, ZoneRefModel.tableau(0), ZoneRefModel.freecell(0))
	assert_false(b.equals(snapshot))
	assert_true(h.can_undo())
	assert_false(h.can_redo())

	var reverted = h.undo(b)
	assert_not_null(reverted)
	assert_true(b.equals(snapshot))
	assert_false(h.can_undo())
	assert_true(h.can_redo())


func test_redo_replays_undone_move():
	var b = BoardModel.new()
	b.tableau_push(0, _card(CardModel.Suit.SPADES, 5))
	var h = HistoryModel.new()
	_apply_and_record(b, h, ZoneRefModel.tableau(0), ZoneRefModel.freecell(0))
	var after_apply = b.clone()

	h.undo(b)
	h.redo(b)
	assert_true(b.equals(after_apply))
	assert_true(h.can_undo())
	assert_false(h.can_redo())


func test_new_push_clears_redo():
	var b = BoardModel.new()
	b.tableau_push(0, _card(CardModel.Suit.SPADES, 5))
	b.tableau_push(1, _card(CardModel.Suit.HEARTS, 9))
	var h = HistoryModel.new()
	_apply_and_record(b, h, ZoneRefModel.tableau(0), ZoneRefModel.freecell(0))
	h.undo(b)
	assert_true(h.can_redo())

	_apply_and_record(b, h, ZoneRefModel.tableau(1), ZoneRefModel.freecell(0))
	assert_false(h.can_redo(), "New push must clear redo stack")


func test_multi_move_group_undone_as_one():
	var b = BoardModel.new()
	# Build run on col 0: spade5, heart4, club3
	var c5 = _card(CardModel.Suit.SPADES, 5)
	var c4 = _card(CardModel.Suit.HEARTS, 4)
	var c3 = _card(CardModel.Suit.CLUBS, 3)
	b.tableau_push(0, c5)
	b.tableau_push(0, c4)
	b.tableau_push(0, c3)
	# Dest col 1: heart6 — accepts spade5
	b.tableau_push(1, _card(CardModel.Suit.HEARTS, 6))
	var snapshot = b.clone()

	var moves = CapacityModel.apply_multi_tableau(b, 0, 1, 3)
	var h = HistoryModel.new()
	h.push(MoveGroupModel.new(moves))

	assert_eq(h.undo_depth(), 1, "Three atomic moves but one group")

	h.undo(b)
	assert_true(b.equals(snapshot))


func test_clear_resets_both_stacks():
	var b = BoardModel.new()
	b.tableau_push(0, _card(CardModel.Suit.SPADES, 5))
	var h = HistoryModel.new()
	_apply_and_record(b, h, ZoneRefModel.tableau(0), ZoneRefModel.freecell(0))
	h.undo(b)
	h.clear()
	assert_false(h.can_undo())
	assert_false(h.can_redo())


func test_empty_group_not_pushed():
	var h = HistoryModel.new()
	h.push(MoveGroupModel.new([]))
	h.push(null)
	assert_false(h.can_undo())


func test_undo_returns_null_when_empty():
	var b = BoardModel.new()
	var h = HistoryModel.new()
	assert_null(h.undo(b))
	assert_null(h.redo(b))


func test_round_trip_random_legal_moves():
	# Apply several legal moves, undo all, expect original board.
	var b = DealerModel.deal(42)
	var snapshot = b.clone()
	var h = HistoryModel.new()

	# We don't have a fully working game loop yet; just craft a few hand-picked
	# moves that we know are legal on this seed-independent board structure.
	# Move the top of column 0 onto a free cell, then off; etc.
	var moves: Array = []
	# 1. col 0 top → free 0
	moves.append(MoverModel.apply_single(b, ZoneRefModel.tableau(0), ZoneRefModel.freecell(0)))
	# 2. col 1 top → free 1
	moves.append(MoverModel.apply_single(b, ZoneRefModel.tableau(1), ZoneRefModel.freecell(1)))
	# 3. free 0 → free... no, free→free not allowed. col 2 top → free 2.
	moves.append(MoverModel.apply_single(b, ZoneRefModel.tableau(2), ZoneRefModel.freecell(2)))

	for m in moves:
		h.push(MoveGroupModel.new([m]))

	# Undo all.
	while h.can_undo():
		h.undo(b)
	assert_true(b.equals(snapshot))


func test_move_group_size_and_empty():
	var g1 = MoveGroupModel.new()
	assert_true(g1.is_empty())
	assert_eq(g1.size(), 0)

	var b = BoardModel.new()
	b.tableau_push(0, _card(CardModel.Suit.SPADES, 5))
	var m = MoverModel.apply_single(b, ZoneRefModel.tableau(0), ZoneRefModel.freecell(0))
	var g2 = MoveGroupModel.new([m])
	assert_false(g2.is_empty())
	assert_eq(g2.size(), 1)
