class_name CardResource
extends Resource

# カードの値オブジェクト。スート（suit）とランク（rank）を保持する。
# 不変として扱う想定（生成後に書き換えない）。

enum Suit { SPADES, HEARTS, DIAMONDS, CLUBS }
enum CardColor { BLACK, RED }

const RANK_ACE := 1
const RANK_KING := 13

@export var suit: int = Suit.SPADES
@export var rank: int = RANK_ACE
