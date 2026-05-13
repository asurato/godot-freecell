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
static func sync(board: BoardResource, tableau_piles: Array, free_piles: Array, home_piles: Array, card_nodes_by_name: Dictionary) -> void:
	for col in BoardResource.TABLEAU_COUNT:
		_sync_column(tableau_piles[col], board.tableau[col], card_nodes_by_name)
	for i in BoardResource.FREE_COUNT:
		var card: CardResource = board.free[i]
		var cards_arr: Array = [] if card == null else [card]
		_sync_column(free_piles[i], cards_arr, card_nodes_by_name)
	for i in BoardResource.HOME_COUNT:
		_sync_column(home_piles[i], board.home[i], card_nodes_by_name)


## 1 つの Pile を board の対応する列と同期する。下から順に並べる。
static func _sync_column(pile: FreecellPile, cards_in_order: Array, card_nodes_by_name: Dictionary) -> void:
	# 期待する Card ノードを順に並べる
	var desired: Array = []
	for card_res in cards_in_order:
		var key := card_name_for(card_res)
		if not card_nodes_by_name.has(key):
			push_error("BoardSync: card node not found for %s" % key)
			continue
		desired.append(card_nodes_by_name[key])

	# pile から不要なカードを除外
	for c in pile._held_cards.duplicate():
		if not desired.has(c):
			pile.remove_card(c)

	# 不足分を加える / 順序を合わせる
	for i in desired.size():
		var card: Card = desired[i]
		if not pile._held_cards.has(card):
			# 他の pile に居る場合は除去
			if card.card_container != null and card.card_container != pile:
				card.card_container.remove_card(card)
			pile.add_card(card, i)
		else:
			# 既にあるが位置が違う
			var current_idx := pile._held_cards.find(card)
			if current_idx != i:
				pile._held_cards.remove_at(current_idx)
				pile._held_cards.insert(i, card)
				pile.cards_node.move_child(card, i)

	pile.update_card_ui()
