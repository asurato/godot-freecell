class_name SafeAutoSendModel
extends RefCounted

# 安全な自動送り: タブローの組み立てに今後必要となる可能性が一切ない
# 最下段カード（タブロー or フリーセル）を 1 枚特定する。
#
# ルール: ランク R のカードを送って安全なのは、両方の対色スートについて
# ランク R-1 が既にホームに上がっているとき（タブロー上のどのカードも
# このカードの上に積む必要がなくなる）。A と 2 は常に安全。
#
# これは標準的な Microsoft フリーセルの自動送りルール。


# `board` 上で安全な手を 1 つ探す。MoveModel 相当の辞書
# {from: ZoneRefModel, to: ZoneRefModel, card: CardModel} を返す。
# 安全な手が無ければ空辞書を返す。
static func find_one(board: BoardModel) -> Dictionary:
	# まずタブロー、次にフリーセルを探索する。安全性の判断に順序は影響しない。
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


# `card` を合法かつ安全に置けるホームセルのインデックスを返す。
# 移動が違法あるいは安全でない場合は -1。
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


# カードが自動送りに安全なのは、その上に積み得る「色違いでランクが 1 小さいカード」が
# タブローやフリーセルに残っていないとき。すなわち両方の対色スートの (rank-1) のカードが
# 既にホームセルへ上がっている必要がある。
#
# A と 2 は常に安全（タブロー上で合法的に積めるカードが存在しないか、
# あるとしても A だけで A 自身も常に安全であるため）。
static func _is_safe(board: BoardModel, card: CardModel) -> bool:
	if card.rank <= 2:
		return true
	var needed_rank := card.rank - 1
	for opp_suit in _opposite_color_suits(card.suit):
		if not _home_has_at_least(board, opp_suit, needed_rank):
			return false
	return true


static func _opposite_color_suits(suit: int) -> Array:
	# 黒 = SPADES, CLUBS。赤 = HEARTS, DIAMONDS。
	match suit:
		CardModel.Suit.SPADES, CardModel.Suit.CLUBS:
			return [CardModel.Suit.HEARTS, CardModel.Suit.DIAMONDS]
		CardModel.Suit.HEARTS, CardModel.Suit.DIAMONDS:
			return [CardModel.Suit.SPADES, CardModel.Suit.CLUBS]
	return []


# `suit` のホームセルが少なくとも `min_rank` まで積み上がっていれば true。
static func _home_has_at_least(board: BoardModel, suit: int, min_rank: int) -> bool:
	for i in range(BoardModel.HOME_COUNT):
		if board.home_is_empty(i):
			continue
		var top := board.home_top(i)
		if top.suit == suit and top.rank >= min_rank:
			return true
	return false
