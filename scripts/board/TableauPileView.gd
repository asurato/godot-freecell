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
	# Re-entry guard: when we transition trailing cards to HOLDING below, each
	# of them re-enters this method via Card._enter_state. Skip duplicates.
	if _holding_cards.has(card):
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
	# Whole run is grabbed. Append them all and then transition the trailing
	# cards into the HOLDING state so each one independently follows the cursor
	# (preserving its own offset relative to the user's grip point).
	for c in run:
		_holding_cards.append(c)
	for i in range(1, run.size()):
		var c: Card = run[i]
		# Skip if this card isn't in the tree yet (unit tests stage piles
		# without instancing the full scene). HOLDING state needs a viewport.
		if not c.is_inside_tree():
			continue
		c.change_state(DraggableObject.DraggableState.HOLDING)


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
	# The addon's CardContainer._move_cards reverse-iterates the input and
	# inserts each card at the same index, so it expects cards in TOP-to-BOTTOM
	# order (top first). Our drag pipeline (hold_card) builds the run in
	# BOTTOM-to-TOP order. Reverse here before delegating so the destination
	# pile ends up with the bottom-most card lowest in the stack.
	var ordered := cards.duplicate()
	ordered.reverse()
	var ok := super.move_cards(ordered, index, false)  # disable addon's own history
	if ok and not Engine.is_editor_hint():
		var main = _find_main()
		if main != null:
			main.on_cards_moved(sources, self, cards)
	return ok


# Override Pile's per-card interaction toggle so non-top tableau cards still
# *visually* react only when they could actually be picked up. A card is
# pickable iff the run from itself to the top of the pile is a valid
# opposite-color descending sequence.
func _update_target_positions() -> void:
	var last_index = _held_cards.size() - 1
	if last_index < 0:
		last_index = 0
	var last_offset := _calculate_offset(last_index)
	if enable_drop_zone and align_drop_zone_with_top_card:
		drop_zone.change_sensor_position_with_offset(last_offset)

	# Find the lowest index whose run-to-top is valid; that card and everything
	# above it is pickable. Cards below are inert (no hover, no drag).
	var pickable_from := _held_cards.size() - 1  # default: only the top
	if _held_cards.size() >= 2:
		for i in range(_held_cards.size() - 2, -1, -1):
			var run := []
			for j in range(i, _held_cards.size()):
				run.append(_held_cards[j])
			if _run_is_valid(run):
				pickable_from = i
			else:
				break

	for i in range(_held_cards.size()):
		var card = _held_cards[i]
		var offset := _calculate_offset(i)
		var target_pos := global_position + offset
		card.show_front = card_face_up
		card.move(target_pos, 0)

		if not allow_card_movement:
			card.can_be_interacted_with = false
		else:
			card.can_be_interacted_with = i >= pickable_from


func _find_main():
	var n = get_parent()
	while n != null:
		if n.has_method("can_drop_on_tableau"):
			return n
		n = n.get_parent()
	return null
