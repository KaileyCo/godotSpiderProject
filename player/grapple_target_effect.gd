extends Node2D


# Distance from the player where the lines travel.
@export var radius: float = 80.0

# Length of each individual white line.
@export var line_length: float = 18.0

# Each line begins 45 degrees from the target direction.
# This makes them 90 degrees apart in total.
@export var starting_spread_degrees: float = 45.0

# How long the lines take to converge.
@export var convergence_duration: float = 0.3

@export var deconvergence_duration: float = 0.2

# Angular width of each small curved line.
@export var curve_size_degrees: float = 12.0

# More segments create a smoother curve.
@export var curve_segments: int = 8


@onready var left_line: Line2D = $LeftLine
@onready var right_line: Line2D = $RightLine
@onready var left_curve: Line2D = $LeftCurve
@onready var right_curve: Line2D = $RightCurve


var target: Node2D = null
var angle_spread: float = 0.0
var convergence_tween: Tween

func play(new_target: Node2D) -> void:
	target = new_target

	# Convert the starting angle from degrees to radians.
	angle_spread = deg_to_rad(starting_spread_degrees)

	show()

	# Stop the previous animation if another target was selected.
	if convergence_tween != null:
		convergence_tween.kill()

	convergence_tween = create_tween()

	# Slow down slightly as the lines reach the center.
	convergence_tween.set_trans(Tween.TRANS_QUAD)
	convergence_tween.set_ease(Tween.EASE_OUT)

	# Animate angle_spread from 45 degrees to zero.
	convergence_tween.tween_property(
		self,
		"angle_spread",
		0.0,
		convergence_duration
	)

func _process(_delta: float) -> void:
	# Stop displaying the effect if its target no longer exists.
	if target == null or not is_instance_valid(target):
		hide()
		return

	# Convert the grapple point's world position into a position
	# relative to this effect.
	var local_target_position := to_local(
		target.global_position
	)

	# Find the angle from the effect's center toward the grapple point.
	var target_angle := local_target_position.angle()

	# Place the two indicators on opposite sides of the target direction.
	var left_angle := target_angle - angle_spread
	var right_angle := target_angle + angle_spread

	# Update the straight and curved parts of the left indicator.
	update_line(left_line, left_angle)
	update_curve(left_curve, left_angle)

	# Update the straight and curved parts of the right indicator.
	update_line(right_line, right_angle)
	update_curve(right_curve, right_angle)
	# Position each line on an opposite side of that angle.
	update_line(left_line, target_angle - angle_spread)
	update_line(right_line, target_angle + angle_spread)


func update_line(line: Line2D, angle: float) -> void:
	# Create a unit vector pointing at the given angle.
	var direction := Vector2.RIGHT.rotated(angle)

	# The line starts slightly inside the invisible circle.
	var inner_point := direction * (
		radius - line_length / 2.0
	)

	# The line ends slightly outside the invisible circle.
	var outer_point := direction * (
		radius + line_length / 2.0
	)

	line.points = PackedVector2Array([
		inner_point,
		outer_point
	])

func cancel() -> void:
	# There is no displayed target to animate away from.
	if target == null:
		return

	# Stop the convergence animation if it is still playing.
	if convergence_tween != null:
		convergence_tween.kill()

	# Convert the original separation back into radians.
	var starting_spread := deg_to_rad(
		starting_spread_degrees
	)

	convergence_tween = create_tween()
	convergence_tween.set_trans(Tween.TRANS_QUAD)
	convergence_tween.set_ease(Tween.EASE_IN)

	# Move the two indicators away from the target direction.
	convergence_tween.tween_property(
		self,
		"angle_spread",
		starting_spread,
		deconvergence_duration
	)

	# Only hide the effect after the lines finish separating.
	convergence_tween.tween_callback(
		finish_deconvergence
	)

func finish_deconvergence() -> void:
	target = null
	hide()

func _ready() -> void:
	hide()

func update_curve(curve: Line2D, angle: float) -> void:
	# The curve sits at the inner end of the radial line.
	var curve_radius := radius - line_length / 2.0

	# Split the total curve angle evenly around the radial line.
	var half_curve_angle := deg_to_rad(
		curve_size_degrees
	) / 2.0

	var curve_points := PackedVector2Array()

	# Create several points along the imaginary circle.
	for point_number in range(curve_segments + 1):
		# Convert the current point number into a value from 0 to 1.
		var progress := (
			float(point_number)
			/ float(curve_segments)
		)

		# Move from one side of the curve to the other.
		var point_angle := lerpf(
			angle - half_curve_angle,
			angle + half_curve_angle,
			progress
		)

		# Place this point on the imaginary circle.
		var point_position := (
			Vector2.RIGHT.rotated(point_angle)
			* curve_radius
		)

		curve_points.append(point_position)

	curve.points = curve_points
