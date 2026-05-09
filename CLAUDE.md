# フリーセル — Claude Code 作業ガイド

## 作業を始める前にすること

- docs以下の文書を読み込む
- @TODO.md を読み込む


## コメント規約

GDScript のコメントは `##`（ドキュメントコメント）を使う。

- **クラス宣言の直前**: そのクラスの責務を1〜2行で説明する
- **メソッド宣言の直前**: そのメソッドが「何を」「何を返すか」を1行で説明する

```gdscript
## BoardResource の読み書き操作をまとめた静的メソッド集。
class_name BoardOps

## 指定列の最上段カードを返す。列が空なら null。
static func tableau_top(board: BoardResource, col: int) -> CardResource:
    ...
```

## クラス継承規約

静的メソッドしか持たないクラスは `extends` を書かない。

```gdscript
## 合法手判定をまとめた静的メソッド集。
class_name RuleJudge

static func is_legal_single(...) -> bool:
    ...
```

インスタンス化しないため `extends RefCounted` は不要で、継承は誤解を招く。

## コメント規約

書かなくてよいコメント:

- メソッド名やシグネチャから自明な内容（`## size を返す` など）
- 実装の手順説明（WHY でなく WHAT の説明）
- タスク・PR・修正理由への言及（コミットメッセージに書く）
