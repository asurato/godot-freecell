# フリーセル 実装TODO

## 現在のファイル構成

```
scripts/
├── resources/   ← データ定義（完成・変更なし）
│   ├── CardResource.gd
│   ├── ZoneRefResource.gd
│   ├── BoardResource.gd
│   ├── MoveResource.gd
│   ├── HistoryResource.gd
│   ├── SessionStatsResource.gd
│   ├── CumulativeStatsResource.gd
│   └── GameSnapshotResource.gd
└── logic/       ← これから実装する
    └── Game.gd  ← ファサード（スタブ済み）
```

## 設計方針

- Resource はデータ入れ物のまま。ロジックは `scripts/logic/` の静的メソッド集が Resource を引数で受け取って操作する
- 純粋ロジック層: `extends RefCounted`（Godot APIを使わない）
- テスト: 各ロジックファイルに対応する `*Test.gd` を同ディレクトリに置く（Gut）
- Godot層は純粋ロジック層の実装後に着手する

---

## フェーズ1: 純粋ロジック層

### 1-1 CardLogic.gd
カード値に関するユーティリティ。

```
scripts/logic/CardLogic.gd
scripts/logic/CardLogicTest.gd
```

実装内容:
- `color(card: CardResource) -> int` — スートから色（BLACK/RED）を返す
- `is_opposite_color(a, b: CardResource) -> bool`
- `is_one_less_than(a, b: CardResource) -> bool` — a.rank + 1 == b.rank
- `suit_name(card: CardResource) -> String` — "spades" 等
- `rank_token(card: CardResource) -> String` — ファイル名用（"A","02","K"等）
- `image_filename(card: CardResource) -> String` — "card_spades_A.png" 等
- `to_key(card: CardResource) -> String` — CardResource同士の同一性比較用キー
- `full_deck() -> Array[CardResource]` — 52枚のCardResource配列を返す

### 1-2 BoardLogic.gd
BoardResource の読み書き操作。

```
scripts/logic/BoardLogic.gd
scripts/logic/BoardLogicTest.gd
```

実装内容:
- タブロー操作: `tableau_top`, `tableau_push`, `tableau_pop`, `tableau_column`, `tableau_size`, `tableau_is_empty`, `tableau_empty_count`
- フリーセル操作: `free_get`, `free_set`, `free_clear`, `free_is_empty`, `free_empty_count`
- ホームセル操作: `home_top`, `home_push`, `home_pop`, `home_is_empty`, `home_size`
- `clone(board) -> BoardResource` — ディープコピー
- `init_empty(board: BoardResource)` — 全列・全枠を初期化（配列を正しいサイズでセットアップ）

### 1-3 DealerLogic.gd
シードからBoardResourceを生成する。

```
scripts/logic/DealerLogic.gd
scripts/logic/DealerLogicTest.gd
```

実装内容:
- `deal(seed: int) -> BoardResource` — 52枚をシードでシャッフルし8列に配る（左4列7枚、右4列6枚）

### 1-4 RuleJudge.gd
合法手判定。BoardResourceを読み取るのみ（変更しない）。

```
scripts/logic/RuleJudge.gd
scripts/logic/RuleJudgeTest.gd
```

実装内容:
- `is_legal_single(board, from: ZoneRefResource, to: ZoneRefResource) -> bool`
  - TABLEAU→TABLEAU: 色違い・ランク1つ小さい、または移動先が空列
  - TABLEAU/FREE→HOME: 同スートで昇順
  - TABLEAU→FREE: 移動先が空
  - HOME→*: 常に false（戻せない仕様）
- `home_index_for(board, card: CardResource) -> int` — 置けるホームセルインデックス（なければ -1）

### 1-5 CapacityCalc.gd
複数枚移動の枚数上限計算と合法判定。

```
scripts/logic/CapacityCalc.gd
scripts/logic/CapacityCalcTest.gd
```

実装内容:
- `max_movable(board, dest_col: int) -> int` — `(空フリーセル+1) × 2^(空タブロー列数)`、移動先が空列なら除外
- `is_legal_multi(board, from_col: int, to: ZoneRefResource, count: int) -> bool`
  - 連続性チェック（色違い降順）+ 枚数チェック
- `movable_count_from(board, col: int) -> int` — その列から実際に動かせる最大枚数

### 1-6 Mover.gd
BoardResourceにMoveResourceを適用・逆適用する。

```
scripts/logic/Mover.gd
scripts/logic/MoverTest.gd
```

実装内容:
- `apply_single(board, from, to: ZoneRefResource) -> MoveResource` — 移動を適用し記録を返す
- `revert_single(board, move: MoveResource)` — MoveResourceを使って逆適用
- `apply_multi(board, from_col: int, to: ZoneRefResource, count: int) -> Array[MoveResource]`

### 1-7 HistoryOps.gd
HistoryResourceのundo/redo操作。

```
scripts/logic/HistoryOps.gd
scripts/logic/HistoryOpsTest.gd
```

実装内容:
- `push(history, moves: Array[MoveResource])` — undoスタックに積む、redoスタックをクリア
- `undo(history, board) -> Array[MoveResource]` — undoスタックから取り出し逆適用、redoに積む（空なら空配列）
- `redo(history, board) -> Array[MoveResource]` — redoスタックから取り出し再適用、undoに積む（空なら空配列）
- `clear(history)` — 両スタックをクリア
- `can_undo(history) -> bool`
- `can_redo(history) -> bool`

### 1-8 WinJudge.gd
勝利判定。

```
scripts/logic/WinJudge.gd
scripts/logic/WinJudgeTest.gd
```

実装内容:
- `is_won(board) -> bool` — 全ホームセルの最上段がKINGなら true

### 1-9 SafeAutoSend.gd
自動安全送りの判定と実行。仕様 §3.5。

```
scripts/logic/SafeAutoSend.gd
scripts/logic/SafeAutoSendTest.gd
```

実装内容:
- `find_one(board) -> Dictionary` — 送れるカードが1枚でもあれば `{from, to}` を返す、なければ `{}`
  - ランクA/2は無条件
  - ランクN(≥3)は両対色スートのN-1がホームに上がっているときのみ
- `run_until_done(board, history, session) -> int` — 送れなくなるまで繰り返し、送った枚数を返す

### 1-10 SessionStats.gd
SessionStatsResourceの操作。

```
scripts/logic/SessionStats.gd
scripts/logic/SessionStatsTest.gd
```

実装内容:
- `tick(session, delta: float)` — running中のみelapsed_secondsを加算
- `record_move(session)` — moves+1、初回でrunning=true
- `stop(session)` — running=false
- `reset(session)` — 全フィールドを初期値に
- `format_elapsed(session) -> String` — "MM:SS"（1時間超は"H:MM:SS"）

### 1-11 CumulativeStats.gd
CumulativeStatsResourceの操作と永続化。

```
scripts/logic/CumulativeStats.gd
scripts/logic/CumulativeStatsTest.gd
```

実装内容:
- `record_win(cumulative)`
- `record_loss(cumulative)`
- `format_win_rate(cumulative) -> String` — "73.5%" or "-"
- `save_to_disk(cumulative)` — `user://cumulative_stats.tres` にResourceSaverで保存
- `load_from_disk() -> CumulativeStatsResource` — 存在しなければ new() を返す

---

## フェーズ2: Game.gd ファサードを実装する

`scripts/logic/Game.gd` のスタブを全実装する。

内部状態:
- `board`, `session`, `cumulative`, `history` の各Resource
- `_seed: int`
- `_won: bool`
- `_counted: bool` — 通算統計への計上済みフラグ

各メソッドの実装:
- `new_game(seed)` — `_finalize_unfinished` → DealerLogic.deal → HistoryOps.clear → SessionStats.reset → _won=false
- `restart()` — `new_game(_seed)`
- `try_move(from, to, count)` — RuleJudge + CapacityCalc + Mover + HistoryOps.push + SafeAutoSend.run_until_done
- `try_double_click(from)` — ホームセル→フリーセルの順で試みる + SafeAutoSend.run_until_done
- `undo()` — HistoryOps.undo + SafeAutoSend.run_until_done
- `redo()` — HistoryOps.redo + WinJudge + SafeAutoSend.run_until_done
- `is_won()`, `can_undo()`, `can_redo()` — 状態参照
- `tick(delta)` — SessionStats.tick

---

## フェーズ3: Godot層（UI）

純粋ロジック層完成後に着手。

- [ ] カードアセット・JSON準備（`assets/cards/`）
- [ ] カスタムCardFactory（`JsonCardFactory` を継承）
- [ ] `main.tscn` シーン構築（CardManager + Pile×16 + HUD）
- [ ] `FreecellPile.gd`（`Pile` を継承、`_card_can_be_added` で RuleJudge に委譲）
- [ ] `BoardSync.gd`（Game状態 → Pile配置の同期）
- [ ] `Main.gd`（エントリポイント、ボタン・tick・シグナル配線）
- [ ] 勝利ダイアログ
- [ ] Webエクスポート設定

---

## 完了基準

- Gut の全テストがパスする
- F5でゲームが起動し1ゲームを完走できる
- Undo/Redo/New/Restart が仕様通りに動く
- 自動安全送りが各操作後に発火する
- 通算統計がアプリ再起動後も残る
