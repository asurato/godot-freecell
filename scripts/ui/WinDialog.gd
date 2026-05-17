## 勝利時に表示するモーダルパネル。時間・手数を表示し New Game ボタンを提供する。
class_name WinDialog
extends Control

signal new_game_requested

@export var time_label_path: NodePath
@export var moves_label_path: NodePath
@export var new_button_path: NodePath


func _ready() -> void:
	hide()
	if new_button_path != NodePath():
		(get_node(new_button_path) as Button).pressed.connect(_on_new_pressed)


## 勝利ダイアログを表示する。elapsed_text は "MM:SS" 形式、moves は手数。
func show_win(elapsed_text: String, moves: int) -> void:
	if time_label_path != NodePath():
		(get_node(time_label_path) as Label).text = elapsed_text
	if moves_label_path != NodePath():
		(get_node(moves_label_path) as Label).text = str(moves) + " moves"
	show()


func _on_new_pressed() -> void:
	hide()
	new_game_requested.emit()
