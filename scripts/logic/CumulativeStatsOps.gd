## CumulativeStatsResource の更新操作をまとめた静的メソッド集。
class_name CumulativeStatsOps

## プレイ回数と勝利回数を更新する。
static func record_win(cum: CumulativeStatsResource) -> void:
	cum.played += 1
	cum.won += 1


## プレイ回数のみ更新する（敗北/中断時）。
static func record_loss(cum: CumulativeStatsResource) -> void:
	cum.played += 1


## 勝率を "73.5%" 形式で返す。プレイ回数が0なら "-"。
static func format_win_rate(cum: CumulativeStatsResource) -> String:
	if cum.played == 0:
		return "-"
	var rate := 100.0 * cum.won / cum.played
	return "%.1f%%" % rate
