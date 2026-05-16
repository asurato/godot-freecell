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
- [x] カードアセット・JSON準備（`assets/cards/`）
- [x] カスタムCardFactory（`JsonCardFactory` を継承）

### A-2 シーン構築
- [x] `main.tscn` シーン構築（CardManager + Pile×16 + HUD）
- [x] `FreecellPile.gd`（`Pile` を継承、`_card_can_be_added` で `game.can_move` に委譲）
- [x] `BoardSync.gd`（Game状態 → Pile配置の同期）
- [x] `Main.gd`（`game.move` / `game.double_click` の呼び出し、New/Restart ボタン配線）

### A-3 動作確認
- [x] F5でゲームが起動する
- [x] カードをドラッグして合法な手だけ動く
- [x] ダブルクリックでホーム/フリーセルへ送れる
- [x] 勝利判定が働く

### A-4 UI統合テスト
- [x] `BoardSyncTest.gd` — card_name_for / sync / Game.move→sync 統合フロー
- [x] `FreecellPileTest.gd` — zone_ref / _card_can_be_added 委譲 / hold_card

---

## イテレーション B: Undo/Redo

### B-1 ロジック層
- [ ] `HistoryOps.gd` — `push` / `undo` / `redo` / `clear` / `can_undo` / `can_redo`
- [ ] `HistoryOpsTest.gd`

### B-2 Game.gd
- [ ] `undo()` / `redo()` を HistoryOps に接続

### B-3 UI層・動作確認
- [ ] Undo/Redo ボタンを `Main.gd` に配線
- [ ] Undo/Redo が仕様通りに動く

---

## イテレーション C: 自動安全送り

### C-1 ロジック層
- [ ] `SafeAutoSend.gd` — `find_one` / `run_until_done`
- [ ] `SafeAutoSendTest.gd`

### C-2 Game.gd
- [ ] `move` / `double_click` / `undo` / `redo` の後に `SafeAutoSend.run_until_done` を追加

### C-3 UI層・動作確認
- [ ] 各操作後に自動安全送りが発火する

---

## イテレーション D: 統計・永続化

### D-1 ロジック層
- [ ] `SessionStatsOps.gd` — `tick` / `record_move` / `stop` / `reset` / `format_elapsed`
- [ ] `SessionStatsOpsTest.gd`
- [ ] `CumulativeStatsOps.gd` — `record_win` / `record_loss` / `format_win_rate`
- [ ] `CumulativeStatsOpsTest.gd`

### D-2 Game.gd
- [ ] `tick(delta)` を SessionStatsOps に接続
- [ ] `move` に `SessionStatsOps.record_move` を追加
- [ ] `_counted` フラグと通算統計への計上（`record_win` / `record_loss`）

### D-3 UI層・動作確認
- [ ] HUD に手数・タイムを表示
- [ ] 通算統計を `ResourceSaver` / `ResourceLoader` で永続化
- [ ] アプリ再起動後も統計が残る

---

## イテレーション E: 仕上げ

- [ ] 勝利ダイアログ
- [ ] Webエクスポート設定
- [ ] 全体動作確認・バグ修正

---

## 完了基準

- Gut の全テストがパスする
- F5でゲームが起動し1ゲームを完走できる
- Undo/Redo/New/Restart が仕様通りに動く
- 自動安全送りが各操作後に発火する
- 通算統計がアプリ再起動後も残る
