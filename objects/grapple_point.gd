extends Area2D


@export var normal_color: Color = Color.WHITE
@export var highlighted_color: Color = Color(1.0, 1.0, 0.3)

@onready var sprite: Sprite2D = $Sprite2D


func set_highlighted(is_highlighted: bool) -> void:
	if is_highlighted:
		sprite.modulate = highlighted_color
	else:
		sprite.modulate = normal_color
