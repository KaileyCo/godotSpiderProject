extends CanvasLayer

var currItems = 0
var select = 0

func _ready(): #ints the first item in global.gd as soon as shops enters the scene 
	switchItems(0)

func _on_close_pressed():
	get_node("Anim").play("TransOut")
	await get_node("Anim").animation_finished

	get_tree().paused = false


func switchItems(select):
	if Global.items.size() == 0:
		return

	currItems = posmod(select, Global.items.size())

	get_node("Control/AnimSprite").play(Global.items[currItems]["Name"])
	get_node("Control/Label").text = Global.items[currItems]["Name"]

	get_node("Control/Des").text = Global.items[currItems]["Des"]
	get_node("Control/Des").text += "\nCost:" + str(Global.items[currItems]["Cost"])


func buyItem():
	var hasItem = false
	var cost = Global.items[currItems]["Cost"]

	if GameState.score >= cost:

		for i in Global.inventory:
			if Global.inventory[i]["Name"] == Global.items[currItems]["Name"]:
				Global.inventory[i]["Count"] += 1
				hasItem = true
				break

		if hasItem == false:
			var tempDic = Global.items[currItems].duplicate(true)
			tempDic["Count"] = 1

			Global.inventory[Global.inventory.size()] = tempDic

		GameState.score -= cost
		

		get_node("/root/Game/GameManager").update_score()####

		print("Score: ", GameState.score)
		print(Global.inventory)

	else:
		print("Not enough coins!")


func _on_next_pressed() -> void:
	switchItems(currItems + 1)

func _on_prev_pressed() -> void:
	switchItems(currItems - 1)

func _on_buy_pressed() -> void:
	buyItem()
