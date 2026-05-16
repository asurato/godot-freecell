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

# ---- new_game ----

func test_new_game_deals_52_cards() -> void:
	var g := Game.new()
	g.new_game(1)
	var total := 0
	for col in range(BoardResource.TABLEAU_COUNT):
		total += BoardOps.tableau_size(g.board, col)
	assert_eq(total, 52)

func test_new_game_resets_won() -> void:
	var g := Game.new()
	g.new_game(1)
	assert_false(g.is_won())

func test_new_game_clears_history() -> void:
	var g := Game.new()
	g.new_game(1)
	assert_false(g.can_undo())
	assert_false(g.can_redo())

func test_restart_same_layout_as_new_game() -> void:
	var g := Game.new()
	g.new_game(42)
	var col0_after_new: Array = BoardOps.tableau_column(g.board, 0).duplicate()
	g.restart()
	var col0_after_restart: Array = BoardOps.tableau_column(g.board, 0)
	assert_eq(col0_after_restart.size(), col0_after_new.size())
	for i in col0_after_new.size():
		var a: CardResource = col0_after_new[i]
		var b: CardResource = col0_after_restart[i]
		assert_eq(a.suit, b.suit)
		assert_eq(a.rank, b.rank)

# ---- can_move ----

func test_can_move_legal_returns_true() -> void:
	var g := Game.new()
	BoardOps.init_empty(g.board)
	BoardOps.tableau_push(g.board, 0, _card(CardResource.Suit.HEARTS, 7))
	BoardOps.tableau_push(g.board, 1, _card(CardResource.Suit.SPADES, 6))
	var from := _zone(ZoneRefResource.Zone.TABLEAU, 1)
	var to := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	assert_true(g.can_move(from, to))

func test_can_move_illegal_returns_false() -> void:
	var g := Game.new()
	BoardOps.init_empty(g.board)
	BoardOps.tableau_push(g.board, 0, _card(CardResource.Suit.HEARTS, 7))
	BoardOps.tableau_push(g.board, 1, _card(CardResource.Suit.DIAMONDS, 6))
	var from := _zone(ZoneRefResource.Zone.TABLEAU, 1)
	var to := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	assert_false(g.can_move(from, to))

func test_can_move_does_not_change_board() -> void:
	var g := Game.new()
	BoardOps.init_empty(g.board)
	BoardOps.tableau_push(g.board, 0, _card(CardResource.Suit.HEARTS, 7))
	BoardOps.tableau_push(g.board, 1, _card(CardResource.Suit.SPADES, 6))
	var from := _zone(ZoneRefResource.Zone.TABLEAU, 1)
	var to := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	g.can_move(from, to)
	assert_eq(BoardOps.tableau_size(g.board, 1), 1)

func test_can_move_false_after_win() -> void:
	var g := Game.new()
	BoardOps.init_empty(g.board)
	for suit in range(3):
		for rank in range(CardResource.RANK_ACE, CardResource.RANK_KING + 1):
			BoardOps.home_push(g.board, suit, _card(suit, rank))
	for rank in range(CardResource.RANK_ACE, CardResource.RANK_KING):
		BoardOps.home_push(g.board, 3, _card(3, rank))
	var king := _card(3, CardResource.RANK_KING)
	BoardOps.tableau_push(g.board, 0, king)
	g.move(_zone(ZoneRefResource.Zone.TABLEAU, 0), _zone(ZoneRefResource.Zone.HOME, 3))
	BoardOps.tableau_push(g.board, 0, _card(CardResource.Suit.HEARTS, 5))
	BoardOps.tableau_push(g.board, 1, _card(CardResource.Suit.SPADES, 4))
	assert_false(g.can_move(_zone(ZoneRefResource.Zone.TABLEAU, 1), _zone(ZoneRefResource.Zone.TABLEAU, 0)))

# ---- move ----

func test_move_legal_single_returns_one_move() -> void:
	var g := Game.new()
	BoardOps.init_empty(g.board)
	BoardOps.tableau_push(g.board, 0, _card(CardResource.Suit.HEARTS, 7))
	BoardOps.tableau_push(g.board, 1, _card(CardResource.Suit.SPADES, 6))
	var from := _zone(ZoneRefResource.Zone.TABLEAU, 1)
	var to := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	var moves := g.move(from, to)
	assert_eq(moves.size(), 1)

func test_move_legal_single_updates_board() -> void:
	var g := Game.new()
	BoardOps.init_empty(g.board)
	BoardOps.tableau_push(g.board, 0, _card(CardResource.Suit.HEARTS, 7))
	var card := _card(CardResource.Suit.SPADES, 6)
	BoardOps.tableau_push(g.board, 1, card)
	var from := _zone(ZoneRefResource.Zone.TABLEAU, 1)
	var to := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	g.move(from, to)
	assert_eq(BoardOps.tableau_top(g.board, 0), card)
	assert_eq(BoardOps.tableau_size(g.board, 1), 0)

func test_move_illegal_returns_empty() -> void:
	var g := Game.new()
	BoardOps.init_empty(g.board)
	BoardOps.tableau_push(g.board, 0, _card(CardResource.Suit.HEARTS, 7))
	BoardOps.tableau_push(g.board, 1, _card(CardResource.Suit.DIAMONDS, 6))
	var from := _zone(ZoneRefResource.Zone.TABLEAU, 1)
	var to := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	assert_eq(g.move(from, to).size(), 0)

func test_move_to_free() -> void:
	var g := Game.new()
	BoardOps.init_empty(g.board)
	var card := _card(CardResource.Suit.CLUBS, 3)
	BoardOps.tableau_push(g.board, 0, card)
	var from := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	var to := _zone(ZoneRefResource.Zone.FREE, 0)
	var moves := g.move(from, to)
	assert_eq(moves.size(), 1)
	assert_eq(BoardOps.free_get(g.board, 0), card)

func test_move_to_home_ace() -> void:
	var g := Game.new()
	BoardOps.init_empty(g.board)
	var ace := _card(CardResource.Suit.SPADES, CardResource.RANK_ACE)
	BoardOps.tableau_push(g.board, 0, ace)
	var from := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	var to := _zone(ZoneRefResource.Zone.HOME, 0)
	var moves := g.move(from, to)
	assert_eq(moves.size(), 1)
	assert_eq(BoardOps.home_top(g.board, 0), ace)

func test_move_multi_legal() -> void:
	var g := Game.new()
	BoardOps.init_empty(g.board)
	BoardOps.tableau_push(g.board, 0, _card(CardResource.Suit.HEARTS, 10))
	BoardOps.tableau_push(g.board, 1, _card(CardResource.Suit.SPADES, 9))
	BoardOps.tableau_push(g.board, 1, _card(CardResource.Suit.HEARTS, 8))
	var from := _zone(ZoneRefResource.Zone.TABLEAU, 1)
	var to := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	var moves := g.move(from, to, 2)
	assert_eq(moves.size(), 2)

func test_move_multi_illegal_capacity() -> void:
	var g := Game.new()
	BoardOps.init_empty(g.board)
	for i in BoardResource.FREE_COUNT:
		BoardOps.free_set(g.board, i, _card(CardResource.Suit.CLUBS, i + 2))
	for col in range(2, 8):
		BoardOps.tableau_push(g.board, col, _card(CardResource.Suit.HEARTS, col))
	BoardOps.tableau_push(g.board, 0, _card(CardResource.Suit.HEARTS, 10))
	BoardOps.tableau_push(g.board, 1, _card(CardResource.Suit.SPADES, 9))
	BoardOps.tableau_push(g.board, 1, _card(CardResource.Suit.CLUBS, 8))
	BoardOps.tableau_push(g.board, 1, _card(CardResource.Suit.HEARTS, 7))
	var from := _zone(ZoneRefResource.Zone.TABLEAU, 1)
	var to := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	assert_eq(g.move(from, to, 3).size(), 0)

func test_move_legal_enables_can_undo() -> void:
	var g := Game.new()
	BoardOps.init_empty(g.board)
	BoardOps.tableau_push(g.board, 0, _card(CardResource.Suit.HEARTS, 7))
	BoardOps.tableau_push(g.board, 1, _card(CardResource.Suit.SPADES, 6))
	g.move(_zone(ZoneRefResource.Zone.TABLEAU, 1), _zone(ZoneRefResource.Zone.TABLEAU, 0))
	assert_true(g.can_undo())

func test_move_illegal_does_not_enable_can_undo() -> void:
	var g := Game.new()
	BoardOps.init_empty(g.board)
	BoardOps.tableau_push(g.board, 0, _card(CardResource.Suit.HEARTS, 7))
	BoardOps.tableau_push(g.board, 1, _card(CardResource.Suit.DIAMONDS, 6))
	g.move(_zone(ZoneRefResource.Zone.TABLEAU, 1), _zone(ZoneRefResource.Zone.TABLEAU, 0))
	assert_false(g.can_undo())

# ---- double_click ----

func test_double_click_sends_ace_to_home() -> void:
	var g := Game.new()
	BoardOps.init_empty(g.board)
	var ace := _card(CardResource.Suit.HEARTS, CardResource.RANK_ACE)
	BoardOps.tableau_push(g.board, 0, ace)
	var from := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	var moves := g.double_click(from)
	assert_eq(moves.size(), 1)
	assert_eq(BoardOps.home_top(g.board, moves[0].to.index), ace)

func test_double_click_sends_to_free_when_no_home() -> void:
	var g := Game.new()
	BoardOps.init_empty(g.board)
	var card := _card(CardResource.Suit.CLUBS, 5)
	BoardOps.tableau_push(g.board, 0, card)
	var from := _zone(ZoneRefResource.Zone.TABLEAU, 0)
	var moves := g.double_click(from)
	assert_eq(moves.size(), 1)
	assert_eq(moves[0].to.zone, ZoneRefResource.Zone.FREE)

func test_double_click_fails_when_free_full_and_no_home() -> void:
	var g := Game.new()
	BoardOps.init_empty(g.board)
	for i in BoardResource.FREE_COUNT:
		BoardOps.free_set(g.board, i, _card(CardResource.Suit.CLUBS, i + 2))
	BoardOps.tableau_push(g.board, 0, _card(CardResource.Suit.HEARTS, 5))
	assert_eq(g.double_click(_zone(ZoneRefResource.Zone.TABLEAU, 0)).size(), 0)

func test_double_click_empty_zone_returns_empty() -> void:
	var g := Game.new()
	BoardOps.init_empty(g.board)
	assert_eq(g.double_click(_zone(ZoneRefResource.Zone.TABLEAU, 0)).size(), 0)

# ---- is_won ----

func test_is_won_false_on_new_game() -> void:
	var g := Game.new()
	g.new_game(1)
	assert_false(g.is_won())

func test_is_won_true_when_all_home_filled() -> void:
	var g := Game.new()
	BoardOps.init_empty(g.board)
	for suit in range(3):
		for rank in range(CardResource.RANK_ACE, CardResource.RANK_KING + 1):
			BoardOps.home_push(g.board, suit, _card(suit, rank))
	for rank in range(CardResource.RANK_ACE, CardResource.RANK_KING):
		BoardOps.home_push(g.board, 3, _card(3, rank))
	var king := _card(3, CardResource.RANK_KING)
	BoardOps.tableau_push(g.board, 0, king)
	g.move(_zone(ZoneRefResource.Zone.TABLEAU, 0), _zone(ZoneRefResource.Zone.HOME, 3))
	assert_true(g.is_won())

## 自動安全送り後に2回undoしてboard状態が元に戻ることを確認する。
func test_auto_send_then_two_undos_restore_board() -> void:
	var g := Game.new()
	BoardOps.init_empty(g.board)
	var ace := _card(CardResource.Suit.HEARTS, CardResource.RANK_ACE)
	var five := _card(CardResource.Suit.CLUBS, 5)
	BoardOps.tableau_push(g.board, 0, ace)
	BoardOps.tableau_push(g.board, 1, five)

	# ♣5 を FREE[0] へ → SafeAutoSend が ♥A をホームへ
	g.move(_zone(ZoneRefResource.Zone.TABLEAU, 1), _zone(ZoneRefResource.Zone.FREE, 0))
	assert_eq(BoardOps.tableau_size(g.board, 0), 0)
	assert_eq(BoardOps.free_get(g.board, 0), five)
	assert_not_null(BoardOps.home_top(g.board, 0))

	# undo 1: ♥A が tableau[0] へ戻る
	g.undo()
	assert_eq(BoardOps.tableau_size(g.board, 0), 1)
	assert_eq(BoardOps.tableau_top(g.board, 0), ace)
	assert_eq(BoardOps.home_size(g.board, 0), 0)
	assert_eq(BoardOps.free_get(g.board, 0), five)

	# undo 2: ♣5 が tableau[1] へ戻る
	g.undo()
	assert_eq(BoardOps.tableau_size(g.board, 1), 1)
	assert_eq(BoardOps.tableau_top(g.board, 1), five)
	assert_eq(BoardOps.free_get(g.board, 0), null)
	assert_eq(BoardOps.tableau_size(g.board, 0), 1)
	assert_false(g.can_undo())

	# redo 1: ♣5 が FREE[0] へ戻る
	g.redo()
	assert_eq(BoardOps.free_get(g.board, 0), five)
	assert_true(g.can_redo())

	# redo 2: ♥A が再びホームへ
	g.redo()
	assert_eq(BoardOps.home_size(g.board, 0), 1)
	assert_eq(BoardOps.home_top(g.board, 0), ace)
	assert_false(g.can_redo())

func test_move_blocked_after_win() -> void:
	var g := Game.new()
	BoardOps.init_empty(g.board)
	for suit in range(3):
		for rank in range(CardResource.RANK_ACE, CardResource.RANK_KING + 1):
			BoardOps.home_push(g.board, suit, _card(suit, rank))
	for rank in range(CardResource.RANK_ACE, CardResource.RANK_KING):
		BoardOps.home_push(g.board, 3, _card(3, rank))
	var king := _card(3, CardResource.RANK_KING)
	BoardOps.tableau_push(g.board, 0, king)
	g.move(_zone(ZoneRefResource.Zone.TABLEAU, 0), _zone(ZoneRefResource.Zone.HOME, 3))
	BoardOps.tableau_push(g.board, 0, _card(CardResource.Suit.HEARTS, 5))
	BoardOps.tableau_push(g.board, 1, _card(CardResource.Suit.SPADES, 4))
	assert_eq(g.move(_zone(ZoneRefResource.Zone.TABLEAU, 1), _zone(ZoneRefResource.Zone.TABLEAU, 0)).size(), 0)
