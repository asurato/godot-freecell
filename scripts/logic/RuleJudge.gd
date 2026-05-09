## 合法手判定をまとめた静的メソッド集。BoardResource を読み取るのみで変更しない。
class_name RuleJudge
extends RefCounted

## 指定の移動（1枚）が合法かどうかを返す。
## HOME→* は常に false（戻せない仕様）。
static func is_legal_single(board: BoardResource, from: ZoneRefResource, to: ZoneRefResource) -> bool:
	if from.zone == ZoneRefResource.Zone.HOME:
		return false

	var card: CardResource = _get_card(board, from)
	if card == null:
		return false

	match to.zone:
		ZoneRefResource.Zone.TABLEAU:
			return _can_place_on_tableau(board, card, to.index)
		ZoneRefResource.Zone.FREE:
			return BoardOps.free_is_empty(board, to.index)
		ZoneRefResource.Zone.HOME:
			return home_index_for(board, card) >= 0
	return false

## 指定カードを置けるホームセルのインデックスを返す。置けるセルがなければ -1。
static func home_index_for(board: BoardResource, card: CardResource) -> int:
	for i in BoardResource.HOME_COUNT:
		var top: CardResource = BoardOps.home_top(board, i)
		if top == null:
			if card.rank == CardResource.RANK_ACE:
				return i
		else:
			if top.suit == card.suit and card.rank == top.rank + 1:
				return i
	return -1

static func _get_card(board: BoardResource, ref: ZoneRefResource) -> CardResource:
	match ref.zone:
		ZoneRefResource.Zone.TABLEAU:
			return BoardOps.tableau_top(board, ref.index)
		ZoneRefResource.Zone.FREE:
			return BoardOps.free_get(board, ref.index)
		ZoneRefResource.Zone.HOME:
			return BoardOps.home_top(board, ref.index)
	return null

static func _can_place_on_tableau(board: BoardResource, card: CardResource, col: int) -> bool:
	var top: CardResource = BoardOps.tableau_top(board, col)
	if top == null:
		return true
	return card.is_opposite_color(top) and card.is_one_less_than(top)
