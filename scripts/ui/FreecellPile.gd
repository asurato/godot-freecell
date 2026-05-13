@tool
## フリーセル用 Pile。ゾーン種別とインデックスを保持し、合法判定を Game に委譲する。
class_name FreecellPile
extends Pile

## 紐付くゾーン種別（TABLEAU / FREE / HOME）。
@export var zone_type: int = ZoneRefResource.Zone.TABLEAU
## ゾーン内インデックス（タブロー列番号 / フリーセル枠 / ホームセル枠）。
@export var zone_index: int = 0

var game: Game = null
## ドロップ受理時に呼ばれる。引数は (from_pile, to_pile, cards)。
var on_drop_callable: Callable = Callable()
## カード押下時に呼ばれる。引数は (pile, card)。ダブルクリック検出用。
var on_card_pressed_callable: Callable = Callable()


## 自身のゾーン参照を返す。
func zone_ref() -> ZoneRefResource:
	var ref := ZoneRefResource.new()
	ref.zone = zone_type
	ref.index = zone_index
	return ref


## ドロップ可否を Game.can_move に委譲する。
## 初期生成時（カードがまだどの container にも所属していない）は無条件で受け入れる。
func _card_can_be_added(cards: Array) -> bool:
	if cards == null or cards.is_empty():
		return false
	var src_card: Card = cards[0]
	if src_card.card_container == null:
		return true
	if game == null:
		return false
	if not (src_card.card_container is FreecellPile):
		return false
	var from_pile: FreecellPile = src_card.card_container
	if from_pile == self:
		return false
	return game.can_move(from_pile.zone_ref(), zone_ref(), cards.size())


## ドロップ受理時、ロジック層へ移動を伝え、外部コールバックで再描画させる。
func move_cards(cards: Array, _index: int = -1, _with_history: bool = true) -> bool:
	if cards == null or cards.is_empty():
		return false
	if not _card_can_be_added(cards):
		return false
	var src_card: Card = cards[0]
	var from_pile: FreecellPile = src_card.card_container
	if on_drop_callable.is_valid():
		on_drop_callable.call(from_pile, self, cards)
	return true


func on_card_pressed(card: Card) -> void:
	if on_card_pressed_callable.is_valid():
		on_card_pressed_callable.call(self, card)
