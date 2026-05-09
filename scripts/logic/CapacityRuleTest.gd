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

# ---- max_movable ----

func test_max_movable_all_empty() -> void:
	# 空フリーセル4、空タブロー8（移動先 col=0 は空なので除外 → 7）
	var b := _empty_board()
	# (4+1) * 2^7 = 640
	assert_eq(CapacityRule.max_movable(b, 0), 640)

func test_max_movable_no_empty_free_no_empty_tab() -> void:
	var b := _empty_board()
	# フリーセル全埋め
	for i in 4:
		BoardOps.free_set(b, i, _card(CardResource.Suit.SPADES, i + 1))
	# タブロー全列にカードを置く
	for col in 8:
		BoardOps.tableau_push(b, col, _card(CardResource.Suit.HEARTS, col + 1))
	# (0+1) * 2^0 = 1
	assert_eq(CapacityRule.max_movable(b, 0), 1)

func test_max_movable_dest_empty_col_excluded() -> void:
	var b := _empty_board()
	# フリーセル全埋め、タブロー col=0 のみ空
	for i in 4:
		BoardOps.free_set(b, i, _card(CardResource.Suit.SPADES, i + 1))
	for col in range(1, 8):
		BoardOps.tableau_push(b, col, _card(CardResource.Suit.HEARTS, col + 1))
	# 移動先 col=0 は空 → 空タブロー1-1=0、(0+1)*2^0=1
	assert_eq(CapacityRule.max_movable(b, 0), 1)

func test_max_movable_one_empty_free_one_empty_tab_non_empty_dest() -> void:
	var b := _empty_board()
	# フリーセル1つ空、タブロー col=0 に非空、col=1 が空（移動先は col=0）
	for i in range(1, 4):
		BoardOps.free_set(b, i, _card(CardResource.Suit.SPADES, i + 1))
	for col in range(2, 8):
		BoardOps.tableau_push(b, col, _card(CardResource.Suit.HEARTS, col + 1))
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.DIAMONDS, 5))
	# 空フリー=1、空タブロー=1（col=1、移動先col=0は非空なので除外なし）
	# (1+1) * 2^1 = 4
	assert_eq(CapacityRule.max_movable(b, 0), 4)

# ---- movable_count_from ----

func test_movable_count_empty_col() -> void:
	var b := _empty_board()
	assert_eq(CapacityRule.movable_count_from(b, 0), 0)

func test_movable_count_single_card() -> void:
	var b := _empty_board()
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.HEARTS, 5))
	assert_eq(CapacityRule.movable_count_from(b, 0), 1)

func test_movable_count_valid_run_of_3() -> void:
	var b := _empty_board()
	# ♥7 ♠6 ♥5 — 色違い降順
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.HEARTS, 7))
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.SPADES, 6))
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.HEARTS, 5))
	assert_eq(CapacityRule.movable_count_from(b, 0), 3)

func test_movable_count_broken_run() -> void:
	var b := _empty_board()
	# ♥7 ♥6 ♠5 — ♥7→♥6 は同色なので連が途切れる
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.HEARTS, 7))
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.HEARTS, 6))
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.SPADES, 5))
	# 下から見て ♠5→♥6 は合法、♥6→♥7 は不合法 → run=2
	assert_eq(CapacityRule.movable_count_from(b, 0), 2)

# ---- is_legal_multi ----

func test_is_legal_multi_count_zero_is_false() -> void:
	var b := _empty_board()
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.HEARTS, 5))
	var to := _zone(ZoneRefResource.Zone.TABLEAU, 1)
	assert_false(CapacityRule.is_legal_multi(b, 0, to, 0))

func test_is_legal_multi_to_non_tableau_is_false() -> void:
	var b := _empty_board()
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.HEARTS, 5))
	var to := _zone(ZoneRefResource.Zone.FREE, 0)
	assert_false(CapacityRule.is_legal_multi(b, 0, to, 1))

func test_is_legal_multi_valid_2_cards_to_empty() -> void:
	var b := _empty_board()
	# col=0: ♥6 ♠5、col=1: 空
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.HEARTS, 6))
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.SPADES, 5))
	# フリーセル全埋め、タブロー col=1 のみ空
	for i in 4:
		BoardOps.free_set(b, i, _card(CardResource.Suit.CLUBS, i + 1))
	for col in range(2, 8):
		BoardOps.tableau_push(b, col, _card(CardResource.Suit.DIAMONDS, col + 1))
	var to := _zone(ZoneRefResource.Zone.TABLEAU, 1)
	# max_movable(dest=1 空): 空フリー=0、空タブロー=1-1=0 → (0+1)*2^0=1
	# count=2 > 1 → false
	assert_false(CapacityRule.is_legal_multi(b, 0, to, 2))

func test_is_legal_multi_valid_2_cards_with_capacity() -> void:
	var b := _empty_board()
	# col=0: ♥6 ♠5、col=1: ♦7
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.HEARTS, 6))
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.SPADES, 5))
	BoardOps.tableau_push(b, 1, _card(CardResource.Suit.DIAMONDS, 7))
	# フリーセル全埋め、タブロー他も全埋め → 空フリー=0、空タブロー=0
	for i in 4:
		BoardOps.free_set(b, i, _card(CardResource.Suit.CLUBS, i + 1))
	for col in range(2, 8):
		BoardOps.tableau_push(b, col, _card(CardResource.Suit.SPADES, col + 1))
	var to := _zone(ZoneRefResource.Zone.TABLEAU, 1)
	# max_movable(dest=1 非空): (0+1)*2^0=1 → count=2 > 1 → false
	assert_false(CapacityRule.is_legal_multi(b, 0, to, 2))

func test_is_legal_multi_1_free_gives_capacity_2() -> void:
	var b := _empty_board()
	# col=0: ♠6 ♥5（色違い降順）、col=1: ♦7（赤）→ ♠6(黒)を置ける
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.SPADES, 6))
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.HEARTS, 5))
	BoardOps.tableau_push(b, 1, _card(CardResource.Suit.DIAMONDS, 7))
	# フリーセル3つ埋め（1つ空）、タブロー他も全埋め → 空フリー=1、空タブロー=0
	for i in range(1, 4):
		BoardOps.free_set(b, i, _card(CardResource.Suit.CLUBS, i + 1))
	for col in range(2, 8):
		BoardOps.tableau_push(b, col, _card(CardResource.Suit.SPADES, col + 1))
	var to := _zone(ZoneRefResource.Zone.TABLEAU, 1)
	# max_movable: (1+1)*2^0=2、count=2 → OK、連続性OK、整合性OK → true
	assert_true(CapacityRule.is_legal_multi(b, 0, to, 2))

func test_is_legal_multi_dest_mismatch() -> void:
	var b := _empty_board()
	# col=0: ♠5（top）、col=1: ♥8（top） → ♠5 は ♥8 に置けない（rank不一致）
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.SPADES, 5))
	BoardOps.tableau_push(b, 1, _card(CardResource.Suit.HEARTS, 8))
	var to := _zone(ZoneRefResource.Zone.TABLEAU, 1)
	assert_false(CapacityRule.is_legal_multi(b, 0, to, 1))

func test_is_legal_multi_broken_run_not_legal() -> void:
	var b := _empty_board()
	# col=0: ♥7 ♥6 ♠5（♥7→♥6 は同色で連続ではない）
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.HEARTS, 7))
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.HEARTS, 6))
	BoardOps.tableau_push(b, 0, _card(CardResource.Suit.SPADES, 5))
	BoardOps.tableau_push(b, 1, _card(CardResource.Suit.DIAMONDS, 8))
	var to := _zone(ZoneRefResource.Zone.TABLEAU, 1)
	# count=3 で ♥7→♥6 が連続性違反 → false
	assert_false(CapacityRule.is_legal_multi(b, 0, to, 3))
