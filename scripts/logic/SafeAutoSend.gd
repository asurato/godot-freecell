## 自動安全送り。安全にホームセルへ送れるカードを探して適用する静的メソッド集。
class_name SafeAutoSend

## 盤面を走査し、安全に送れるカードが1枚あれば MoveResource を返す。なければ null。
static func find_one(board: BoardResource) -> MoveResource:
	for i in BoardResource.FREE_COUNT:
		var card := BoardOps.free_get(board, i)
		if card != null and _is_safe(board, card):
			var home_idx := RuleJudge.home_index_for(board, card)
			if home_idx >= 0:
				return _make_move(board, ZoneRefResource.Zone.FREE, i, home_idx)
	for col in BoardResource.TABLEAU_COUNT:
		var card := BoardOps.tableau_top(board, col)
		if card != null and _is_safe(board, card):
			var home_idx := RuleJudge.home_index_for(board, card)
			if home_idx >= 0:
				return _make_move(board, ZoneRefResource.Zone.TABLEAU, col, home_idx)
	return null

## 安全に送れるカードがなくなるまで繰り返し送り、適用した MoveResource の配列を返す。
## 1枚ずつ history に積む。
static func run_until_done(board: BoardResource, history: HistoryResource) -> Array[MoveResource]:
	var all_moves: Array[MoveResource] = []
	while true:
		var move := find_one(board)
		if move == null:
			break
		HistoryOps.push(history, [move])
		all_moves.append(move)
	return all_moves

## card が安全にホームへ送れるかどうかを返す。
## A・2 は無条件。N≥3 は対色2スートのランク N-1 がホームに上がっていること。
static func _is_safe(board: BoardResource, card: CardResource) -> bool:
	if card.rank <= 2:
		return true
	var needed_rank := card.rank - 1
	for suit in _opposite_color_suits(card):
		if _home_rank_for_suit(board, suit) < needed_rank:
			return false
	return true

## card と対色のスート2種を返す。
static func _opposite_color_suits(card: CardResource) -> Array[int]:
	var result: Array[int] = []
	if card.color() == CardResource.CardColor.BLACK:
		result.append(CardResource.Suit.HEARTS)
		result.append(CardResource.Suit.DIAMONDS)
	else:
		result.append(CardResource.Suit.SPADES)
		result.append(CardResource.Suit.CLUBS)
	return result

## 指定スートのホームセル最上段ランクを返す。なければ 0。
static func _home_rank_for_suit(board: BoardResource, suit: int) -> int:
	for i in BoardResource.HOME_COUNT:
		var top := BoardOps.home_top(board, i)
		if top != null and top.suit == suit:
			return top.rank
	return 0

static func _make_move(board: BoardResource, from_zone: int, from_idx: int, home_idx: int) -> MoveResource:
	var from := ZoneRefResource.new()
	from.zone = from_zone
	from.index = from_idx
	var to := ZoneRefResource.new()
	to.zone = ZoneRefResource.Zone.HOME
	to.index = home_idx
	return Mover.apply_single(board, from, to)
