extends Control

@onready var main = $".." 

func _on_resume_pressed():
	main.PauseMenu()
	

func _on_settings_pressed():
	hide()
	get_parent().get_node("SettingsMenu").show()


func _on_exit_pressed():
	get_tree().change_scene_to_file("res://Main Menu/Main Menu.tscn")
