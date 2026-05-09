## 合法手判定をまとめた静的メソッド集。BoardResource を読み取るのみで変更しない。
class_name RuleJudge
extends RefCounted

## 指定の移動（1枚）が合法かどうかを返す。
## HOME→* は常に false（戻せない仕様）。
static func is_legal_single(board: BoardResource, from: ZoneRefResource, to: ZoneRefResource) -> bool:
	if from.zone == ZoneRefResource.Zone.HOME:
		return false

	var card: CardResource = BoardOps.get_card(board, from)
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

## count 枚の移動が合法かどうかを返す。1枚なら is_legal_single、複数枚なら CapacityRule に委譲。
static func is_legal_move(board: BoardResource, from: ZoneRefResource, to: ZoneRefResource, count: int) -> bool:
	if count == 1:
		return is_legal_single(board, from, to)
	if from.zone != ZoneRefResource.Zone.TABLEAU:
		return false
	return CapacityRule.is_legal_multi(board, from.index, to, count)

## ダブルクリック時の自動移動先を返す。HOME → FREE の順で探し、なければ null。
static func find_double_click_target(board: BoardResource, card: CardResource) -> ZoneRefResource:
	if card == null:
		return null
	var home_idx := home_index_for(board, card)
	if home_idx >= 0:
		return _make_zone(ZoneRefResource.Zone.HOME, home_idx)
	for i in BoardResource.FREE_COUNT:
		if BoardOps.free_is_empty(board, i):
			return _make_zone(ZoneRefResource.Zone.FREE, i)
	return null

static func _make_zone(zone: int, index: int) -> ZoneRefResource:
	var ref := ZoneRefResource.new()
	ref.zone = zone
	ref.index = index
	return ref

static func _can_place_on_tableau(board: BoardResource, card: CardResource, col: int) -> bool:
	var top: CardResource = BoardOps.tableau_top(board, col)
	if top == null:
		return true
	return card.is_opposite_color(top) and card.is_one_less_than(top)
