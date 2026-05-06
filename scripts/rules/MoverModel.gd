class_name MoverModel
extends RefCounted


# 1 枚カードの移動を盤面に適用する（合法性チェックは行わない。呼び出し側で検証すること）。
# 何が移動したかを示す MoveModel を返す。
static func apply_single(board: BoardModel, from: ZoneRefModel, to: ZoneRefModel) -> MoveModel:
	var card := _take(board, from)
	_place(board, to, card)
	return MoveModel.new(card, from, to)


# apply_single の逆操作。アンドゥで使用する。
static func revert_single(board: BoardModel, move: MoveModel) -> void:
	# 移動先からカードを取り出し、元の位置へ戻す。
	var card := _take(board, move.to)
	_place(board, move.from, card)


static func _take(board: BoardModel, ref: ZoneRefModel) -> CardModel:
	match ref.zone:
		BoardModel.Zone.TABLEAU:
			return board.tableau_pop(ref.index)
		BoardModel.Zone.FREE:
			var c := board.free_get(ref.index)
			board.free_clear(ref.index)
			return c
		BoardModel.Zone.HOME:
			return board.home_pop(ref.index)
	return null


static func _place(board: BoardModel, ref: ZoneRefModel, card: CardModel) -> void:
	match ref.zone:
		BoardModel.Zone.TABLEAU:
			board.tableau_push(ref.index, card)
		BoardModel.Zone.FREE:
			board.free_set(ref.index, card)
		BoardModel.Zone.HOME:
			board.home_push(ref.index, card)
