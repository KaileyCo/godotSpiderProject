extends CharacterBody2D

@onready var health = $Health
@onready var health_bar = $HealthBar

const SPEED = 300.0           # Max speed of the player
const JUMP_VELOCITY = -400.0  # Power of the jump (negative y means up in godot)

# How quickly players reaches top speed or stops
# Time to reach top speed or stop: (Speed / Accel or Deccel)
const ACCELERATION = 2400.0
const DECELERATION = 2500.0 # Also used when grappling

const DASH_SPEED = 700.0   # How fast the dash is
const DASH_DURATION = 0.15 # How long the dash lasts

const WALL_SLIDE_SPEED = 100.0         # How quickly (or slowly) you slide down a wall
const WALL_SLIDE_DECELERATION = 2000.0 # How quick fall speed slows down

const WALL_JUMP_HORIZONTAL_SPEED = 350.0 # Horizontal speed of wall jump
const WALL_JUMP_VERTICAL_SPEED = -400.0 # Vertical speed of wall jump
const WALL_JUMP_CONTROL_DELAY = 0.012 # How long until player can move after wall jump

# Getting info from the "Afterimage scene" for the dash effect
const AFTERIMAGE_SCENE: PackedScene = preload(
	"res://effects/afterimage.tscn"
)

const AFTERIMAGE_INTERVAL = 0.04

const GRAPPLE_MAX_DISTANCE = 500.0 # Max distance of the grapple
const GRAPPLE_HOOK_SPEED = 3200.0 # Speed the grapple shot travels
const GRAPPLE_PULL_SPEED = 1000.0 # How fast player is pulled

const GRAPPLE_SURFACE_OFFSET = 0
const GRAPPLE_ARRIVAL_DISTANCE = 0

# Speed values for when player is swinging
const SWING_INPUT_ACCELERATION = 800.0
const SWING_MAX_SPEED = 1200.0

# The different states the grapple can be in
# IDLE = Not in use, FIRING = grapple is being shot, RETRACTING = grapple misses and comes back to player
# PULLING = grapple hits and pulls player, SWINGING = grapple hits and player hangs on grapple without being pulled
enum GrappleState {IDLE,FIRING,RETRACTING,PULLING,SWINGING}

##Attack Variables##
const DASH_DURATION_ATT = 0.10
#is the character attacking
var is_attacking = false

##Web Shot Variables##
var web = preload("res://web_shot.tscn")
@export var web_speed = 400
@onready var attack_point = $webAim
@onready var webstun_cooldown = $WebStunCooldown

# Initialized player values
var facing_direction: float = 1.0 # Direction player faces (-1: left and 1: right)
var dash_direction: float = 1.0  # Direction player dashes
var dash_time_remaining: float = 0.0 # Timer for a dash
var air_dash_available: bool = true # Tracks if player still has an air dash available

var wall_jump_control_time: float = 0.0 # For wall jump delay

# Getting info from AnimatedSprite2D node
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
var afterimage_time_remaining: float = 0.0

# Positioning of the "grapple"
@onready var grapple_origin: Marker2D = $GrappleOrigin
@onready var grapple_ray: RayCast2D = $GrappleOrigin/GrappleRay
@onready var grapple_rope: Line2D = $GrappleRope
@onready var grapple_target_effect: Node2D = $GrappleTargetEffect

var current_grapple_target: Node2D = null

# Some variables relating to the grapple
var grapple_state: int = GrappleState.IDLE
var grapple_found_target: bool = false
var grapple_hit_point: Vector2
var grapple_destination: Vector2
var hook_position: Vector2
var grapple_should_pull: bool = true
var grapple_rope_length: float = 0.0

const DASH_SOUND: AudioStream = preload(
	"res://audio/whoosh1.ogg"
)

const GRAPPLE_SOUND: AudioStream = preload(
	"res://audio/generic game music.mp3"
)

func _physics_process(delta: float) -> void:
	# Makes left = -1 and right = 1
	var direction := Input.get_axis("move_left", "move_right")

	# Remember the last horizontal direction faced
	if direction != 0: # input clicked
		facing_direction = direction # direction updated
		
		# Flip the sprite when facing left.
		animated_sprite.flip_h = direction < 0

	# You can only dash once in the air, resets on floor
	if is_on_floor():
		air_dash_available = true
	
	#Simple attack code that checks if you are already attacking
	if Input.is_action_just_pressed("Attack") and !is_attacking:
		handle_bite(true)

	# Count down the wall-jump control delay.
	if wall_jump_control_time > 0:
		wall_jump_control_time -= delta
	
	# Update which ring will be targeted.
	if grapple_state == GrappleState.IDLE:
		update_grapple_target()
	
	# When grapple input (alt) is pressed
	if Input.is_action_just_pressed("grapple"):
		if grapple_state == GrappleState.IDLE: # If not currently grappling
			try_start_grapple(true) # True tells it to bring player towards destination
		else: # If currently grappling
			stop_grapple(true) # True keeps momentum from grapple

	# When grapple2 input (ctrl) is pressed
	if Input.is_action_just_pressed("grapple2"):
		if grapple_state == GrappleState.IDLE:
			try_start_grapple(false) # False means Spider-Man web swinging
		else:
			stop_grapple(true)
	
	# Allows player to exit grapple using the jump button as well
	if (Input.is_action_just_pressed("jump") and (grapple_state == GrappleState.PULLING
		or grapple_state == GrappleState.SWINGING)
	):
		stop_grapple(true)
	
	# Move the hook while it is being fired.
	if grapple_state == GrappleState.FIRING:
		handle_grapple_shot(delta)

	# Bring back a grapple that missed.
	elif grapple_state == GrappleState.RETRACTING:
		handle_grapple_retraction(delta)

	# Attempt to begin a dash.
	if Input.is_action_just_pressed("shift"):
		try_start_dash(direction)

	# All currently possible movement states
	if grapple_state == GrappleState.PULLING:
		handle_grapple_pull() # If being pulled by grapple
	elif grapple_state == GrappleState.SWINGING:
		handle_grapple_swing(direction, delta) # If swing via grapple
		update_swing_rotation(delta) # Rotate player sprite accordingly
	elif dash_time_remaining > 0:
		handle_dash(delta) # If dashing
	else:
		handle_normal_movement(direction, delta) # Normal movement

	move_and_slide() # Godot movement, handles collisions
	
	##webstun called
	if Input.is_action_just_pressed("WebStun"):
		handle_webstun()
	
	# Bunch of code to keep grapple length the same when swinging
	if grapple_state == GrappleState.SWINGING:
		# Create a vector from the start of the grapple to its collision point
		var rope_vector := (
			grapple_origin.global_position
			- grapple_hit_point
		)

		# Get the length of the vector
		var current_rope_length := rope_vector.length()

		# Make sure grapple doesn't become longer while swinging
		if current_rope_length > grapple_rope_length:
			# Get the difference from current distance to allowed distance
			var extra_distance := (
				current_rope_length - grapple_rope_length
			)

			# Get rid of the extra distance
			global_position -= (
				rope_vector.normalized()
				* extra_distance
			)
	
	update_grapple_rope()

##Webstun code
func handle_webstun():
	if not webstun_cooldown.is_stopped():
		return

	var webstun = web.instantiate()
	
	get_tree().current_scene.add_child(webstun)
	
	webstun.global_position = attack_point.global_position
	var direction = (get_global_mouse_position() - global_position).normalized()
	webstun.direction = direction
	webstun.speed = web_speed
	
	webstun_cooldown.start()

#bite attack
func handle_bite(delta: float) -> void:
	is_attacking = true
	print("spider bite activated!")
	velocity.x = facing_direction * DASH_SPEED
	await get_tree().create_timer(DASH_DURATION_ATT).timeout
	
	var overlapping_objects = $attack_area.get_overlapping_areas()
	for area in overlapping_objects:
		var enemy = area.get_parent()
		var enemy_health = enemy.get_node_or_null("Health")
		
		if enemy_health != null:
			enemy_health.take_damage(20)
			print("Enemy Health: ", enemy_health.current_health)
	velocity.x = 0
	is_attacking = false 


func create_afterimage() -> void:
	var afterimage := AFTERIMAGE_SCENE.instantiate() as Sprite2D

	afterimage.texture = animated_sprite.sprite_frames.get_frame_texture(
		animated_sprite.animation,
		animated_sprite.frame
	)

	afterimage.centered = animated_sprite.centered
	afterimage.offset = animated_sprite.offset
	afterimage.flip_h = animated_sprite.flip_h
	afterimage.flip_v = animated_sprite.flip_v

	afterimage.modulate = Color(0.4, 0.7, 1.0, 0.55)
	afterimage.z_index = animated_sprite.z_index - 1

	get_tree().current_scene.add_child(afterimage)
	afterimage.global_transform = animated_sprite.global_transform

func handle_dash(delta: float) -> void:
	dash_time_remaining -= delta # Dash time counts down
	afterimage_time_remaining -= delta # Afterimage timer counts down

	velocity.x = dash_direction * DASH_SPEED # Dash speed
	velocity.y = 0.0 # Not falling or rising
	if afterimage_time_remaining <= 0:
		create_afterimage()
		afterimage_time_remaining = AFTERIMAGE_INTERVAL

func handle_normal_movement(direction: float, delta: float) -> void:
	# Apply gravity while in air
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Slow player's fall while touching a wall
	if is_on_wall() and not is_on_floor() and velocity.y > WALL_SLIDE_SPEED:
		velocity.y = move_toward(
			velocity.y,
			WALL_SLIDE_SPEED,
			WALL_SLIDE_DECELERATION * delta
		)

	# Handle normal jumps and wall jumps.
	if Input.is_action_just_pressed("jump"):
		if is_on_floor():
			velocity.y = JUMP_VELOCITY
		elif is_on_wall():
			perform_wall_jump()
			air_dash_available = true

	# Normal horizontal movement briefly disabled after a wall jump.
	# Creates that "bounce" off the wall
	if wall_jump_control_time <= 0:
		if direction != 0:
			var target_velocity := direction * SPEED

			velocity.x = move_toward(
				velocity.x,
				target_velocity,
				ACCELERATION * delta
			)
		else:
			velocity.x = move_toward(
				velocity.x,
				0.0,
				DECELERATION * delta
			)

func perform_wall_jump() -> void:
	var wall_normal := get_wall_normal()

	velocity.x = wall_normal.x * WALL_JUMP_HORIZONTAL_SPEED
	velocity.y = WALL_JUMP_VERTICAL_SPEED

	wall_jump_control_time = WALL_JUMP_CONTROL_DELAY

func try_start_dash(direction: float) -> void:
	if not is_on_floor() and not air_dash_available:
		return

	if direction != 0:
		dash_direction = direction
	else:
		dash_direction = facing_direction

	dash_time_remaining = DASH_DURATION
	afterimage_time_remaining = 0.0
	
	AudioManager.play_sound(DASH_SOUND)

	if not is_on_floor():
		air_dash_available = false

func find_nearest_grapple_point() -> Node2D:
	# No valid ring has been found yet.
	var closest_point: Node2D = null

	# Rings must be closer than this distance.
	var closest_distance := GRAPPLE_MAX_DISTANCE

	# Check every node belonging to the grapple_points group.
	for node in get_tree().get_nodes_in_group("grapple_points"):
		# Safely treat the group member as a 2D node.
		var point := node as Node2D

		# Skip anything that isn't a Node2D.
		if point == null:
			continue

		# Measure the distance between the player and this ring.
		var distance := grapple_origin.global_position.distance_to(
			point.global_position
		)

		# If this ring is closer than the previous closest ring,
		# remember it instead.
		if distance < closest_distance:
			closest_distance = distance
			closest_point = point

	return closest_point

func update_grapple_target() -> void:
	# Find which ring should currently be selected.
	var new_target := find_nearest_grapple_point()

	# Nothing changed, so no visual update is needed.
	if new_target == current_grapple_target:
		return

	# Remove the highlight from the previous ring.
	if (
		current_grapple_target != null
		and is_instance_valid(current_grapple_target)
		and current_grapple_target.has_method("set_highlighted")
	):
		current_grapple_target.set_highlighted(false)

	# Remember the newly selected ring.
	current_grapple_target = new_target

	# Highlight the new ring, if one was found.
	if (
		current_grapple_target != null
		and current_grapple_target.has_method("set_highlighted")
	):
		current_grapple_target.set_highlighted(true)
		
	if (
		current_grapple_target != null
		and current_grapple_target.has_method("set_highlighted")
	):
		current_grapple_target.set_highlighted(true)
		grapple_target_effect.play(current_grapple_target)
		
	if current_grapple_target == null:
		grapple_target_effect.cancel()

func try_start_grapple(should_pull: bool) -> void:
	var target := find_nearest_grapple_point()

	if target == null:
		return

	grapple_should_pull = should_pull
	grapple_found_target = true
	grapple_hit_point = target.global_position

	var grapple_origin_offset := (
		grapple_origin.global_position
		- global_position
	)

	grapple_destination = (
		grapple_hit_point
		- grapple_origin_offset
	)

	hook_position = grapple_origin.global_position
	grapple_state = GrappleState.FIRING
	grapple_rope.show()
	
	AudioManager.play_sound(GRAPPLE_SOUND)

func handle_grapple_shot(delta: float) -> void:
	# Move the end of the grapple toward either:
	# - the collision point, or
	# - the maximum-distance point if it missed.
	hook_position = hook_position.move_toward(
		grapple_hit_point,
		GRAPPLE_HOOK_SPEED * delta
	)

	# Wait until the hook reaches its destination.
	if hook_position.distance_to(grapple_hit_point) > 1.0:
		return

	hook_position = grapple_hit_point

	if grapple_found_target:
		# The hook connected, so cancel any active dash.
		dash_time_remaining = 0.0

		# Store the rope length when swinging begins.
		grapple_rope_length = (
			grapple_origin.global_position.distance_to(
				grapple_hit_point
			)
		)

		if grapple_should_pull:
			grapple_state = GrappleState.PULLING
		else:
			grapple_state = GrappleState.SWINGING
	else:
		# The grapple reached maximum distance without
		# finding anything, so begin bringing it back.
		grapple_state = GrappleState.RETRACTING

func handle_grapple_retraction(delta: float) -> void:
	# The player may move while the hook is retracting,
	# so get the player's current grapple origin each frame.
	var return_position := grapple_origin.global_position

	# Bring the loose end of the grapple back toward the player.
	hook_position = hook_position.move_toward(
		return_position,
		GRAPPLE_HOOK_SPEED * delta
	)

	# Once it is close enough, completely stop and hide it.
	if hook_position.distance_to(return_position) <= 1.0:
		stop_grapple(true)

func handle_grapple_pull() -> void:
	# Get distance between player and grapple shot
	var distance_to_destination := global_position.distance_to(
		grapple_destination
	)

	# If Arrival Distance is reached, stop pulling (set to zero so it doesn't stop currently)
	if distance_to_destination <= GRAPPLE_ARRIVAL_DISTANCE:
		stop_grapple()
		return

	# Finding direction of the grapple shot
	var pull_direction := global_position.direction_to(
		grapple_destination
	)

	velocity = pull_direction * GRAPPLE_PULL_SPEED # Speed with which the player is pulled

func stop_grapple(preserve_velocity: bool = false) -> void:
	grapple_state = GrappleState.IDLE # Back to IDLE state
	grapple_rope.hide() # Grapple no longer visible
	
	# Character sprite no longer rotated
	animated_sprite.rotation = 0.0

	# Incase player didn't want to preserve velocity
	# Variable currently set to true, so it's not called
	if not preserve_velocity:
		velocity = Vector2.ZERO

func update_grapple_rope() -> void:
	# Stop if not grappling
	if grapple_state == GrappleState.IDLE:
		return

	# Handles the two points of the grapple rope (starting point and "hook" destination)
	grapple_rope.points = PackedVector2Array([
		grapple_rope.to_local(grapple_origin.global_position),
		grapple_rope.to_local(hook_position)
	])
	
	
func handle_grapple_swing(direction: float, delta: float) -> void:
	# Gravity creates the pendulum motion.
	velocity += get_gravity() * delta

	# Allow some horizontal input to help pump the swing.
	velocity.x += (
		direction
		* SWING_INPUT_ACCELERATION
		* delta
	)

	var anchor_to_player := (
		grapple_origin.global_position
		- grapple_hit_point
	)

	if anchor_to_player.length() > 0:
		var radial_direction := anchor_to_player.normalized()

		# Find how much velocity points along the rope.
		var radial_velocity := velocity.dot(radial_direction)

		# Remove movement toward or away from the hook,
		# leaving movement around the hook.
		velocity -= radial_direction * radial_velocity

	velocity = velocity.limit_length(SWING_MAX_SPEED)

func update_swing_rotation(delta: float) -> void:
	# Get direction from player to grapple
	var direction_to_hook := (
		grapple_hit_point
		- grapple_origin.global_position
	).normalized()

	# angle() treats right as zero degrees.
	# Adding PI / 2 keeps an upright sprite upright when the hook is above it.
	var target_rotation := direction_to_hook.angle() + PI / 2.0

	# Rotate toward the rope's angle.
	animated_sprite.rotation = lerp_angle(
		animated_sprite.rotation,
		target_rotation,
		12.0 * delta
	)


func _ready() -> void:
	health.health_changed.connect(update_health_bar)
	update_health_bar(health.current_health, health.max_health)
func update_health_bar(current: int, maximum: int) -> void:
	health_bar.max_value = maximum
	health_bar.value = current 
