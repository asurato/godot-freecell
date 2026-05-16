## BoardResource の状態を FreecellPile 群へ反映する責務を持つ。
##
## 52枚の Card ノードを CardResource(suit,rank) で索引し、現在の board に従って
## 適切な Pile に移し替え、表示順を揃える。
class_name BoardSync
extends RefCounted

const _SUIT_NAMES := ["spades", "hearts", "diamonds", "clubs"]
const _RANK_NAMES := ["A", "02", "03", "04", "05", "06", "07", "08", "09", "10", "J", "Q", "K"]


## CardResource から card-framework 用カード名（"card_spades_A" 等）を返す。
static func card_name_for(card: CardResource) -> String:
	return "card_%s_%s" % [_SUIT_NAMES[card.suit], _RANK_NAMES[card.rank - 1]]


## board の状態に従い各 Pile を再構成する。
## - tableau_piles: 列番号順 8 個
## - free_piles:    枠番号順 4 個
## - home_piles:    枠番号順 4 個
## - card_nodes_by_name: 52枚の Card ノードへの辞書（card_name → Card）
## - instant: true のとき Tween アニメーションなしで直接配置する（初期配置時に使う）
static func sync(board: BoardResource, tableau_piles: Array, free_piles: Array, home_piles: Array, card_nodes_by_name: Dictionary, instant: bool = false) -> void:
	for col in BoardResource.TABLEAU_COUNT:
		_sync_column(tableau_piles[col], board.tableau[col], card_nodes_by_name, instant)
	for i in BoardResource.FREE_COUNT:
		var card: CardResource = board.free[i]
		var cards_arr: Array = [] if card == null else [card]
		_sync_column(free_piles[i], cards_arr, card_nodes_by_name, instant)
	for i in BoardResource.HOME_COUNT:
		_sync_column(home_piles[i], board.home[i], card_nodes_by_name, instant)


## 1 つの Pile を board の対応する列と同期する。下から順に並べる。
## remove_card / add_card の副作用 update_card_ui() を避けるため、
## _held_cards と cards_node を直接操作し、最後に一度だけ UI を更新する。
static func _sync_column(pile: FreecellPile, cards_in_order: Array, card_nodes_by_name: Dictionary, instant: bool = false) -> void:
	# 期待する Card ノードのリストを組み立てる
	var desired: Array = []
	for card_res in cards_in_order:
		var key := card_name_for(card_res)
		if not card_nodes_by_name.has(key):
			push_error("BoardSync: card node not found for %s" % key)
			continue
		desired.append(card_nodes_by_name[key])

	# このパイルを離れるカードの card_container をクリア（update_card_ui なし）
	for c in pile._held_cards.duplicate():
		if not desired.has(c):
			c.card_container = null
	# _held_cards / _holding_cards を desired 順に完全に再構築する
	# _holding_cards はドロップ完了前に sync が走る場合に古いエントリが残るため、ここで強制クリアする
	pile._held_cards.clear()
	pile._holding_cards.clear()

	for card in desired:
		# card_container はフレームワークが先に書き換えるため信頼できない。
		# _held_cards を直接検索して他パイルの残留エントリを除去する。
		if card.card_container != null and card.card_container != pile:
			card.card_container._held_cards.erase(card)
			card.card_container = null
		# cards_node の子として管理する（global_position を保持したまま親を切り替える）
		if card.get_parent() != pile.cards_node:
			var saved_pos: Vector2 = card.global_position
			if card.get_parent() != null:
				card.get_parent().remove_child(card)
			pile.cards_node.add_child(card)
			card.global_position = saved_pos
		card.card_container = pile
		pile._held_cards.append(card)

	# cards_node の子順序を _held_cards と一致させる
	for i in pile._held_cards.size():
		pile.cards_node.move_child(pile._held_cards[i], i)

	if instant:
		_place_cards_instantly(pile)
	else:
		# z_index を確定してからアニメーション開始する。
		# update_card_ui 内の _update_target_z_index を先に呼ぶと
		# stored_z_index setter が z_index を上書きするため、
		# MOVING 中カードの z_index が意図せず変わる可能性がある。
		# ここで明示的に z_index を設定してから _update_target_positions のみ呼ぶ。
		for i in pile._held_cards.size():
			var card: Card = pile._held_cards[i]
			card.stored_z_index = i
		pile._update_target_positions()


## アニメーションなしでカードを正しい位置に直接配置する。初期配置専用。
static func _place_cards_instantly(pile: FreecellPile) -> void:
	for i in pile._held_cards.size():
		var card: Card = pile._held_cards[i]
		# 進行中の全 Tween をキャンセル
		if card.move_tween and card.move_tween.is_valid():
			card.move_tween.kill()
			card.move_tween = null
		if card.hover_tween and card.hover_tween.is_valid():
			card.hover_tween.kill()
			card.hover_tween = null
		# ドラッグ・ホバー等の中断状態をリセット
		card.is_pressed = false
		card.is_moving_to_destination = false
		card.is_returning_to_original = false
		card.current_state = DraggableObject.DraggableState.IDLE
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.scale = card.original_scale
		card.rotation = 0.0
		# z_index をインデックス順に正規化（is_pressed リセット後に呼ぶ）
		card.stored_z_index = i
		# 位置を直接確定
		var offset: Vector2 = pile._calculate_offset(i)
		card.global_position = pile.global_position + offset
		card.original_destination = card.global_position
	pile.update_card_ui()
