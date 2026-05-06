class_name AutoCompleteModel
extends RefCounted


# 盤面に残っているすべてのカードを、なんらかの順序でホームセルへ送り切れるとき true を返す。
# 具体的には:
#   - 空でない各タブロー列の最下段カードが、対応スートのホームセルの次ランクである、または
#   - 各フリーセルのカードについても同様にホームが受け入れられる状態であり、
# プレイヤーの追加判断なしで 52 枚すべてがホームへ到達できる場合。
#
# 実用的な十分条件（仕様 §3.5）: 残った状態を、受け入れ可能な最も低いランクの最下段カードを
# 繰り返し送ることで完全に流し切れる。
static func is_eligible(board: BoardModel) -> bool:
	# 既に勝利済みなら計画する対象がない。
	if WinModel.is_won(board):
		return false  # 既に完了している — 計画するものがない
	# 計画器が勝利に至る系列を生成できることが資格条件。
	# まず計画を計算し、空でなく勝利状態に到達するなら資格ありと判定する。
	var plan := plan(board)
	if plan.is_empty():
		return false
	# クローン上で適用して検証する。
	var clone := board.clone()
	for move_spec in plan:
		MoverModel.apply_single(clone, move_spec.from, move_spec.to)
	return WinModel.is_won(clone)


# `board` に適用するとすべてのホームセルを埋められる、単発移動の順序付きリストを生成する。
# そのような系列が存在しない場合は空配列を返す。
#
# 各要素は MoveModel と同形式（{ card, from, to }）で、結果は
# MoveModel オブジェクトとして返すため MoverModel.apply_single(board, m.from, m.to)
# にそのまま渡して適用できる。
static func plan(board: BoardModel) -> Array:
	var work := board.clone()
	var moves: Array = []

	# 合法的にホームへ送れる最下段カード（タブロー or フリーセル）を繰り返し探し、
	# 1 周しても見つからなければ停止する。
	var safety := 200  # 反復回数の絶対的な上限
	while not WinModel.is_won(work) and safety > 0:
		safety -= 1
		var found := false

		# タブローを試す。
		for col in range(BoardModel.TABLEAU_COUNT):
			if work.tableau_is_empty(col):
				continue
			var card := work.tableau_top(col)
			var home_idx := _find_home_target(work, card)
			if home_idx >= 0:
				var move := MoverModel.apply_single(work, ZoneRefModel.tableau(col), ZoneRefModel.home(home_idx))
				moves.append(move)
				found = true
				break

		if found:
			continue

		# フリーセルを試す。
		for idx in range(BoardModel.FREE_COUNT):
			if work.free_is_empty(idx):
				continue
			var card := work.free_get(idx)
			var home_idx := _find_home_target(work, card)
			if home_idx >= 0:
				var move := MoverModel.apply_single(work, ZoneRefModel.freecell(idx), ZoneRefModel.home(home_idx))
				moves.append(move)
				found = true
				break

		if not found:
			# 行き詰まり: 完了できない。
			return []

	if WinModel.is_won(work):
		return moves
	return []


# `card` を合法的に置けるホームセルのインデックスを返す。なければ -1。
static func _find_home_target(board: BoardModel, card: CardModel) -> int:
	for i in range(BoardModel.HOME_COUNT):
		if board.home_is_empty(i):
			if card.rank == CardModel.RANK_ACE:
				return i
		else:
			var top := board.home_top(i)
			if top.suit == card.suit and top.is_one_less_than(card):
				return i
	return -1
