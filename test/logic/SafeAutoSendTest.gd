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

## ホームセルに suit の A〜rank までを積む。
func _fill_home(board: BoardResource, suit: int, up_to_rank: int) -> void:
	var home_idx := -1
	for i in BoardResource.HOME_COUNT:
		if BoardOps.home_is_empty(board, i):
			home_idx = i
			break
	for r in range(CardResource.RANK_ACE, up_to_rank + 1):
		BoardOps.home_push(board, home_idx, _card(suit, r))

# ---- _is_safe（find_one で間接確認）----

func test_ace_always_safe() -> void:
	var b := _empty_board()
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.SPADES, CardResource.RANK_ACE))
	var move := SafeAutoSend.find_one(b)
	assert_not_null(move)

func test_two_always_safe() -> void:
	var b := _empty_board()
	# A をホームに積んでから 2 を置く
	_fill_home(b, CardResource.Suit.HEARTS, 1)
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.HEARTS, 2))
	var move := SafeAutoSend.find_one(b)
	assert_not_null(move)

func test_three_safe_when_both_opposite_twos_home() -> void:
	var b := _empty_board()
	# ♠3 を送るには ♥2 と ♦2 が必要（♠は黒、対色は赤）
	_fill_home(b, CardResource.Suit.HEARTS, 2)
	_fill_home(b, CardResource.Suit.DIAMONDS, 2)
	_fill_home(b, CardResource.Suit.SPADES, 2)
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.SPADES, 3))
	var move := SafeAutoSend.find_one(b)
	assert_not_null(move)

func test_three_not_safe_when_one_opposite_two_missing() -> void:
	var b := _empty_board()
	# ♠3 を送るには ♥2 と ♦2 が両方必要だが ♦2 がない
	_fill_home(b, CardResource.Suit.HEARTS, 2)
	_fill_home(b, CardResource.Suit.SPADES, 2)
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.SPADES, 3))
	var move := SafeAutoSend.find_one(b)
	assert_null(move)

func test_three_not_safe_when_both_opposite_missing() -> void:
	var b := _empty_board()
	_fill_home(b, CardResource.Suit.SPADES, 2)
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.SPADES, 3))
	var move := SafeAutoSend.find_one(b)
	assert_null(move)

# ---- find_one: フリーセルも探す ----

func test_find_one_picks_from_freecell() -> void:
	var b := _empty_board()
	var ace := _card(CardResource.Suit.CLUBS, CardResource.RANK_ACE)
	BoardOps.free_set(b, 1, ace)
	var move := SafeAutoSend.find_one(b)
	assert_not_null(move)
	assert_eq(move.from.zone, ZoneRefResource.Zone.FREE)
	assert_eq(move.to.zone, ZoneRefResource.Zone.HOME)

func test_find_one_returns_null_when_nothing_safe() -> void:
	var b := _empty_board()
	# 3 を置くが対色 2 がない → 送れない
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.SPADES, 3))
	var move := SafeAutoSend.find_one(b)
	assert_null(move)

func test_find_one_returns_null_on_empty_board() -> void:
	var b := _empty_board()
	assert_null(SafeAutoSend.find_one(b))

# ---- find_one: 盤面を変更する ----

func test_find_one_moves_card_to_home() -> void:
	var b := _empty_board()
	var ace := _card(CardResource.Suit.HEARTS, CardResource.RANK_ACE)
	BoardOps.tableau_push(b, 0, ace)
	SafeAutoSend.find_one(b)
	assert_eq(BoardOps.tableau_size(b, 0), 0)
	var found := false
	for i in BoardResource.HOME_COUNT:
		if BoardOps.home_top(b, i) == ace:
			found = true
	assert_true(found)

# ---- run_until_done ----

func test_run_until_done_sends_all_aces() -> void:
	var b := _empty_board()
	for suit in CardResource.Suit.values():
		BoardOps.tableau_push(b, suit, _card(suit, CardResource.RANK_ACE))
	var h := HistoryResource.new()
	var moves := SafeAutoSend.run_until_done(b, h)
	assert_eq(moves.size(), 4)
	for i in BoardResource.HOME_COUNT:
		assert_false(BoardOps.home_is_empty(b, i))

func test_run_until_done_each_move_pushed_to_history() -> void:
	var b := _empty_board()
	for suit in CardResource.Suit.values():
		BoardOps.tableau_push(b, suit, _card(suit, CardResource.RANK_ACE))
	var h := HistoryResource.new()
	SafeAutoSend.run_until_done(b, h)
	# 4枚ぶん 4エントリが積まれている
	assert_eq(h.undo_stack.size(), 4)

func test_run_until_done_returns_empty_when_nothing() -> void:
	var b := _empty_board()
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.SPADES, 5))
	var h := HistoryResource.new()
	var moves := SafeAutoSend.run_until_done(b, h)
	assert_eq(moves.size(), 0)

func test_run_until_done_chain_ace_then_two() -> void:
	# ♥A がタブローにあり、♠A もある → 両方ホームへ
	# さらに ♥2 と ♠2 を追加 → 2 も送れる連鎖
	var b := _empty_board()
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.HEARTS, CardResource.RANK_ACE))
	BoardOps.tableau_push(b, 1, _card(CardResource.Suit.SPADES, CardResource.RANK_ACE))
	BoardOps.tableau_push(b, 2, _card(CardResource.Suit.HEARTS, 2))
	BoardOps.tableau_push(b, 3, _card(CardResource.Suit.SPADES, 2))
	var h := HistoryResource.new()
	var moves := SafeAutoSend.run_until_done(b, h)
	# A×2 + 2×2 = 4枚
	assert_eq(moves.size(), 4)
