class_name CardModel
extends RefCounted

enum Suit { SPADES, HEARTS, DIAMONDS, CLUBS }
enum CardColor { BLACK, RED }

const RANK_ACE := 1
const RANK_KING := 13

var suit: int
var rank: int


func _init(p_suit: int, p_rank: int) -> void:
	assert(p_suit >= Suit.SPADES and p_suit <= Suit.CLUBS, "Invalid suit")
	assert(p_rank >= RANK_ACE and p_rank <= RANK_KING, "Invalid rank")
	suit = p_suit
	rank = p_rank


func color() -> int:
	if suit == Suit.SPADES or suit == Suit.CLUBS:
		return CardColor.BLACK
	return CardColor.RED


func is_opposite_color(other: CardModel) -> bool:
	return color() != other.color()


func is_one_less_than(other: CardModel) -> bool:
	return rank + 1 == other.rank


func equals(other: CardModel) -> bool:
	if other == null:
		return false
	return suit == other.suit and rank == other.rank


func to_string_repr() -> String:
	return "%s_%s" % [_suit_name(suit), _rank_name(rank)]


func image_filename() -> String:
	return "card_%s_%s.png" % [_suit_name(suit), _rank_filename_token(rank)]


static func full_deck() -> Array:
	var deck := []
	for s in [Suit.SPADES, Suit.HEARTS, Suit.DIAMONDS, Suit.CLUBS]:
		for r in range(RANK_ACE, RANK_KING + 1):
			deck.append(CardModel.new(s, r))
	return deck


static func _suit_name(s: int) -> String:
	match s:
		Suit.SPADES: return "spades"
		Suit.HEARTS: return "hearts"
		Suit.DIAMONDS: return "diamonds"
		Suit.CLUBS: return "clubs"
	return "unknown"


static func _rank_name(r: int) -> String:
	match r:
		1: return "A"
		11: return "J"
		12: return "Q"
		13: return "K"
	return str(r)


static func _rank_filename_token(r: int) -> String:
	match r:
		1: return "A"
		11: return "J"
		12: return "Q"
		13: return "K"
	if r < 10:
		return "0%d" % r
	return str(r)
