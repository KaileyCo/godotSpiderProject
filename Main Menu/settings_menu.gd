extends Control

func _ready():
	hide()

func _on_volume_value_changed(value: float):
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Main Menu Music"),value)



func _on_mute_toggled(toggled_on: bool):
	AudioServer.set_bus_mute(0,toggled_on)
	


func _on_return_button_pressed():
	hide()
	get_parent().get_node("Panel/VBoxContainer").show()
