@tool
class_name TableauPileView
extends Pile

@export var column_index: int = 0


func hold_card(card: Card) -> void:
	if not _held_cards.has(card):
		return
	if Engine.is_editor_hint():
		_holding_cards.append(card)
		return
	var idx := _held_cards.find(card)
	# Build the run from `card` (inclusive) up to the top of the pile.
	var run := []
	for i in range(idx, _held_cards.size()):
		run.append(_held_cards[i])
	# If it's not a valid opposite-color descending run, only the top card may
	# be picked up (single-card drag).
	if not _run_is_valid(run):
		if card == _held_cards[_held_cards.size() - 1]:
			_holding_cards.append(card)
		return
	# Otherwise attach the entire run.
	for c in run:
		_holding_cards.append(c)


func _run_is_valid(run: Array) -> bool:
	if run.size() <= 1:
		return true
	# Each card except the first must be one less and opposite-color of the
	# card below it. The cards' rank/color come from card_info (set by JsonCardFactory).
	for i in range(run.size() - 1):
		var a: Dictionary = run[i].card_info
		var b: Dictionary = run[i + 1].card_info
		var rank_a := int(a.get("rank", 0))
		var rank_b := int(b.get("rank", 0))
		if rank_a - 1 != rank_b:
			return false
		if _is_red(a.get("suit", "")) == _is_red(b.get("suit", "")):
			return false
	return true


func _is_red(suit_name: String) -> bool:
	return suit_name == "hearts" or suit_name == "diamonds"


func _card_can_be_added(cards: Array) -> bool:
	if Engine.is_editor_hint():
		return true
	if cards.is_empty():
		return false
	var main = _find_main()
	if main == null:
		return false
	return main.can_drop_on_tableau(self, cards)


func move_cards(cards: Array, index: int = -1, with_history: bool = true) -> bool:
	# Capture source cards' originating containers BEFORE the parent moves them.
	var sources: Array = []
	for c in cards:
		sources.append(c.card_container)
	var ok := super.move_cards(cards, index, false)  # disable addon's own history
	if ok and not Engine.is_editor_hint():
		var main = _find_main()
		if main != null:
			main.on_cards_moved(sources, self, cards)
	return ok


func _find_main():
	var n = get_parent()
	while n != null:
		if n.has_method("can_drop_on_tableau"):
			return n
		n = n.get_parent()
	return null
