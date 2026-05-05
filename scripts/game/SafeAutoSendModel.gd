class_name SafeAutoSendModel
extends RefCounted

# Safe auto-send: identifies a single top card (tableau or freecell) that
# can be sent to a home cell without ever being needed again to build a
# tableau run.
#
# Rule: a card of rank R is safe to send when, for every opposite-color
# suit, the card of rank R-1 is already on home (i.e. nothing on the
# tableau will ever need this card to be placed atop). Aces and 2s are
# always safe.
#
# This is the standard Microsoft FreeCell auto-send rule.


# Find one safe move on `board`. Returns a MoveModel-like spec
# {from: ZoneRefModel, to: ZoneRefModel, card: CardModel} or null if
# no safe move exists.
static func find_one(board: BoardModel) -> Dictionary:
	# Tableaux first, then free cells. Order is irrelevant for safety.
	for col in range(BoardModel.TABLEAU_COUNT):
		if board.tableau_is_empty(col):
			continue
		var card := board.tableau_top(col)
		var home_idx := _safe_home_target(board, card)
		if home_idx >= 0:
			return {
				"from": ZoneRefModel.tableau(col),
				"to": ZoneRefModel.home(home_idx),
				"card": card,
			}
	for idx in range(BoardModel.FREE_COUNT):
		if board.free_is_empty(idx):
			continue
		var card := board.free_get(idx)
		var home_idx := _safe_home_target(board, card)
		if home_idx >= 0:
			return {
				"from": ZoneRefModel.freecell(idx),
				"to": ZoneRefModel.home(home_idx),
				"card": card,
			}
	return {}


# Return the home index where `card` can legally and safely be placed,
# or -1 if either the move is illegal or unsafe.
static func _safe_home_target(board: BoardModel, card: CardModel) -> int:
	var home_idx := _legal_home_target(board, card)
	if home_idx < 0:
		return -1
	if not _is_safe(board, card):
		return -1
	return home_idx


static func _legal_home_target(board: BoardModel, card: CardModel) -> int:
	for i in range(BoardModel.HOME_COUNT):
		if board.home_is_empty(i):
			if card.rank == CardModel.RANK_ACE:
				return i
		else:
			var top := board.home_top(i)
			if top.suit == card.suit and top.is_one_less_than(card):
				return i
	return -1


# A card is safe to auto-send when no card of opposite color and rank
# exactly one less can still be on the tableau or in a free cell waiting
# to be placed on it. Equivalently, both opposite-color (rank-1) cards
# must already be on home cells.
#
# Aces and 2s are always safe (nothing legally stacks on them in tableau,
# or only an Ace which is itself always safe).
static func _is_safe(board: BoardModel, card: CardModel) -> bool:
	if card.rank <= 2:
		return true
	var needed_rank := card.rank - 1
	for opp_suit in _opposite_color_suits(card.suit):
		if not _home_has_at_least(board, opp_suit, needed_rank):
			return false
	return true


static func _opposite_color_suits(suit: int) -> Array:
	# Black = SPADES, CLUBS. Red = HEARTS, DIAMONDS.
	match suit:
		CardModel.Suit.SPADES, CardModel.Suit.CLUBS:
			return [CardModel.Suit.HEARTS, CardModel.Suit.DIAMONDS]
		CardModel.Suit.HEARTS, CardModel.Suit.DIAMONDS:
			return [CardModel.Suit.SPADES, CardModel.Suit.CLUBS]
	return []


# True if any home cell of `suit` has been filled to at least `min_rank`.
static func _home_has_at_least(board: BoardModel, suit: int, min_rank: int) -> bool:
	for i in range(BoardModel.HOME_COUNT):
		if board.home_is_empty(i):
			continue
		var top := board.home_top(i)
		if top.suit == suit and top.rank >= min_rank:
			return true
	return false
