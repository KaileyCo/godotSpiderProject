extends Area2D 

var direction: Vector2 = Vector2.ZERO
var speed: float = 400.0

func _ready():
	print("Web spawned!")
	body_entered.connect(_on_body_entered)

func _physics_process(delta):
	global_position += direction * speed * delta
	rotation = direction.angle()

func _on_body_entered(body):
	print("Web hit enemy")
	if body.is_in_group("enemies"):
		body.get_stunned()
		queue_free()

func _on_visible_on_screen_enabler_2d_screen_exited() -> void:
	queue_free()
