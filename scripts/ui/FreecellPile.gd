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

const _BORDER_COLOR := Color(1.0, 1.0, 1.0, 0.35)
const _BORDER_WIDTH := 2.0


## 自身のゾーン参照を返す。
func zone_ref() -> ZoneRefResource:
	var ref := ZoneRefResource.new()
	ref.zone = zone_type
	ref.index = zone_index
	return ref


## パイルの枠線を描画する。
func _draw() -> void:
	super._draw()
	if Engine.is_editor_hint():
		return
	var size := card_manager.card_size if card_manager != null else Vector2(100, 140)
	draw_rect(Rect2(Vector2.ZERO, size), _BORDER_COLOR, false, _BORDER_WIDTH)


## update_card_ui() のたびに再描画を要求して枠を維持する。
func update_card_ui() -> void:
	super.update_card_ui()
	queue_redraw()


## ドラッグ中、_holding_cards の2枚目以降をリーダーカードに追従させる。
func _process(_delta: float) -> void:
	if _holding_cards.size() < 2:
		return
	var leader: Card = _holding_cards[0]
	if leader.current_state != DraggableObject.DraggableState.HOLDING:
		return
	for i in range(1, _holding_cards.size()):
		var follower: Card = _holding_cards[i]
		follower.global_position = leader.global_position + Vector2(0, stack_display_gap * i)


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


## タブロー列のカードの操作可否を更新する。
## 最上段から連続する「色違い・降順」の連をすべて操作可能にする。
func _update_target_positions() -> void:
	super._update_target_positions()
	if zone_type != ZoneRefResource.Zone.TABLEAU:
		return
	if not allow_card_movement:
		return
	var n := _held_cards.size()
	if n == 0:
		return
	# 最上段から上に向かって連続する合法連の開始インデックスを求める
	var seq_start := n - 1
	for i in range(n - 2, -1, -1):
		if _is_valid_sequence(_held_cards[i], _held_cards[i + 1]):
			seq_start = i
		else:
			break
	for i in range(n):
		_held_cards[i].can_be_interacted_with = (i >= seq_start)


## 押されたカード以下の全カードを _holding_cards に加える。
func hold_card(card: Card) -> void:
	if not _held_cards.has(card):
		return
	if zone_type != ZoneRefResource.Zone.TABLEAU:
		if not _holding_cards.has(card):
			_holding_cards.append(card)
		return
	var idx := _held_cards.find(card)
	for i in range(idx, _held_cards.size()):
		var c: Card = _held_cards[i]
		if not _holding_cards.has(c):
			_holding_cards.append(c)


func on_card_pressed(card: Card) -> void:
	if on_card_pressed_callable.is_valid():
		on_card_pressed_callable.call(self, card)


## upper(下側)と lower(上側)が「色違い・降順」の合法連かを card_info から判定する。
static func _is_valid_sequence(upper: Card, lower: Card) -> bool:
	var u := upper.card_info
	var l := lower.card_info
	if u.is_empty() or l.is_empty():
		return false
	var rank_ok: bool = (u["rank"] == l["rank"] + 1)
	var color_ok: bool = (_is_red(u["suit"]) != _is_red(l["suit"]))
	return rank_ok and color_ok


static func _is_red(suit: String) -> bool:
	return suit == "hearts" or suit == "diamonds"
