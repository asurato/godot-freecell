## BoardResource に MoveResource を適用・逆適用する静的メソッド集。
class_name Mover

## count 枚の移動を適用し MoveResource の配列を返す。1枚なら apply_single、複数枚なら apply_multi に委譲。
static func apply_move(board: BoardResource, from: ZoneRefResource, to: ZoneRefResource, count: int) -> Array[MoveResource]:
	if count == 1:
		return [apply_single(board, from, to)]
	return apply_multi(board, from.index, to, count)

## from から to へ 1 枚移動を適用し、その記録を MoveResource として返す。
static func apply_single(board: BoardResource, from: ZoneRefResource, to: ZoneRefResource) -> MoveResource:
	var card := _pop(board, from)
	_push(board, to, card)
	var move := MoveResource.new()
	move.card = card
	move.from = from
	move.to = to
	return move

## MoveResource を使って 1 枚移動を逆適用する（to → from へ戻す）。
static func revert_single(board: BoardResource, move: MoveResource) -> void:
	_pop(board, move.to)
	_push(board, move.from, move.card)

## moves（移動順: 下→上）を一括で逆適用し、from 列に元の順序で積み直す。
## 複数枚 undo に使う。moves は同じ from を指している前提。
static func revert_multi(board: BoardResource, moves: Array[MoveResource]) -> void:
	var count := moves.size()
	var buf: Array[CardResource] = []
	# to の上から順に pop してバッファへ（末尾 = 上から取る）
	for i in range(count - 1, -1, -1):
		buf.append(_pop(board, moves[i].to))
	# buf は [上カード, ..., 下カード] なので逆順に from へ push → 下→上の順に積まれる
	for i in range(buf.size() - 1, -1, -1):
		_push(board, moves[0].from, buf[i])

## moves（移動順: 下→上）を一括で再適用し、to 列に元の順序で積み直す。
## 複数枚 redo に使う。moves は同じ from を指している前提。
static func apply_multi_from_moves(board: BoardResource, moves: Array[MoveResource]) -> void:
	var count := moves.size()
	var buf: Array[CardResource] = []
	# from の上から順に pop してバッファへ（末尾 = 上から取る）
	for i in range(count - 1, -1, -1):
		buf.append(_pop(board, moves[i].from))
	# buf は [上カード, ..., 下カード] なので逆順に to へ push → 下→上の順に積まれる
	for i in range(buf.size() - 1, -1, -1):
		_push(board, moves[0].to, buf[i])

## from_col から to へ count 枚まとめて移動を適用し、MoveResource の配列を返す。
## 配列は移動順（下のカードから）で格納される。
static func apply_multi(board: BoardResource, from_col: int, to: ZoneRefResource, count: int) -> Array[MoveResource]:
	var column := BoardOps.tableau_column(board, from_col)
	var size := column.size()
	var start := size - count

	# 移動するカードを下から順に取り出す（スタックとして逆順に）
	var cards: Array[CardResource] = []
	for i in range(start, size):
		cards.append(column[i])

	# タブロー列から count 枚を削除
	board.tableau[from_col] = board.tableau[from_col].slice(0, start)

	# 移動先へ下から順に積む
	var moves: Array[MoveResource] = []
	for card in cards:
		_push(board, to, card)
		var from_ref := ZoneRefResource.new()
		from_ref.zone = ZoneRefResource.Zone.TABLEAU
		from_ref.index = from_col
		var move := MoveResource.new()
		move.card = card
		move.from = from_ref
		move.to = to
		moves.append(move)

	return moves

static func _pop(board: BoardResource, ref: ZoneRefResource) -> CardResource:
	match ref.zone:
		ZoneRefResource.Zone.TABLEAU:
			return BoardOps.tableau_pop(board, ref.index)
		ZoneRefResource.Zone.FREE:
			var card := BoardOps.free_get(board, ref.index)
			BoardOps.free_clear(board, ref.index)
			return card
		ZoneRefResource.Zone.HOME:
			return BoardOps.home_pop(board, ref.index)
	return null

static func _push(board: BoardResource, ref: ZoneRefResource, card: CardResource) -> void:
	match ref.zone:
		ZoneRefResource.Zone.TABLEAU:
			BoardOps.tableau_push(board, ref.index, card)
		ZoneRefResource.Zone.FREE:
			BoardOps.free_set(board, ref.index, card)
		ZoneRefResource.Zone.HOME:
			BoardOps.home_push(board, ref.index, card)
