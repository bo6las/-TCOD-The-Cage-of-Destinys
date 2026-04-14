extends Camera2D

@export var target_path: NodePath
@export var follow_speed: float = 5.0
@export var zoom_amount: float = 1.4
@export var zoom_speed: float = 2.0

var target: Node2D

func _ready() -> void:
	if target_path != NodePath(""):
		target = get_node_or_null(target_path)

func _process(delta: float) -> void:
	if target == null:
		return

	global_position = global_position.lerp(target.global_position, follow_speed * delta)

	var target_zoom := Vector2(zoom_amount, zoom_amount) if Input.is_key_pressed(KEY_SPACE) else Vector2.ONE
	zoom = zoom.lerp(target_zoom, zoom_speed * delta)

