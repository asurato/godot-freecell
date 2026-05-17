# フリーセル 実装TODO

## 設計方針

- Resource はデータ入れ物のまま。ロジックは `scripts/logic/` の静的メソッド集が Resource を引数で受け取って操作する
- 純粋ロジック層: `extends RefCounted`（Godot APIを使わない）
- テスト: 各ロジックファイルに対応する `*Test.gd` を同ディレクトリに置く（Gut）
- **イテレーション方針**: 機能ごとに ロジック層 → Game.gd → UI層 の順に実装し、都度 F5 で挙動を確認する

---

## 完了済み（1-1〜1-7・Game.gd基盤・イテレーション A）

- CardUtil / BoardOps / Dealer / RuleJudge / CapacityRule / Mover / WinJudge — Gut テストすべてパス
- Game.gd: `new_game` / `restart` / `can_move` / `move` / `double_click` / `is_won` / `can_undo` / `can_redo`
- FreecellCardFactory / FreecellPile / BoardSync / Main — 実装・F5動作確認済み
- UI統合テスト（`test/ui/BoardSyncTest.gd` / `test/ui/FreecellPileTest.gd`）— 全32件パス

---

## イテレーション A: 基本操作で1ゲーム完走 ✅

undo/SafeAutoSendなしで、カードを動かして勝利できる最小構成を作る。

### A-1 カードアセット準備

- [X] カードアセット・JSON準備（`assets/cards/`）
- [X] カスタムCardFactory（`JsonCardFactory` を継承）

### A-2 シーン構築

- [X] `main.tscn` シーン構築（CardManager + Pile×16 + HUD）
- [X] `FreecellPile.gd`（`Pile` を継承、`_card_can_be_added` で `game.can_move` に委譲）
- [X] `BoardSync.gd`（Game状態 → Pile配置の同期）
- [X] `Main.gd`（`game.move` / `game.double_click` の呼び出し、New/Restart ボタン配線）

### A-3 動作確認

- [X] F5でゲームが起動する
- [X] カードをドラッグして合法な手だけ動く
- [X] ダブルクリックでホーム/フリーセルへ送れる
- [X] 勝利判定が働く

### A-4 UI統合テスト

- [X] `BoardSyncTest.gd` — card_name_for / sync / Game.move→sync 統合フロー
- [X] `FreecellPileTest.gd` — zone_ref / _card_can_be_added 委譲 / hold_card

---

## イテレーション B: Undo/Redo

### B-1 ロジック層

- [X] `HistoryOps.gd` — `push` / `undo` / `redo` / `clear` / `can_undo` / `can_redo`
- [X] `HistoryOpsTest.gd`

### B-2 Game.gd

- [X] `undo()` / `redo()` を HistoryOps に接続

### B-3 UI層・動作確認

- [X] Undo/Redo ボタンを `Main.gd` に配線
- [X] Undo/Redo が仕様通りに動く

---

## イテレーション C: 自動安全送り ✅

### C-1 ロジック層

- [X] `SafeAutoSend.gd` — `find_one` / `run_until_done`
- [X] `SafeAutoSendTest.gd`

### C-2 Game.gd

- [X] `move` / `double_click` / `undo` / `redo` の後に `SafeAutoSend.run_until_done` を追加

### C-3 UI層・動作確認

- [X] 各操作後に自動安全送りが発火する（ロジック層で完結、Gut 165件パス）

---

## イテレーション D: 統計・永続化

### D-1 ロジック層

- [X] `SessionStatsOps.gd` — `tick` / `record_move` / `stop` / `reset` / `format_elapsed`
- [X] `SessionStatsOpsTest.gd`
- [X] `CumulativeStatsOps.gd` — `record_win` / `record_loss` / `format_win_rate`
- [X] `CumulativeStatsOpsTest.gd`

### D-2 Game.gd

- [X] `tick(delta)` を SessionStatsOps に接続
- [X] `move` に `SessionStatsOps.record_move` を追加
- [X] `_counted` フラグと通算統計への計上（`record_win` / `record_loss`）

### D-3 UI層・動作確認

- [X] HUD に手数・タイムを表示
- [X] 通算統計を `ResourceSaver` / `ResourceLoader` で永続化
- [X] アプリ再起動後も統計が残る

---

## イテレーション E: 仕上げ

- [x] 勝利ダイアログ（WinDialog.gd + main.tscn に追加）
- [x] DEV用 Save/Load ボタンを削除
- [x] Webエクスポート設定（export_presets.cfg 作成）
- [x] 全体動作確認・バグ修正（F5 で通しプレイ）

---

## 完了基準

- Gut の全テストがパスする
- F5でゲームが起動し1ゲームを完走できる
- Undo/Redo/New/Restart が仕様通りに動く
- 自動安全送りが各操作後に発火する
- 通算統計がアプリ再起動後も残る
