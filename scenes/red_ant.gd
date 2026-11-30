extends CharacterBody2D
@onready var health = $Health
@onready var health_bar = $HealthBar

@export var patrol_speed: float = 60.0
@export var patrol_distance: float = 150.0

@export var contact_damage: int = 20
@export var damage_cooldown: float = 3.0

@onready var stun_cooldown = $Stunned

var damage_timer: float = 0.0
var starting_x: float
var patrol_direction: int = 1

enum State{
	WALKING,
	STUNNED
}

var currentState = State.WALKING

func _physics_process(delta: float) -> void:
	if damage_timer > 0.0:
		damage_timer -= delta
	# Apply gravity
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Move in the current direction
	velocity.x = patrol_direction * patrol_speed

	move_and_slide()

	# Turn around when hitting a wall
	if is_on_wall():
		patrol_direction *= -1

	# Turn around when reaching patrol boundaries
	elif global_position.x >= starting_x + patrol_distance:
		patrol_direction = -1
	elif global_position.x <= starting_x - patrol_distance:
		patrol_direction = 1
		
	
	##Flip Sprite
	if patrol_direction > 0:
		$AntSprite.flip_h = true
	elif patrol_direction < 0:
		$AntSprite.flip_h = false
		
	
	if currentState == State.WALKING:
		$AntSprite.play("walking")
		patrol_speed = 60.0
	elif currentState == State.STUNNED:
		velocity = Vector2.ZERO
		
	
	if damage_timer <= 0.0:
		for body in $DamageArea.get_overlapping_bodies():
			if body.name == "player":
				try_damage_player(body)
				

func _ready() -> void:
	starting_x = global_position.x
	
	health.health_changed.connect(update_health_bar)
	health.died.connect(on_died)
	update_health_bar(health.current_health, health.max_health)
func update_health_bar(current: int, maximum: int) -> void:
	health_bar.max_value = maximum
	health_bar.value = current
	
func on_died() -> void:
	print("Ant Died!")
	queue_free()
	



func _on_damage_area_body_entered(body: Node2D) -> void:
		if body.name == "Player":
			try_damage_player(body)


func try_damage_player(player: Node2D) -> void:
	if damage_timer > 0.0:
		return

	var player_health = player.get_node_or_null("Health")

	if player_health != null:
		player_health.take_damage(contact_damage)
		damage_timer = damage_cooldown
		print("Spider Health: ", player_health.current_health)

func get_stunned():
	currentState = State.STUNNED
	patrol_speed = 0.0
	$AntSprite.play("stunned")
	
	stun_cooldown.start()

func _on_stunned_timeout() -> void:
	currentState = State.WALKING
