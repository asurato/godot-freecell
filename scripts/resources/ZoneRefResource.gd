class_name ZoneRefResource
extends Resource

# 盤面上の位置を表す参照（ゾーン種別 + そのゾーン内のインデックス）。
# 不変として扱う想定。

enum Zone { TABLEAU, FREE, HOME }

@export var zone: int = Zone.TABLEAU
@export var index: int = 0
