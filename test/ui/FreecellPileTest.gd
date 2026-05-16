extends GutTest

# ---- ヘルパー ----

var _fake_cm: CardManager

func before_each() -> void:
	_fake_cm = CardManager.new()

func after_each() -> void:
	if is_instance_valid(_fake_cm):
		_fake_cm.free()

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

func _make_pile(zone_type: int, zone_index: int) -> FreecellPile:
	var pile := FreecellPile.new()
	pile.zone_type = zone_type
	pile.zone_index = zone_index
	pile.card_manager = _fake_cm
	pile.enable_drop_zone = false
	add_child_autofree(pile)
	return pile

## Card ノードを最小構成で生成し pile に紐付ける。
func _make_card_node(pile: FreecellPile) -> Card:
	var card_scene: PackedScene = load("res://addons/card-framework/card.tscn")
	var card: Card = card_scene.instantiate()
	card.card_container = pile
	pile.cards_node.add_child(card)
	pile._held_cards.append(card)
	return card

# ---- zone_ref ----

func test_zone_ref_returns_correct_zone_and_index() -> void:
	var pile := _make_pile(ZoneRefResource.Zone.FREE, 2)
	var ref := pile.zone_ref()
	assert_eq(ref.zone, ZoneRefResource.Zone.FREE)
	assert_eq(ref.index, 2)

func test_zone_ref_tableau() -> void:
	var pile := _make_pile(ZoneRefResource.Zone.TABLEAU, 5)
	var ref := pile.zone_ref()
	assert_eq(ref.zone, ZoneRefResource.Zone.TABLEAU)
	assert_eq(ref.index, 5)

func test_zone_ref_home() -> void:
	var pile := _make_pile(ZoneRefResource.Zone.HOME, 3)
	var ref := pile.zone_ref()
	assert_eq(ref.zone, ZoneRefResource.Zone.HOME)
	assert_eq(ref.index, 3)

# ---- _card_can_be_added: 初期生成パス ----

## card_container が null のカードは初期生成とみなし常に受け入れる。
func test_card_can_be_added_accepts_orphan_card() -> void:
	var pile := _make_pile(ZoneRefResource.Zone.FREE, 0)
	var card_scene: PackedScene = load("res://addons/card-framework/card.tscn")
	var card: Card = card_scene.instantiate()
	add_child_autofree(card)
	card.card_container = null
	assert_true(pile._card_can_be_added([card]))

## cards が空なら false。
func test_card_can_be_added_rejects_empty_array() -> void:
	var pile := _make_pile(ZoneRefResource.Zone.TABLEAU, 0)
	assert_false(pile._card_can_be_added([]))

## game が null なら false（card_container がある場合）。
func test_card_can_be_added_rejects_when_game_is_null() -> void:
	var from_pile := _make_pile(ZoneRefResource.Zone.TABLEAU, 0)
	var to_pile := _make_pile(ZoneRefResource.Zone.TABLEAU, 1)
	to_pile.game = null
	var card := _make_card_node(from_pile)
	assert_false(to_pile._card_can_be_added([card]))

## 同じ pile への移動は拒否する。
func test_card_can_be_added_rejects_same_pile() -> void:
	var game := Game.new()
	BoardOps.init_empty(game.board)
	var pile := _make_pile(ZoneRefResource.Zone.TABLEAU, 0)
	pile.game = game
	var card := _make_card_node(pile)
	assert_false(pile._card_can_be_added([card]))

# ---- _card_can_be_added: Game 委譲 ----

## 合法な移動（赤7の上に黒6）を受け入れる。
func test_card_can_be_added_accepts_legal_move() -> void:
	var game := Game.new()
	BoardOps.init_empty(game.board)
	BoardOps.tableau_push(game.board, 0, _card(CardResource.Suit.HEARTS, 7))
	BoardOps.tableau_push(game.board, 1, _card(CardResource.Suit.SPADES, 6))

	var from_pile := _make_pile(ZoneRefResource.Zone.TABLEAU, 1)
	var to_pile := _make_pile(ZoneRefResource.Zone.TABLEAU, 0)
	from_pile.game = game
	to_pile.game = game

	var card := _make_card_node(from_pile)
	assert_true(to_pile._card_can_be_added([card]))

## 不正な移動（赤7の上に赤6）を拒否する。
func test_card_can_be_added_rejects_illegal_move() -> void:
	var game := Game.new()
	BoardOps.init_empty(game.board)
	BoardOps.tableau_push(game.board, 0, _card(CardResource.Suit.HEARTS, 7))
	BoardOps.tableau_push(game.board, 1, _card(CardResource.Suit.DIAMONDS, 6))

	var from_pile := _make_pile(ZoneRefResource.Zone.TABLEAU, 1)
	var to_pile := _make_pile(ZoneRefResource.Zone.TABLEAU, 0)
	from_pile.game = game
	to_pile.game = game

	var card := _make_card_node(from_pile)
	assert_false(to_pile._card_can_be_added([card]))

## フリーセルへの合法移動を受け入れる。
func test_card_can_be_added_accepts_to_free_cell() -> void:
	var game := Game.new()
	BoardOps.init_empty(game.board)
	BoardOps.tableau_push(game.board, 0, _card(CardResource.Suit.CLUBS, 9))

	var from_pile := _make_pile(ZoneRefResource.Zone.TABLEAU, 0)
	var to_pile := _make_pile(ZoneRefResource.Zone.FREE, 0)
	from_pile.game = game
	to_pile.game = game

	var card := _make_card_node(from_pile)
	assert_true(to_pile._card_can_be_added([card]))

## フリーセルが埋まっている場合は拒否する。
func test_card_can_be_added_rejects_full_free_cell() -> void:
	var game := Game.new()
	BoardOps.init_empty(game.board)
	BoardOps.free_set(game.board, 0, _card(CardResource.Suit.CLUBS, 5))
	BoardOps.tableau_push(game.board, 0, _card(CardResource.Suit.HEARTS, 9))

	var from_pile := _make_pile(ZoneRefResource.Zone.TABLEAU, 0)
	var to_pile := _make_pile(ZoneRefResource.Zone.FREE, 0)
	from_pile.game = game
	to_pile.game = game

	var card := _make_card_node(from_pile)
	assert_false(to_pile._card_can_be_added([card]))

## ホームセルへ A を送れる。
func test_card_can_be_added_accepts_ace_to_home() -> void:
	var game := Game.new()
	BoardOps.init_empty(game.board)
	BoardOps.tableau_push(game.board, 0, _card(CardResource.Suit.SPADES, CardResource.RANK_ACE))

	var from_pile := _make_pile(ZoneRefResource.Zone.TABLEAU, 0)
	var to_pile := _make_pile(ZoneRefResource.Zone.HOME, CardResource.Suit.SPADES)
	from_pile.game = game
	to_pile.game = game

	var card := _make_card_node(from_pile)
	assert_true(to_pile._card_can_be_added([card]))

## card_container が FreecellPile でなければ拒否する。
func test_card_can_be_added_rejects_non_freecell_pile_source() -> void:
	var game := Game.new()
	BoardOps.init_empty(game.board)

	var to_pile := _make_pile(ZoneRefResource.Zone.TABLEAU, 0)
	to_pile.game = game

	# CardContainer の基底クラスを使って FreecellPile でないコンテナを模擬する
	var fake_container := CardContainer.new()
	fake_container.card_manager = _fake_cm
	fake_container.enable_drop_zone = false
	add_child_autofree(fake_container)

	var card_scene: PackedScene = load("res://addons/card-framework/card.tscn")
	var card: Card = card_scene.instantiate()
	add_child_autofree(card)
	card.card_container = fake_container

	assert_false(to_pile._card_can_be_added([card]))

# ---- hold_card: マルチカードのタブロー ----

## タブロー pile で hold_card するとそれ以降のカードが全部 _holding_cards に入る。
func test_hold_card_tableau_grabs_sequence_below() -> void:
	var game := Game.new()
	BoardOps.init_empty(game.board)
	var pile := _make_pile(ZoneRefResource.Zone.TABLEAU, 0)
	pile.game = game

	var card_a := _make_card_node(pile)
	var card_b := _make_card_node(pile)
	var card_c := _make_card_node(pile)

	pile.hold_card(card_b)

	assert_false(pile._holding_cards.has(card_a))
	assert_true(pile._holding_cards.has(card_b))
	assert_true(pile._holding_cards.has(card_c))

## フリーセル pile では hold_card は1枚だけ掴む。
func test_hold_card_free_grabs_single_card() -> void:
	var pile := _make_pile(ZoneRefResource.Zone.FREE, 0)
	var card := _make_card_node(pile)
	pile.hold_card(card)
	assert_eq(pile._holding_cards.size(), 1)
	assert_true(pile._holding_cards.has(card))
