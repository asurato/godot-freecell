## 複数枚移動の枚数上限計算と合法判定をまとめた静的メソッド集。
class_name CapacityRule

## 指定移動先への最大移動可能枚数を返す。
## 移動先が空列の場合、その列自体は空タブロー数から除外する。
static func max_movable(board: BoardResource, dest_col: int) -> int:
	var empty_free := BoardOps.free_empty_count(board)
	var empty_tab := BoardOps.tableau_empty_count(board)
	if BoardOps.tableau_is_empty(board, dest_col):
		empty_tab -= 1
	return (empty_free + 1) * (1 << empty_tab)

## 指定列から実際に動かせる連続列の最大枚数を返す。
## 色違い降順の連続列の長さを数え、max_movable との小さい方を返す。
static func movable_count_from(board: BoardResource, col: int) -> int:
	var column := BoardOps.tableau_column(board, col)
	var size := column.size()
	if size == 0:
		return 0
	var run := 1
	for i in range(size - 1, 0, -1):
		var upper: CardResource = column[i]
		var lower: CardResource = column[i - 1]
		if upper.is_opposite_color(lower) and upper.is_one_less_than(lower):
			run += 1
		else:
			break
	return run

## 指定列から to へ count 枚まとめて移動することが合法かどうかを返す。
## 連続性チェック（色違い降順）と枚数上限チェックの両方を満たす場合のみ true。
static func is_legal_multi(board: BoardResource, from_col: int, to: ZoneRefResource, count: int) -> bool:
	if count <= 0:
		return false
	if to.zone != ZoneRefResource.Zone.TABLEAU:
		return false

	var column := BoardOps.tableau_column(board, from_col)
	var size := column.size()
	if count > size:
		return false

	# 連続性チェック（下から count 枚が色違い降順であること）
	for i in range(size - count, size - 1):
		var lower: CardResource = column[i]
		var upper: CardResource = column[i + 1]
		if not upper.is_opposite_color(lower) or not upper.is_one_less_than(lower):
			return false

	# 移動先との整合性チェック
	var bottom_card: CardResource = column[size - count]
	var dest_top: CardResource = BoardOps.tableau_top(board, to.index)
	if dest_top != null:
		if not bottom_card.is_opposite_color(dest_top) or not bottom_card.is_one_less_than(dest_top):
			return false

	# 枚数上限チェック
	if count > max_movable(board, to.index):
		return false

	return true
