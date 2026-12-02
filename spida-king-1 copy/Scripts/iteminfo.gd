extends CanvasLayer

var ItemName = ""
var ItemDes = ""
var ItemCost = 0 
var ItemCount =0

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
	
func updateInfo():
	show()
	get_node("Title").text = ItemName
	get_node("Des").text = ItemDes + "\nCost: " + str(ItemCost)
	$Anim.play("TransIn")




func _on_close_pressed() -> void:
	$Anim.play("TransOut")
	await $Anim.animation_finished
	hide()
	offset = Vector2.ZERO
	get_node("../").process_mode = Node.PROCESS_MODE_ALWAYS



func _on_use_pressed() -> void:
	for i in Global.inventory: ##need to find item we are actually using 
		if Global.inventory[i]["Name"] == ItemName: #finding in in inventory
			ItemCount -= 1 
			if ItemCount == 0:
				#removing item from inv then update inv
				var tempDic = {}
				for x in Global.inventory:
					if x > i:
						tempDic[x-1] = Global.inventory[x]
					elif x < i:
							tempDic[x] = Global.inventory[x] #if it doesnt have the key 0 then add key from Global inventory
				Global.inventory.clear()
				Global.inventory = tempDic
				_on_close_pressed()
			else:
				Global.inventory[i]["Count"] -= 1
			get_node("../InvContainer").fillInventorySlots()
	print(Global.inventory)
