class_name RuleJudgeModel
extends RefCounted


# 盤面 `board` 上で 1 枚のカードを `from` から `to` へ移動する操作の合法性を判定する。
# 複数枚の移動は別モデル（容量計算と連の検証）で扱う。
static func is_legal_single(board: BoardModel, from: ZoneRefModel, to: ZoneRefModel) -> bool:
	if from == null or to == null or board == null:
		return false
	if from.zone == to.zone and from.index == to.index:
		return false

	var card := _peek_top(board, from)
	if card == null:
		return false

	# 移動元の制約
	if from.zone == BoardModel.Zone.HOME:
		# 仕様 §2.3.4: ホームセルに置かれたカードは取り出せない。
		return false

	# 移動先のルール
	match to.zone:
		BoardModel.Zone.TABLEAU:
			return _can_drop_on_tableau(board, to.index, card)
		BoardModel.Zone.FREE:
			return _can_drop_on_free(board, to.index)
		BoardModel.Zone.HOME:
			return _can_drop_on_home(board, to.index, card)
	return false


static func _peek_top(board: BoardModel, ref: ZoneRefModel) -> CardModel:
	match ref.zone:
		BoardModel.Zone.TABLEAU:
			return board.tableau_top(ref.index)
		BoardModel.Zone.FREE:
			return board.free_get(ref.index)
		BoardModel.Zone.HOME:
			return board.home_top(ref.index)
	return null


static func _can_drop_on_tableau(board: BoardModel, col: int, card: CardModel) -> bool:
	if board.tableau_is_empty(col):
		return true
	var top := board.tableau_top(col)
	# カードは最下段カードよりランクが 1 小さく、かつ色違いでなければならない。
	return card.is_one_less_than(top) and card.is_opposite_color(top)


static func _can_drop_on_free(board: BoardModel, idx: int) -> bool:
	return board.free_is_empty(idx)


static func _can_drop_on_home(board: BoardModel, idx: int, card: CardModel) -> bool:
	if board.home_is_empty(idx):
		return card.rank == CardModel.RANK_ACE
	var top := board.home_top(idx)
	# 同スートで、ランクが 1 つ大きいこと。
	return card.suit == top.suit and top.is_one_less_than(card)
