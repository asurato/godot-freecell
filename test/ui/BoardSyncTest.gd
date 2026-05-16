extends GutTest

# ---- ヘルパー ----

var _fake_cm: CardManager

func before_each() -> void:
	# CardContainer._ready() が CardManager を必要とするため、
	# ダミーインスタンスを事前に pile.card_manager へ注入して push_error を抑制する。
	_fake_cm = CardManager.new()

func after_each() -> void:
	if is_instance_valid(_fake_cm):
		_fake_cm.free()

func _card(suit: int, rank: int) -> CardResource:
	var c := CardResource.new()
	c.suit = suit
	c.rank = rank
	return c

func _make_pile(zone_type: int, zone_index: int) -> FreecellPile:
	var pile := FreecellPile.new()
	pile.zone_type = zone_type
	pile.zone_index = zone_index
	# _ready() の前に card_manager を注入して CardManager 検索をスキップさせる
	pile.card_manager = _fake_cm
	# drop_zone は使わないので無効化する（CardManager 登録後の初期化もスキップ）
	pile.enable_drop_zone = false
	add_child_autofree(pile)
	return pile

## Card ノードを最小限の構成で生成し pile の cards_node に追加する。
## BoardSync が必要とする card_container / card_info だけ設定する。
func _make_card_node(pile: FreecellPile, _card_name: String, suit: String, rank: int) -> Card:
	var card_scene: PackedScene = load("res://addons/card-framework/card.tscn")
	var card: Card = card_scene.instantiate()
	card.card_info = {"suit": suit, "rank": rank}
	card.card_container = pile
	pile.cards_node.add_child(card)
	pile._held_cards.append(card)
	return card

# ---- card_name_for ----

func test_card_name_for_ace_of_spades() -> void:
	var res := _card(CardResource.Suit.SPADES, CardResource.RANK_ACE)
	assert_eq(BoardSync.card_name_for(res), "card_spades_A")

func test_card_name_for_king_of_hearts() -> void:
	var res := _card(CardResource.Suit.HEARTS, CardResource.RANK_KING)
	assert_eq(BoardSync.card_name_for(res), "card_hearts_K")

func test_card_name_for_ten_of_clubs() -> void:
	var res := _card(CardResource.Suit.CLUBS, 10)
	assert_eq(BoardSync.card_name_for(res), "card_clubs_10")

func test_card_name_for_two_of_diamonds() -> void:
	var res := _card(CardResource.Suit.DIAMONDS, 2)
	assert_eq(BoardSync.card_name_for(res), "card_diamonds_02")

# ---- sync でカードが正しい Pile に配置される ----

func test_sync_places_card_in_correct_tableau_pile() -> void:
	var game := Game.new()
	BoardOps.init_empty(game.board)
	var card_res := _card(CardResource.Suit.SPADES, CardResource.RANK_ACE)
	BoardOps.tableau_push(game.board, 2, card_res)

	var tableau_piles: Array = []
	var free_piles: Array = []
	var home_piles: Array = []
	for i in BoardResource.TABLEAU_COUNT:
		tableau_piles.append(_make_pile(ZoneRefResource.Zone.TABLEAU, i))
	for i in BoardResource.FREE_COUNT:
		free_piles.append(_make_pile(ZoneRefResource.Zone.FREE, i))
	for i in BoardResource.HOME_COUNT:
		home_piles.append(_make_pile(ZoneRefResource.Zone.HOME, i))

	var card_node := _make_card_node(tableau_piles[0], "card_spades_A", "spades", 1)
	card_node.card_container = null
	tableau_piles[0]._held_cards.clear()

	var card_nodes: Dictionary = {"card_spades_A": card_node}
	BoardSync.sync(game.board, tableau_piles, free_piles, home_piles, card_nodes, true)

	assert_eq(tableau_piles[2]._held_cards.size(), 1)
	assert_eq(tableau_piles[2]._held_cards[0], card_node)
	assert_eq(tableau_piles[0]._held_cards.size(), 0)

func test_sync_places_card_in_free_pile() -> void:
	var game := Game.new()
	BoardOps.init_empty(game.board)
	var card_res := _card(CardResource.Suit.HEARTS, 5)
	BoardOps.free_set(game.board, 1, card_res)

	var tableau_piles: Array = []
	var free_piles: Array = []
	var home_piles: Array = []
	for i in BoardResource.TABLEAU_COUNT:
		tableau_piles.append(_make_pile(ZoneRefResource.Zone.TABLEAU, i))
	for i in BoardResource.FREE_COUNT:
		free_piles.append(_make_pile(ZoneRefResource.Zone.FREE, i))
	for i in BoardResource.HOME_COUNT:
		home_piles.append(_make_pile(ZoneRefResource.Zone.HOME, i))

	var card_node := _make_card_node(tableau_piles[0], "card_hearts_05", "hearts", 5)
	card_node.card_container = null
	tableau_piles[0]._held_cards.clear()

	var card_nodes: Dictionary = {"card_hearts_05": card_node}
	BoardSync.sync(game.board, tableau_piles, free_piles, home_piles, card_nodes, true)

	assert_eq(free_piles[1]._held_cards.size(), 1)
	assert_eq(free_piles[1]._held_cards[0], card_node)

func test_sync_clears_pile_when_board_is_empty() -> void:
	var game := Game.new()
	BoardOps.init_empty(game.board)

	var tableau_piles: Array = []
	var free_piles: Array = []
	var home_piles: Array = []
	for i in BoardResource.TABLEAU_COUNT:
		tableau_piles.append(_make_pile(ZoneRefResource.Zone.TABLEAU, i))
	for i in BoardResource.FREE_COUNT:
		free_piles.append(_make_pile(ZoneRefResource.Zone.FREE, i))
	for i in BoardResource.HOME_COUNT:
		home_piles.append(_make_pile(ZoneRefResource.Zone.HOME, i))

	var card_node := _make_card_node(tableau_piles[0], "card_clubs_K", "clubs", 13)
	var card_nodes: Dictionary = {"card_clubs_K": card_node}

	BoardSync.sync(game.board, tableau_piles, free_piles, home_piles, card_nodes, true)

	assert_eq(tableau_piles[0]._held_cards.size(), 0)

func test_sync_preserves_column_order() -> void:
	var game := Game.new()
	BoardOps.init_empty(game.board)
	var bottom := _card(CardResource.Suit.SPADES, 5)
	var top := _card(CardResource.Suit.HEARTS, 4)
	BoardOps.tableau_push(game.board, 0, bottom)
	BoardOps.tableau_push(game.board, 0, top)

	var tableau_piles: Array = []
	var free_piles: Array = []
	var home_piles: Array = []
	for i in BoardResource.TABLEAU_COUNT:
		tableau_piles.append(_make_pile(ZoneRefResource.Zone.TABLEAU, i))
	for i in BoardResource.FREE_COUNT:
		free_piles.append(_make_pile(ZoneRefResource.Zone.FREE, i))
	for i in BoardResource.HOME_COUNT:
		home_piles.append(_make_pile(ZoneRefResource.Zone.HOME, i))

	var node_bottom := _make_card_node(tableau_piles[1], "card_spades_05", "spades", 5)
	node_bottom.card_container = null
	tableau_piles[1]._held_cards.clear()
	var node_top := _make_card_node(tableau_piles[1], "card_hearts_04", "hearts", 4)
	node_top.card_container = null
	tableau_piles[1]._held_cards.clear()

	var card_nodes: Dictionary = {
		"card_spades_05": node_bottom,
		"card_hearts_04": node_top,
	}
	BoardSync.sync(game.board, tableau_piles, free_piles, home_piles, card_nodes, true)

	assert_eq(tableau_piles[0]._held_cards.size(), 2)
	assert_eq(tableau_piles[0]._held_cards[0], node_bottom)
	assert_eq(tableau_piles[0]._held_cards[1], node_top)

# ---- Game.move → BoardSync.sync 統合フロー ----

func _build_world(_game: Game) -> Dictionary:
	var tableau_piles: Array = []
	var free_piles: Array = []
	var home_piles: Array = []
	for i in BoardResource.TABLEAU_COUNT:
		tableau_piles.append(_make_pile(ZoneRefResource.Zone.TABLEAU, i))
	for i in BoardResource.FREE_COUNT:
		free_piles.append(_make_pile(ZoneRefResource.Zone.FREE, i))
	for i in BoardResource.HOME_COUNT:
		home_piles.append(_make_pile(ZoneRefResource.Zone.HOME, i))
	return {
		"tableau": tableau_piles,
		"free": free_piles,
		"home": home_piles,
	}

func _zone(zone: int, index: int) -> ZoneRefResource:
	var z := ZoneRefResource.new()
	z.zone = zone
	z.index = index
	return z

func test_move_then_sync_moves_card_between_piles() -> void:
	var game := Game.new()
	BoardOps.init_empty(game.board)
	var card_res_7 := _card(CardResource.Suit.HEARTS, 7)
	var card_res_6 := _card(CardResource.Suit.SPADES, 6)
	BoardOps.tableau_push(game.board, 0, card_res_7)
	BoardOps.tableau_push(game.board, 1, card_res_6)

	var w := _build_world(game)
	var node_7 := _make_card_node(w.tableau[0], "card_hearts_07", "hearts", 7)
	var node_6 := _make_card_node(w.tableau[1], "card_spades_06", "spades", 6)
	var card_nodes := {"card_hearts_07": node_7, "card_spades_06": node_6}
	BoardSync.sync(game.board, w.tableau, w.free, w.home, card_nodes, true)

	# ロジック層で移動
	game.move(_zone(ZoneRefResource.Zone.TABLEAU, 1), _zone(ZoneRefResource.Zone.TABLEAU, 0))
	# UI 同期
	BoardSync.sync(game.board, w.tableau, w.free, w.home, card_nodes, true)

	assert_eq(w.tableau[0]._held_cards.size(), 2)
	assert_eq(w.tableau[0]._held_cards[1], node_6)
	assert_eq(w.tableau[1]._held_cards.size(), 0)

func test_move_to_free_then_sync() -> void:
	var game := Game.new()
	BoardOps.init_empty(game.board)
	var card_res := _card(CardResource.Suit.CLUBS, 3)
	BoardOps.tableau_push(game.board, 0, card_res)

	var w := _build_world(game)
	var node := _make_card_node(w.tableau[0], "card_clubs_03", "clubs", 3)
	var card_nodes := {"card_clubs_03": node}
	BoardSync.sync(game.board, w.tableau, w.free, w.home, card_nodes, true)

	game.move(_zone(ZoneRefResource.Zone.TABLEAU, 0), _zone(ZoneRefResource.Zone.FREE, 0))
	BoardSync.sync(game.board, w.tableau, w.free, w.home, card_nodes, true)

	assert_eq(w.free[0]._held_cards.size(), 1)
	assert_eq(w.free[0]._held_cards[0], node)
	assert_eq(w.tableau[0]._held_cards.size(), 0)

# ---- Game.undo/redo → BoardSync.sync 統合フロー ----

func test_undo_then_sync_reverts_card_to_source_pile() -> void:
	var game := Game.new()
	BoardOps.init_empty(game.board)
	var card_res := _card(CardResource.Suit.CLUBS, 3)
	BoardOps.tableau_push(game.board, 0, card_res)

	var w := _build_world(game)
	var node := _make_card_node(w.tableau[0], "card_clubs_03", "clubs", 3)
	var card_nodes := {"card_clubs_03": node}
	BoardSync.sync(game.board, w.tableau, w.free, w.home, card_nodes, true)

	game.move(_zone(ZoneRefResource.Zone.TABLEAU, 0), _zone(ZoneRefResource.Zone.FREE, 0))
	BoardSync.sync(game.board, w.tableau, w.free, w.home, card_nodes, true)
	assert_eq(w.free[0]._held_cards.size(), 1)

	game.undo()
	BoardSync.sync(game.board, w.tableau, w.free, w.home, card_nodes, true)
	assert_eq(w.tableau[0]._held_cards.size(), 1)
	assert_eq(w.tableau[0]._held_cards[0], node)
	assert_eq(w.free[0]._held_cards.size(), 0)

func test_undo_multi_then_sync_preserves_order() -> void:
	var game := Game.new()
	BoardOps.init_empty(game.board)
	var res_8 := _card(CardResource.Suit.HEARTS, 8)
	var res_7 := _card(CardResource.Suit.SPADES, 7)
	BoardOps.tableau_push(game.board, 0, res_8)
	BoardOps.tableau_push(game.board, 0, res_7)
	BoardOps.tableau_push(game.board, 1, _card(CardResource.Suit.CLUBS, 9))

	var w := _build_world(game)
	var node_8 := _make_card_node(w.tableau[0], "card_hearts_08", "hearts", 8)
	var node_7 := _make_card_node(w.tableau[0], "card_spades_07", "spades", 7)
	var node_9 := _make_card_node(w.tableau[1], "card_clubs_09", "clubs", 9)
	var card_nodes := {"card_hearts_08": node_8, "card_spades_07": node_7, "card_clubs_09": node_9}
	BoardSync.sync(game.board, w.tableau, w.free, w.home, card_nodes, true)

	# 2枚を列1（9の上）へ移動
	game.move(_zone(ZoneRefResource.Zone.TABLEAU, 0), _zone(ZoneRefResource.Zone.TABLEAU, 1), 2)
	BoardSync.sync(game.board, w.tableau, w.free, w.home, card_nodes, true)
	assert_eq(w.tableau[1]._held_cards.size(), 3)

	game.undo()
	BoardSync.sync(game.board, w.tableau, w.free, w.home, card_nodes, true)
	# 元の列0に 8→7 の順（下→上）で戻る
	assert_eq(w.tableau[0]._held_cards.size(), 2)
	assert_eq(w.tableau[0]._held_cards[0], node_8)
	assert_eq(w.tableau[0]._held_cards[1], node_7)
	assert_eq(w.tableau[1]._held_cards.size(), 1)

func test_redo_then_sync_reapplies_move() -> void:
	# SafeAutoSend が発火しない ♣3 を使って undo/redo フローを確認する
	var game := Game.new()
	BoardOps.init_empty(game.board)
	var card_res := _card(CardResource.Suit.CLUBS, 3)
	BoardOps.tableau_push(game.board, 0, card_res)

	var w := _build_world(game)
	var node := _make_card_node(w.tableau[0], "card_clubs_03", "clubs", 3)
	var card_nodes := {"card_clubs_03": node}
	BoardSync.sync(game.board, w.tableau, w.free, w.home, card_nodes, true)

	game.move(_zone(ZoneRefResource.Zone.TABLEAU, 0), _zone(ZoneRefResource.Zone.FREE, 0))
	BoardSync.sync(game.board, w.tableau, w.free, w.home, card_nodes, true)
	game.undo()
	BoardSync.sync(game.board, w.tableau, w.free, w.home, card_nodes, true)
	assert_eq(w.tableau[0]._held_cards.size(), 1)

	game.redo()
	BoardSync.sync(game.board, w.tableau, w.free, w.home, card_nodes, true)
	assert_eq(w.free[0]._held_cards.size(), 1)
	assert_eq(w.free[0]._held_cards[0], node)
	assert_eq(w.tableau[0]._held_cards.size(), 0)

## 自動安全送り後に Undo で1枚ずつ元に戻ることを確認する統合テスト。
## home_piles は BoardResource の home 配列インデックス順（0〜3）であり、スートとは無関係。
## RuleJudge.home_index_for は空き枠の先頭（index 0）に ♥A を送る。
func test_auto_send_then_undo_reverts_one_by_one() -> void:
	# ♥A（自動送り対象）と ♣5（自動送り対象外）を準備する
	var game := Game.new()
	BoardOps.init_empty(game.board)
	var ace_res := _card(CardResource.Suit.HEARTS, CardResource.RANK_ACE)
	var five_res := _card(CardResource.Suit.CLUBS, 5)
	BoardOps.tableau_push(game.board, 0, ace_res)
	BoardOps.tableau_push(game.board, 1, five_res)

	var w := _build_world(game)
	var node_ace := _make_card_node(w.tableau[0], "card_hearts_A", "hearts", 1)
	var node_five := _make_card_node(w.tableau[1], "card_clubs_05", "clubs", 5)
	var card_nodes := {"card_hearts_A": node_ace, "card_clubs_05": node_five}
	BoardSync.sync(game.board, w.tableau, w.free, w.home, card_nodes, true)

	# ♣5 を FREE[0] へ移動 → SafeAutoSend が ♥A をホームへ自動送り（home[0]へ）
	game.move(_zone(ZoneRefResource.Zone.TABLEAU, 1), _zone(ZoneRefResource.Zone.FREE, 0))
	BoardSync.sync(game.board, w.tableau, w.free, w.home, card_nodes, true)

	# 盤面確認：♣5 は FREE[0]、♥A はホームの枠0にいる
	assert_eq(w.free[0]._held_cards.size(), 1)
	assert_eq(w.free[0]._held_cards[0], node_five)
	assert_eq(w.home[0]._held_cards.size(), 1)
	assert_true(game.can_undo())

	# 1回目の Undo → 自動送りされた ♥A が tableau[0] へ戻る
	game.undo()
	BoardSync.sync(game.board, w.tableau, w.free, w.home, card_nodes, true)
	assert_eq(w.tableau[0]._held_cards.size(), 1)
	assert_eq(w.tableau[0]._held_cards[0], node_ace)
	assert_eq(w.home[0]._held_cards.size(), 0)
	# ♣5 はまだ FREE にいる
	assert_eq(w.free[0]._held_cards.size(), 1)
	assert_true(game.can_undo())

	# 2回目の Undo → ♣5 が tableau[1] へ戻る
	game.undo()
	BoardSync.sync(game.board, w.tableau, w.free, w.home, card_nodes, true)
	assert_eq(w.tableau[1]._held_cards.size(), 1)
	assert_eq(w.tableau[1]._held_cards[0], node_five)
	assert_eq(w.free[0]._held_cards.size(), 0)
	assert_false(game.can_undo())

## 自動安全送り後に Undo → Redo でカードが再送されることを確認する。
func test_auto_send_undo_then_redo() -> void:
	var game := Game.new()
	BoardOps.init_empty(game.board)
	var ace_res := _card(CardResource.Suit.HEARTS, CardResource.RANK_ACE)
	var five_res := _card(CardResource.Suit.CLUBS, 5)
	BoardOps.tableau_push(game.board, 0, ace_res)
	BoardOps.tableau_push(game.board, 1, five_res)

	var w := _build_world(game)
	var node_ace := _make_card_node(w.tableau[0], "card_hearts_A", "hearts", 1)
	var node_five := _make_card_node(w.tableau[1], "card_clubs_05", "clubs", 5)
	var card_nodes := {"card_hearts_A": node_ace, "card_clubs_05": node_five}
	BoardSync.sync(game.board, w.tableau, w.free, w.home, card_nodes, true)

	# ♣5 を FREE[0] へ移動 → SafeAutoSend が ♥A をホームへ自動送り（home[0]へ）
	game.move(_zone(ZoneRefResource.Zone.TABLEAU, 1), _zone(ZoneRefResource.Zone.FREE, 0))
	BoardSync.sync(game.board, w.tableau, w.free, w.home, card_nodes, true)

	# Undo × 1 → ♥A が戻る
	game.undo()
	BoardSync.sync(game.board, w.tableau, w.free, w.home, card_nodes, true)
	assert_eq(w.tableau[0]._held_cards.size(), 1)
	assert_true(game.can_redo())

	# Redo → ♥A が再びホームの枠0へ
	game.redo()
	BoardSync.sync(game.board, w.tableau, w.free, w.home, card_nodes, true)
	assert_eq(w.home[0]._held_cards.size(), 1)
	assert_eq(w.home[0]._held_cards[0], node_ace)
	assert_eq(w.tableau[0]._held_cards.size(), 0)

func test_move_ace_to_home_then_sync() -> void:
	var game := Game.new()
	BoardOps.init_empty(game.board)
	var ace := _card(CardResource.Suit.HEARTS, CardResource.RANK_ACE)
	BoardOps.tableau_push(game.board, 0, ace)

	var w := _build_world(game)
	var node := _make_card_node(w.tableau[0], "card_hearts_A", "hearts", 1)
	var card_nodes := {"card_hearts_A": node}
	BoardSync.sync(game.board, w.tableau, w.free, w.home, card_nodes, true)

	game.move(_zone(ZoneRefResource.Zone.TABLEAU, 0), _zone(ZoneRefResource.Zone.HOME, CardResource.Suit.HEARTS))
	BoardSync.sync(game.board, w.tableau, w.free, w.home, card_nodes, true)

	assert_eq(w.home[CardResource.Suit.HEARTS]._held_cards.size(), 1)
	assert_eq(w.home[CardResource.Suit.HEARTS]._held_cards[0], node)
	assert_eq(w.tableau[0]._held_cards.size(), 0)
