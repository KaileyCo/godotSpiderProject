extends GridContainer

@onready var item = preload("res://Scenes/slots.tscn")
var invSize = 3

func _ready():
	for i in invSize:
		var itemTemp = item.instantiate()
		add_child(itemTemp)

	fillInventorySlots()


func fillInventorySlots():

	# Empty all slots first
	for i in invSize:
		var slot = get_child(i)
		slot.hasItem = false
		slot.ItemName = ""
		slot.ItemDes = ""
		slot.ItemCost = 0
		slot.ItemCount = 0
		slot.get_node("Icon").texture = null
		slot.get_node("Count").text = ""

	# Fill slots with items currently in inventory
	for i in Global.inventory:
		var slot = get_child(i)

		slot.ItemName = Global.inventory[i]["Name"]
		slot.ItemDes = Global.inventory[i]["Des"]
		slot.ItemCost = Global.inventory[i]["Cost"]
		slot.ItemCount = Global.inventory[i]["Count"]

		slot.get_node("Icon").texture = Global.inventory[i]["Icon"]
		slot.get_node("Count").text = str(Global.inventory[i]["Count"])
		slot.hasItem = true
