extends GutTest

# ---- ヘルパー ----

func _card(suit: int, rank: int) -> CardResource:
	var c := CardResource.new()
	c.suit = suit
	c.rank = rank
	return c

func _zone(zone: int, index: int) -> ZoneRefResource:
	var z := ZoneRefResource.new()
	z.zone = zone
	z.index = index
	return z

func _empty_board() -> BoardResource:
	var b := BoardResource.new()
	BoardOps.init_empty(b)
	return b

func _moves1(board: BoardResource, from: ZoneRefResource, to: ZoneRefResource) -> Array[MoveResource]:
	return [Mover.apply_single(board, from, to)]

# ---- can_undo / can_redo ----

func test_can_undo_false_on_empty() -> void:
	var h := HistoryResource.new()
	assert_false(HistoryOps.can_undo(h))

func test_can_redo_false_on_empty() -> void:
	var h := HistoryResource.new()
	assert_false(HistoryOps.can_redo(h))

# ---- push ----

func test_push_enables_can_undo() -> void:
	var h := HistoryResource.new()
	var b := _empty_board()
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.HEARTS, 5))
	var from := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	var to := _zone(ZoneRefResource.Zone.FREE, 0)
	var moves := _moves1(b, from, to)
	HistoryOps.push(h, moves)
	assert_true(HistoryOps.can_undo(h))

func test_push_clears_redo_stack() -> void:
	var h := HistoryResource.new()
	h.redo_stack.append([])
	var b := _empty_board()
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.CLUBS, 3))
	var moves := _moves1(b, _zone(ZoneRefResource.Zone.TABLEAU, 0), _zone(ZoneRefResource.Zone.FREE, 0))
	HistoryOps.push(h, moves)
	assert_false(HistoryOps.can_redo(h))

# ---- undo ----

func test_undo_empty_returns_empty() -> void:
	var h := HistoryResource.new()
	var b := _empty_board()
	assert_eq(HistoryOps.undo(b, h).size(), 0)

func test_undo_reverts_board() -> void:
	var b := _empty_board()
	var card := _card(CardResource.Suit.SPADES, 7)
	BoardOps.tableau_push(b, 0, card)
	var from := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	var to := _zone(ZoneRefResource.Zone.FREE, 0)
	var moves := _moves1(b, from, to)
	var h := HistoryResource.new()
	HistoryOps.push(h, moves)
	HistoryOps.undo(b, h)
	assert_eq(BoardOps.tableau_top(b, 0), card)
	assert_true(BoardOps.free_is_empty(b, 0))

func test_undo_enables_can_redo() -> void:
	var b := _empty_board()
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.HEARTS, 4))
	var moves := _moves1(b, _zone(ZoneRefResource.Zone.TABLEAU, 0), _zone(ZoneRefResource.Zone.FREE, 0))
	var h := HistoryResource.new()
	HistoryOps.push(h, moves)
	HistoryOps.undo(b, h)
	assert_true(HistoryOps.can_redo(h))

func test_undo_disables_can_undo_when_stack_empty() -> void:
	var b := _empty_board()
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.DIAMONDS, 2))
	var moves := _moves1(b, _zone(ZoneRefResource.Zone.TABLEAU, 0), _zone(ZoneRefResource.Zone.FREE, 0))
	var h := HistoryResource.new()
	HistoryOps.push(h, moves)
	HistoryOps.undo(b, h)
	assert_false(HistoryOps.can_undo(h))

# ---- redo ----

func test_redo_empty_returns_empty() -> void:
	var h := HistoryResource.new()
	var b := _empty_board()
	assert_eq(HistoryOps.redo(b, h).size(), 0)

func test_redo_reapplies_move() -> void:
	var b := _empty_board()
	var card := _card(CardResource.Suit.CLUBS, 6)
	BoardOps.tableau_push(b, 0, card)
	var from := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	var to := _zone(ZoneRefResource.Zone.FREE, 1)
	var moves := _moves1(b, from, to)
	var h := HistoryResource.new()
	HistoryOps.push(h, moves)
	HistoryOps.undo(b, h)
	HistoryOps.redo(b, h)
	assert_eq(BoardOps.free_get(b, 1), card)
	assert_eq(BoardOps.tableau_size(b, 0), 0)

func test_redo_disables_can_redo_when_stack_empty() -> void:
	var b := _empty_board()
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.SPADES, 3))
	var moves := _moves1(b, _zone(ZoneRefResource.Zone.TABLEAU, 0), _zone(ZoneRefResource.Zone.FREE, 0))
	var h := HistoryResource.new()
	HistoryOps.push(h, moves)
	HistoryOps.undo(b, h)
	HistoryOps.redo(b, h)
	assert_false(HistoryOps.can_redo(h))

func test_redo_enables_can_undo() -> void:
	var b := _empty_board()
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.HEARTS, 9))
	var moves := _moves1(b, _zone(ZoneRefResource.Zone.TABLEAU, 0), _zone(ZoneRefResource.Zone.FREE, 0))
	var h := HistoryResource.new()
	HistoryOps.push(h, moves)
	HistoryOps.undo(b, h)
	HistoryOps.redo(b, h)
	assert_true(HistoryOps.can_undo(h))

# ---- clear ----

func test_clear_empties_both_stacks() -> void:
	var b := _empty_board()
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.DIAMONDS, 5))
	var moves := _moves1(b, _zone(ZoneRefResource.Zone.TABLEAU, 0), _zone(ZoneRefResource.Zone.FREE, 0))
	var h := HistoryResource.new()
	HistoryOps.push(h, moves)
	HistoryOps.undo(b, h)
	HistoryOps.clear(h)
	assert_false(HistoryOps.can_undo(h))
	assert_false(HistoryOps.can_redo(h))

# ---- 複数手のundo/redo ----

func test_multi_move_undo_reverts_both_cards() -> void:
	var b := _empty_board()
	var card_a := _card(CardResource.Suit.HEARTS, 8)
	var card_b := _card(CardResource.Suit.SPADES, 7)
	BoardOps.tableau_push(b, 0, card_a)
	BoardOps.tableau_push(b, 0, card_b)
	var to := _zone(ZoneRefResource.Zone.TABLEAU, 1)
	var multi_moves := Mover.apply_multi(b, 0, to, 2)
	var h := HistoryResource.new()
	HistoryOps.push(h, multi_moves)
	HistoryOps.undo(b, h)
	assert_eq(BoardOps.tableau_size(b, 0), 2)
	assert_eq(BoardOps.tableau_size(b, 1), 0)
	# 元の順序（card_a が下、card_b が上）に戻っていることを確認
	var col := BoardOps.tableau_column(b, 0)
	assert_eq(col[0], card_a)
	assert_eq(col[1], card_b)

func test_multi_move_undo_preserves_order_3cards() -> void:
	var b := _empty_board()
	var c1 := _card(CardResource.Suit.HEARTS, 9)
	var c2 := _card(CardResource.Suit.SPADES, 8)
	var c3 := _card(CardResource.Suit.DIAMONDS, 7)
	BoardOps.tableau_push(b, 0, c1)
	BoardOps.tableau_push(b, 0, c2)
	BoardOps.tableau_push(b, 0, c3)
	var to := _zone(ZoneRefResource.Zone.TABLEAU, 1)
	var multi_moves := Mover.apply_multi(b, 0, to, 3)
	var h := HistoryResource.new()
	HistoryOps.push(h, multi_moves)
	HistoryOps.undo(b, h)
	var col := BoardOps.tableau_column(b, 0)
	assert_eq(col[0], c1)
	assert_eq(col[1], c2)
	assert_eq(col[2], c3)

func test_multi_move_redo_preserves_order() -> void:
	var b := _empty_board()
	var c1 := _card(CardResource.Suit.HEARTS, 9)
	var c2 := _card(CardResource.Suit.SPADES, 8)
	var c3 := _card(CardResource.Suit.DIAMONDS, 7)
	BoardOps.tableau_push(b, 0, c1)
	BoardOps.tableau_push(b, 0, c2)
	BoardOps.tableau_push(b, 0, c3)
	var to := _zone(ZoneRefResource.Zone.TABLEAU, 1)
	var multi_moves := Mover.apply_multi(b, 0, to, 3)
	var h := HistoryResource.new()
	HistoryOps.push(h, multi_moves)
	HistoryOps.undo(b, h)
	HistoryOps.redo(b, h)
	var col := BoardOps.tableau_column(b, 1)
	assert_eq(col[0], c1)
	assert_eq(col[1], c2)
	assert_eq(col[2], c3)

func test_undo_redo_sequence() -> void:
	var b := _empty_board()
	var card := _card(CardResource.Suit.CLUBS, 5)
	BoardOps.tableau_push(b, 0, card)
	var moves := _moves1(b, _zone(ZoneRefResource.Zone.TABLEAU, 0), _zone(ZoneRefResource.Zone.FREE, 0))
	var h := HistoryResource.new()
	HistoryOps.push(h, moves)
	HistoryOps.undo(b, h)
	HistoryOps.redo(b, h)
	HistoryOps.undo(b, h)
	assert_eq(BoardOps.tableau_top(b, 0), card)
	assert_true(BoardOps.free_is_empty(b, 0))
