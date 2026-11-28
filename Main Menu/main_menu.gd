extends Control

func _ready() -> void:
	$Panel/VBoxContainer.show()
	$Panel/Label.show()
	$"Settings Menu".hide()

func _on_start_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/scene_one.tscn")



func _on_options_button_pressed() -> void:
	$Panel/VBoxContainer.hide()
	$"Settings Menu".show()


func _on_exit_button_pressed() -> void:
	get_tree().exit()
