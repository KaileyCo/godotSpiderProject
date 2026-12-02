extends CanvasLayer

var inventory_open = false ## checks if inv is open or closed

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()

func _process(delta: float) -> void:
	pass

func _on_close_pressed() -> void:
	get_node("Anim").play("TransOut")
	await get_node("Anim").animation_finished
	hide()
	inventory_open = false

func _input(event): ## detects input from player
	if event.is_action_pressed("Inv") and not event.is_echo():
		if inventory_open == false:
			show() ## MAKE THE INVENTORY VISIBLE AGAIN
			get_node("Anim").play("TransIn")
			inventory_open = true
		else:
			get_node("Anim").play("TransOut")
			inventory_open = false

		get_node("InvContainer").fillInventorySlots()
