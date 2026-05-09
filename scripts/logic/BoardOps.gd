## BoardResource の読み書き操作をまとめた静的メソッド集。
## BoardResource 自体はデータ入れ物であり、ロジックはすべてこのクラスが担う。
class_name BoardOps

# ---- init ----

## board の全領域を正しいサイズで初期化する。
## 既存データはすべて破棄される。
static func init_empty(board: BoardResource) -> void:
	board.tableau = []
	for _i in BoardResource.TABLEAU_COUNT:
		board.tableau.append([])
	board.free = []
	board.free.resize(BoardResource.FREE_COUNT)
	for i in BoardResource.FREE_COUNT:
		board.free[i] = null
	board.home = []
	for _i in BoardResource.HOME_COUNT:
		board.home.append([])

# ---- clone ----

## board のディープコピーを返す。
## 各列・各枠の配列を個別に duplicate() するため、元の board への変更が伝播しない。
static func clone(board: BoardResource) -> BoardResource:
	var b := BoardResource.new()
	b.tableau = []
	for col in board.tableau:
		b.tableau.append(col.duplicate())
	b.free = board.free.duplicate()
	b.home = []
	for pile in board.home:
		b.home.append(pile.duplicate())
	return b

# ---- タブロー操作 ----

## 指定列の最上段カードを返す。列が空なら null。
static func tableau_top(board: BoardResource, col: int) -> CardResource:
	var column: Array = board.tableau[col]
	if column.is_empty():
		return null
	return column[-1]

## 指定列の末尾にカードを積む。
static func tableau_push(board: BoardResource, col: int, card: CardResource) -> void:
	board.tableau[col].append(card)

## 指定列の最上段カードを取り出して返す。
static func tableau_pop(board: BoardResource, col: int) -> CardResource:
	return board.tableau[col].pop_back()

## 指定列の配列を返す（参照）。読み取り専用で使うこと。
static func tableau_column(board: BoardResource, col: int) -> Array:
	return board.tableau[col]

## 指定列のカード枚数を返す。
static func tableau_size(board: BoardResource, col: int) -> int:
	return board.tableau[col].size()

## 指定列が空かどうかを返す。
static func tableau_is_empty(board: BoardResource, col: int) -> bool:
	return board.tableau[col].is_empty()

## 空のタブロー列数を返す。
static func tableau_empty_count(board: BoardResource) -> int:
	var count := 0
	for col in board.tableau:
		if (col as Array).is_empty():
			count += 1
	return count

# ---- フリーセル操作 ----

## 指定インデックスのフリーセルのカードを返す。空なら null。
static func free_get(board: BoardResource, index: int) -> CardResource:
	return board.free[index]

## 指定インデックスのフリーセルにカードをセットする。
static func free_set(board: BoardResource, index: int, card: CardResource) -> void:
	board.free[index] = card

## 指定インデックスのフリーセルを空にする。
static func free_clear(board: BoardResource, index: int) -> void:
	board.free[index] = null

## 指定インデックスのフリーセルが空かどうかを返す。
static func free_is_empty(board: BoardResource, index: int) -> bool:
	return board.free[index] == null

## 空のフリーセル枠数を返す。
static func free_empty_count(board: BoardResource) -> int:
	var count := 0
	for i in BoardResource.FREE_COUNT:
		if board.free[i] == null:
			count += 1
	return count

# ---- ホームセル操作 ----

## 指定インデックスのホームセル最上段カードを返す。空なら null。
static func home_top(board: BoardResource, index: int) -> CardResource:
	var pile: Array = board.home[index]
	if pile.is_empty():
		return null
	return pile[-1]

## 指定インデックスのホームセルにカードを積む。
static func home_push(board: BoardResource, index: int, card: CardResource) -> void:
	board.home[index].append(card)

## 指定インデックスのホームセルの最上段カードを取り出して返す。
static func home_pop(board: BoardResource, index: int) -> CardResource:
	return board.home[index].pop_back()

## 指定インデックスのホームセルが空かどうかを返す。
static func home_is_empty(board: BoardResource, index: int) -> bool:
	return board.home[index].is_empty()

## 指定インデックスのホームセルのカード枚数を返す。
static func home_size(board: BoardResource, index: int) -> int:
	return board.home[index].size()

# ---- 汎用参照 ----

## ZoneRefResource が指すゾーンの最上段カードを返す。空または無効なら null。
static func get_card(board: BoardResource, ref: ZoneRefResource) -> CardResource:
	match ref.zone:
		ZoneRefResource.Zone.TABLEAU:
			return tableau_top(board, ref.index)
		ZoneRefResource.Zone.FREE:
			return free_get(board, ref.index)
		ZoneRefResource.Zone.HOME:
			return home_top(board, ref.index)
	return null
