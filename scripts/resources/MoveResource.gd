class_name MoveResource
extends Resource

# 1 枚のカード移動を記録する不変データ。
# どのカードがどこから（from）どこへ（to）動いたかを保持する。

@export var card: CardResource
@export var from: ZoneRefResource
@export var to: ZoneRefResource
