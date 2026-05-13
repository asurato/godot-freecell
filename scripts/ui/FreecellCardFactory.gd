@tool
## JSON 定義を持たずカード名から card_info を導出する CardFactory。
##
## カード名規約: `card_<suit>_<rank>` (例: `card_spades_A`, `card_clubs_10`)。
## png は `card_asset_dir` 直下に同名で配置する想定。
class_name FreecellCardFactory
extends JsonCardFactory

const SUITS := ["spades", "hearts", "diamonds", "clubs"]
const RANKS := ["A", "02", "03", "04", "05", "06", "07", "08", "09", "10", "J", "Q", "K"]

## 52枚分の card_info と front テクスチャをキャッシュへ展開する。
func preload_card_data() -> void:
	for suit in SUITS:
		for i in RANKS.size():
			var rank: String = RANKS[i]
			var card_name := "card_%s_%s" % [suit, rank]
			var image_name := card_name + ".png"
			var texture := _load_image(card_asset_dir + "/" + image_name)
			if texture == null:
				continue
			preloaded_cards[card_name] = {
				"info": {
					"name": card_name,
					"front_image": image_name,
					"suit": suit,
					"rank": i + 1,
				},
				"texture": texture,
			}
