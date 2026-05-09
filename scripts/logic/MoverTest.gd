extends GutTest

# ---- ヘルパー ----

func _card(suit: int, rank: int) -> CardResource:
	var c := CardResource.new()
	c.suit = suit
	c.rank = rank
	return c

func _empty_board() -> BoardResource:
	var b := BoardResource.new()
	BoardOps.init_empty(b)
	return b

func _zone(zone: int, index: int) -> ZoneRefResource:
	var z := ZoneRefResource.new()
	z.zone = zone
	z.index = index
	return z

# ---- apply_single: TABLEAU → TABLEAU ----

func test_apply_single_tab_to_tab_moves_card() -> void:
	var b := _empty_board()
	var card := _card(CardResource.Suit.SPADES, 6)
	BoardOps.tableau_push(b, 0, card)
	var from := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	var to := _zone(ZoneRefResource.Zone.TABLEAU, 1)
	var move := Mover.apply_single(b, from, to)
	assert_eq(BoardOps.tableau_size(b, 0), 0)
	assert_eq(BoardOps.tableau_top(b, 1), card)
	assert_eq(move.card, card)

func test_apply_single_returns_correct_move_resource() -> void:
	var b := _empty_board()
	var card := _card(CardResource.Suit.HEARTS, 3)
	BoardOps.tableau_push(b, 2, card)
	var from := _zone(ZoneRefResource.Zone.TABLEAU, 2)
	var to := _zone(ZoneRefResource.Zone.FREE, 1)
	var move := Mover.apply_single(b, from, to)
	assert_eq(move.card, card)
	assert_eq(move.from.zone, ZoneRefResource.Zone.TABLEAU)
	assert_eq(move.from.index, 2)
	assert_eq(move.to.zone, ZoneRefResource.Zone.FREE)
	assert_eq(move.to.index, 1)

# ---- apply_single: TABLEAU → FREE ----

func test_apply_single_tab_to_free() -> void:
	var b := _empty_board()
	var card := _card(CardResource.Suit.CLUBS, 9)
	BoardOps.tableau_push(b, 3, card)
	var from := _zone(ZoneRefResource.Zone.TABLEAU, 3)
	var to := _zone(ZoneRefResource.Zone.FREE, 0)
	Mover.apply_single(b, from, to)
	assert_eq(BoardOps.tableau_size(b, 3), 0)
	assert_eq(BoardOps.free_get(b, 0), card)

# ---- apply_single: TABLEAU → HOME ----

func test_apply_single_tab_to_home() -> void:
	var b := _empty_board()
	var ace := _card(CardResource.Suit.DIAMONDS, CardResource.RANK_ACE)
	BoardOps.tableau_push(b, 0, ace)
	var from := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	var to := _zone(ZoneRefResource.Zone.HOME, 2)
	Mover.apply_single(b, from, to)
	assert_eq(BoardOps.tableau_size(b, 0), 0)
	assert_eq(BoardOps.home_top(b, 2), ace)

# ---- apply_single: FREE → TABLEAU ----

func test_apply_single_free_to_tab() -> void:
	var b := _empty_board()
	var card := _card(CardResource.Suit.SPADES, 5)
	BoardOps.free_set(b, 1, card)
	var from := _zone(ZoneRefResource.Zone.FREE, 1)
	var to := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	Mover.apply_single(b, from, to)
	assert_true(BoardOps.free_is_empty(b, 1))
	assert_eq(BoardOps.tableau_top(b, 0), card)

# ---- revert_single ----

func test_revert_single_tab_to_tab() -> void:
	var b := _empty_board()
	var card := _card(CardResource.Suit.HEARTS, 7)
	BoardOps.tableau_push(b, 0, card)
	var from := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	var to := _zone(ZoneRefResource.Zone.TABLEAU, 1)
	var move := Mover.apply_single(b, from, to)
	Mover.revert_single(b, move)
	assert_eq(BoardOps.tableau_size(b, 1), 0)
	assert_eq(BoardOps.tableau_top(b, 0), card)

func test_revert_single_tab_to_free() -> void:
	var b := _empty_board()
	var card := _card(CardResource.Suit.CLUBS, 4)
	BoardOps.tableau_push(b, 2, card)
	var from := _zone(ZoneRefResource.Zone.TABLEAU, 2)
	var to := _zone(ZoneRefResource.Zone.FREE, 3)
	var move := Mover.apply_single(b, from, to)
	Mover.revert_single(b, move)
	assert_true(BoardOps.free_is_empty(b, 3))
	assert_eq(BoardOps.tableau_top(b, 2), card)

func test_revert_single_tab_to_home() -> void:
	var b := _empty_board()
	var ace := _card(CardResource.Suit.SPADES, CardResource.RANK_ACE)
	BoardOps.tableau_push(b, 0, ace)
	var from := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	var to := _zone(ZoneRefResource.Zone.HOME, 0)
	var move := Mover.apply_single(b, from, to)
	Mover.revert_single(b, move)
	assert_true(BoardOps.home_is_empty(b, 0))
	assert_eq(BoardOps.tableau_top(b, 0), ace)

# ---- apply_multi ----

func test_apply_multi_moves_cards_in_order() -> void:
	var b := _empty_board()
	# 列0: 赤9, 黒8, 赤7（上）
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.HEARTS, 9))
	var black8 := _card(CardResource.Suit.SPADES, 8)
	var red7 := _card(CardResource.Suit.DIAMONDS, 7)
	BoardOps.tableau_push(b, 0, black8)
	BoardOps.tableau_push(b, 0, red7)
	# 列1: 赤10（移動先）
	BoardOps.tableau_push(b, 1, _card(CardResource.Suit.HEARTS, 10))
	var to := _zone(ZoneRefResource.Zone.TABLEAU, 1)
	var moves := Mover.apply_multi(b, 0, to, 2)
	assert_eq(moves.size(), 2)
	assert_eq(BoardOps.tableau_size(b, 0), 1)  # 赤9だけ残る
	assert_eq(BoardOps.tableau_top(b, 1), red7)
	# 移動先スタック: 赤10, 黒8, 赤7
	var col1 := BoardOps.tableau_column(b, 1)
	assert_eq(col1[1], black8)
	assert_eq(col1[2], red7)

func test_apply_multi_returns_moves_from_bottom() -> void:
	var b := _empty_board()
	var black6 := _card(CardResource.Suit.CLUBS, 6)
	var red5 := _card(CardResource.Suit.HEARTS, 5)
	BoardOps.tableau_push(b, 0, black6)
	BoardOps.tableau_push(b, 0, red5)
	var to := _zone(ZoneRefResource.Zone.TABLEAU, 1)
	var moves := Mover.apply_multi(b, 0, to, 2)
	# moves[0] が黒6（下のカード）、moves[1] が赤5（上のカード）
	assert_eq(moves[0].card, black6)
	assert_eq(moves[1].card, red5)

func test_apply_multi_single_card() -> void:
	var b := _empty_board()
	var card := _card(CardResource.Suit.SPADES, 3)
	BoardOps.tableau_push(b, 0, card)
	var to := _zone(ZoneRefResource.Zone.TABLEAU, 2)
	var moves := Mover.apply_multi(b, 0, to, 1)
	assert_eq(moves.size(), 1)
	assert_eq(BoardOps.tableau_top(b, 2), card)
	assert_eq(BoardOps.tableau_size(b, 0), 0)
