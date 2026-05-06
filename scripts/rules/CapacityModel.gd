class_name CapacityModel
extends RefCounted


# 現在の空フリーセル数とタブロー空列数、および移動先の列を踏まえて、
# 一度に移動できる最大枚数を返す。
#
# 計算式: (空フリーセル数 + 1) * 2^(空タブロー列数)
# 移動先が空のタブロー列の場合、その列自体は `空タブロー列数` から除外する。
static func max_movable(board: BoardModel, dest: ZoneRefModel) -> int:
	var empty_free := board.free_empty_count()
	var empty_cols := board.tableau_empty_count()
	if dest != null and dest.zone == BoardModel.Zone.TABLEAU and board.tableau_is_empty(dest.index):
		empty_cols -= 1
	if empty_cols < 0:
		empty_cols = 0
	return (empty_free + 1) * (1 << empty_cols)


# カード列（下から上の順）が有効な「色違い降順の連」であるときに限り true を返す。
# すなわち連の中で、各カードはひとつ下のカードよりランクが 1 小さく、かつ色違いである必要がある。
static func is_valid_run(run: Array) -> bool:
	if run.is_empty():
		return false
	for i in range(run.size() - 1):
		var lower: CardModel = run[i]
		var upper: CardModel = run[i + 1]
		if not upper.is_one_less_than(lower):
			return false
		if not upper.is_opposite_color(lower):
			return false
	return true


# タブロー間の複数枚移動の合法性を検証する:
#   - 移動元の列に `count` 枚以上のカードがある
#   - 末尾 `count` 枚が有効な色違い降順の連を成している
#   - count <= max_movable(board, dest)
#   - 連の一番下のカードが移動先の配置ルールを満たす
static func is_legal_multi_tableau(board: BoardModel, from_col: int, dest: ZoneRefModel, count: int) -> bool:
	if count <= 0:
		return false
	if dest == null or dest.zone != BoardModel.Zone.TABLEAU:
		return false
	if from_col == dest.index:
		return false

	var src_size := board.tableau_size(from_col)
	if src_size < count:
		return false

	var run: Array = []
	for i in range(src_size - count, src_size):
		run.append(board.tableau_peek(from_col, i))
	if not is_valid_run(run):
		return false

	if count > max_movable(board, dest):
		return false

	# 連の一番下のカードが移動先のタブロー配置ルールを満たす必要がある。
	var bottom: CardModel = run[0]
	if board.tableau_is_empty(dest.index):
		return true
	var top := board.tableau_top(dest.index)
	return bottom.is_one_less_than(top) and bottom.is_opposite_color(top)


# タブロー間の複数枚移動を、空フリーセルと空タブロー列をバッファとして使う
# 単発移動の連続として適用する。
# 適用順に並んだ単発 MoveModel のリストを返す。呼び出し側は 1 つの MoveGroup
# として記録することを想定しており、逆順に巻き戻せば元の盤面状態に正しく戻る。
#
# 合法性（count <= max_movable、連の妥当性など）は呼び出し側で検証済みであること。
static func apply_multi_tableau(board: BoardModel, from_col: int, dest_col: int, count: int) -> Array:
	var moves: Array = []
	if count <= 0:
		return moves
	if count == 1:
		var move := MoverModel.apply_single(board, ZoneRefModel.tableau(from_col), ZoneRefModel.tableau(dest_col))
		moves.append(move)
		return moves

	# 複数枚: 上から (count-1) 枚を空きバッファへ退避し、最下段のカードを移動先へ
	# 動かしたあと、退避した順とは逆順に移動先へ積み直す。
	var stash: Array = []  # 各カードを退避した先の ZoneRefModel
	# 上から count-1 枚を退避する。
	# まず空フリーセルへ、次に空タブロー列（from_col と dest_col を除く）へ振り分ける。
	for i in range(count - 1):
		var park_ref := _find_empty_buffer(board, from_col, dest_col)
		assert(park_ref != null, "容量チェックが通っていれば退避先は必ず存在するはず")
		var move := MoverModel.apply_single(board, ZoneRefModel.tableau(from_col), park_ref)
		moves.append(move)
		stash.append(park_ref)

	# 最下段のカードを移動先へそのまま動かす。
	moves.append(MoverModel.apply_single(board, ZoneRefModel.tableau(from_col), ZoneRefModel.tableau(dest_col)))

	# 退避先から逆順（LIFO）で移動先へ取り出す。
	for i in range(stash.size() - 1, -1, -1):
		var src: ZoneRefModel = stash[i]
		var move := MoverModel.apply_single(board, src, ZoneRefModel.tableau(dest_col))
		moves.append(move)

	return moves


static func _find_empty_buffer(board: BoardModel, from_col: int, dest_col: int) -> ZoneRefModel:
	for i in range(BoardModel.FREE_COUNT):
		if board.free_is_empty(i):
			return ZoneRefModel.freecell(i)
	for i in range(BoardModel.TABLEAU_COUNT):
		if i == from_col or i == dest_col:
			continue
		if board.tableau_is_empty(i):
			return ZoneRefModel.tableau(i)
	return null
