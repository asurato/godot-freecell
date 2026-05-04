extends "res://addons/gut/test.gd"


func _card(suit: int, rank: int) -> CardModel:
	return CardModel.new(suit, rank)


# ---- max_movable ----

func test_max_movable_no_free_no_empty():
	var b = BoardModel.new()
	# Fill all 4 free cells and all 8 tableau columns so nothing is empty.
	for i in range(BoardModel.FREE_COUNT):
		b.free_set(i, _card(CardModel.Suit.SPADES, 2))
	for i in range(BoardModel.TABLEAU_COUNT):
		b.tableau_push(i, _card(CardModel.Suit.SPADES, 2))
	# Destination is a non-empty tableau column.
	assert_eq(CapacityModel.max_movable(b, ZoneRefModel.tableau(0)), 1)


func test_max_movable_all_free_no_empty():
	var b = BoardModel.new()
	for i in range(BoardModel.TABLEAU_COUNT):
		b.tableau_push(i, _card(CardModel.Suit.SPADES, 2))
	# Free cells empty, no empty cols. Dest non-empty.
	assert_eq(CapacityModel.max_movable(b, ZoneRefModel.tableau(0)), 5)


func test_max_movable_all_free_one_empty_dest_is_nonempty():
	var b = BoardModel.new()
	# Leave column 7 empty.
	for i in range(BoardModel.TABLEAU_COUNT - 1):
		b.tableau_push(i, _card(CardModel.Suit.SPADES, 2))
	# Dest is column 0 (non-empty), so empty_cols=1 stays.
	assert_eq(CapacityModel.max_movable(b, ZoneRefModel.tableau(0)), 10)


func test_max_movable_dest_empty_col_excluded():
	var b = BoardModel.new()
	# Leave column 7 empty (only empty col).
	for i in range(BoardModel.TABLEAU_COUNT - 1):
		b.tableau_push(i, _card(CardModel.Suit.SPADES, 2))
	# Dest is the empty column itself → empty_cols counted as 0.
	assert_eq(CapacityModel.max_movable(b, ZoneRefModel.tableau(7)), 5)


# ---- is_valid_run ----

func test_valid_run_descending_alternating():
	var run = [
		_card(CardModel.Suit.SPADES, 5),    # bottom
		_card(CardModel.Suit.HEARTS, 4),
		_card(CardModel.Suit.CLUBS, 3),     # top
	]
	assert_true(CapacityModel.is_valid_run(run))


func test_invalid_run_same_color():
	var run = [
		_card(CardModel.Suit.SPADES, 5),
		_card(CardModel.Suit.CLUBS, 4),  # same color
	]
	assert_false(CapacityModel.is_valid_run(run))


func test_invalid_run_skip_rank():
	var run = [
		_card(CardModel.Suit.SPADES, 5),
		_card(CardModel.Suit.HEARTS, 3),  # skip 4
	]
	assert_false(CapacityModel.is_valid_run(run))


func test_single_card_run_is_valid():
	assert_true(CapacityModel.is_valid_run([_card(CardModel.Suit.SPADES, 7)]))


# ---- is_legal_multi_tableau ----

func test_legal_multi_to_nonempty_dest():
	var b = BoardModel.new()
	# Build run on col 0: spade5, heart4, club3
	b.tableau_push(0, _card(CardModel.Suit.SPADES, 5))
	b.tableau_push(0, _card(CardModel.Suit.HEARTS, 4))
	b.tableau_push(0, _card(CardModel.Suit.CLUBS, 3))
	# Dest col 1 has a heart6 → spade5 fits on heart6.
	b.tableau_push(1, _card(CardModel.Suit.HEARTS, 6))
	assert_true(CapacityModel.is_legal_multi_tableau(b, 0, ZoneRefModel.tableau(1), 3))


func test_illegal_multi_when_run_invalid():
	var b = BoardModel.new()
	b.tableau_push(0, _card(CardModel.Suit.SPADES, 5))
	b.tableau_push(0, _card(CardModel.Suit.SPADES, 4))  # same color → invalid run
	b.tableau_push(1, _card(CardModel.Suit.HEARTS, 6))
	assert_false(CapacityModel.is_legal_multi_tableau(b, 0, ZoneRefModel.tableau(1), 2))


func test_illegal_multi_when_count_exceeds_capacity():
	var b = BoardModel.new()
	# 5-card run spade5, h4, c3, h2... wait, need 5 cards. Use 9..5:
	# d9, c8 wait clubs is black like spade. Let's pick: heart9, spade8, heart7, spade6, heart5
	# Wait heart and heart same color. Use opposite-color descending:
	# diamond9 (red), spade8 (black), heart7 (red), club6 (black), heart5 (red)
	b.tableau_push(0, _card(CardModel.Suit.DIAMONDS, 9))
	b.tableau_push(0, _card(CardModel.Suit.SPADES, 8))
	b.tableau_push(0, _card(CardModel.Suit.HEARTS, 7))
	b.tableau_push(0, _card(CardModel.Suit.CLUBS, 6))
	b.tableau_push(0, _card(CardModel.Suit.HEARTS, 5))
	# Dest non-empty; fill all other tableau columns + free cells so capacity = 1.
	for i in range(1, BoardModel.TABLEAU_COUNT):
		b.tableau_push(i, _card(CardModel.Suit.SPADES, 13))
	for i in range(BoardModel.FREE_COUNT):
		b.free_set(i, _card(CardModel.Suit.SPADES, 13))
	# Now dest is e.g. col 1; but col 1 has spade K which doesn't accept diamond9.
	# Use a dest that does accept. Let's set col 1 to spade T (10) — diamond 9 fits on spade 10? Yes.
	b.tableau_pop(1)
	b.tableau_push(1, _card(CardModel.Suit.SPADES, 10))
	# Capacity here: 0 empty free * (1+0) = 1. Trying to move 5 cards.
	assert_false(CapacityModel.is_legal_multi_tableau(b, 0, ZoneRefModel.tableau(1), 5))


func test_legal_multi_to_empty_dest():
	var b = BoardModel.new()
	b.tableau_push(0, _card(CardModel.Suit.SPADES, 5))
	b.tableau_push(0, _card(CardModel.Suit.HEARTS, 4))
	# Dest col 1 empty; capacity = (4+1) * 2^(7-1)=5*64 = 320.
	# (Cols 2-7 also empty; dest col 1 is excluded.)
	assert_true(CapacityModel.is_legal_multi_tableau(b, 0, ZoneRefModel.tableau(1), 2))


func test_apply_multi_tableau_preserves_order():
	var b = BoardModel.new()
	var c5 = _card(CardModel.Suit.SPADES, 5)
	var c4 = _card(CardModel.Suit.HEARTS, 4)
	var c3 = _card(CardModel.Suit.CLUBS, 3)
	b.tableau_push(0, c5)
	b.tableau_push(0, c4)
	b.tableau_push(0, c3)

	var moves = CapacityModel.apply_multi_tableau(b, 0, 1, 3)
	# Internally: 2 stash moves + 1 bottom move + 2 unstash moves = 5 single moves.
	assert_eq(moves.size(), 5)
	assert_true(b.tableau_is_empty(0))
	assert_eq(b.tableau_size(1), 3)
	# Order preserved: bottom of new col is c5, top is c3.
	assert_true(b.tableau_peek(1, 0).equals(c5))
	assert_true(b.tableau_peek(1, 1).equals(c4))
	assert_true(b.tableau_peek(1, 2).equals(c3))
	# Buffer cells should be empty again (stash/unstash balanced).
	assert_eq(b.free_empty_count(), 4)


func test_apply_multi_tableau_count_1_is_single_move():
	var b = BoardModel.new()
	b.tableau_push(0, _card(CardModel.Suit.SPADES, 5))
	var moves = CapacityModel.apply_multi_tableau(b, 0, 1, 1)
	assert_eq(moves.size(), 1)
	assert_eq(b.tableau_size(1), 1)


func test_apply_and_undo_round_trip_via_history():
	# End-to-end check that apply_multi_tableau + HistoryModel undo restores state.
	var b = BoardModel.new()
	b.tableau_push(0, _card(CardModel.Suit.SPADES, 5))
	b.tableau_push(0, _card(CardModel.Suit.HEARTS, 4))
	b.tableau_push(0, _card(CardModel.Suit.CLUBS, 3))
	b.tableau_push(1, _card(CardModel.Suit.HEARTS, 6))
	var snapshot = b.clone()

	var moves = CapacityModel.apply_multi_tableau(b, 0, 1, 3)
	var history = HistoryModel.new()
	history.push(MoveGroupModel.new(moves))

	history.undo(b)
	assert_true(b.equals(snapshot))
