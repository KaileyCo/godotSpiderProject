extends CanvasLayer
var currItems = 0 
var select = 0 

func _on_close_pressed(): # Called when the Close button is pressed.
	get_node("Anim").play("TransOut") #Play trans out 
	await get_node("Anim").animation_finished	# Wait until the closing animation finishes.

	get_tree().paused = false


func switchItems(select): # Updates the shop display to show the selected item.
	for i in range(Global.items.size()): 	# for loop through all the items stored in the Global items dictionary.
		if select == i:
			currItems = select
			get_node("Control/AnimSprite").play(Global.items[currItems]["Name"])	# Display the item's name in the shop.
			get_node("Control/Name").text = Global.items[currItems]["Name"]			# Display the item's description.

			get_node("Control/Des").text = Global.items[currItems]["Des"]
			get_node("Control/Des").text += "\nCost:" + str(Global.items[currItems]["Cost"])



func _on_buy_pressed() -> void:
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

		print("Score: ", GameState.score)
		print(Global.inventory)

	else:
		print("Not enough coins!")


func _on_next_pressed() -> void: #Next
	pass # Replace with function body.
	switchItems(currItems+1)



func _on_prev_pressed() -> void: #Previous
	switchItems(currItems-1)
