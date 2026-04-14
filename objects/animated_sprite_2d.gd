extends AnimatedSprite2D

@export var speed: float = 300.0
@export var run_speed: float = 500.0
@export var camera_path: NodePath
@export var zoom_factor: float = 0.6
@export var zoom_duration: float = 1.25

var velocity: Vector2 = Vector2.ZERO
var is_running: bool = false
var camera: Camera2D
var default_zoom: Vector2 = Vector2.ONE
var _is_zoomed: bool = false
var _zoom_tween: Tween
var _space_was_down: bool = false

func _ready() -> void:
	if camera_path != NodePath(""):
		camera = get_node_or_null(camera_path)
	else:
		# Пытаемся автоматически найти камеру
		if get_parent():
			camera = get_parent().get_node_or_null("Camera2D")
		if camera == null:
			camera = get_node_or_null("Camera2D")
	if camera:
		default_zoom = camera.zoom

func _process(delta: float) -> void:
	_handle_input()
	position += velocity * delta
	_update_animation()
	_update_camera_zoom()

func _handle_input() -> void:
	velocity = Vector2.ZERO

	if Input.is_key_pressed(KEY_D):
		velocity.x += 1.0
	if Input.is_key_pressed(KEY_A):
		velocity.x -= 1.0
	if Input.is_key_pressed(KEY_S):
		velocity.y += 1.0
	if Input.is_key_pressed(KEY_W):
		velocity.y -= 1.0

	if velocity != Vector2.ZERO:
		is_running = Input.is_key_pressed(KEY_SHIFT)
		var current_speed := run_speed if is_running else speed
		velocity = velocity.normalized() * current_speed
	else:
		is_running = false

func _update_animation() -> void:
	if velocity == Vector2.ZERO:
		stop()
		return

	var dir := velocity
	var anim_prefix := "run" if is_running else "walk"
	var candidate := ""

	if abs(dir.x) > abs(dir.y):
		candidate = anim_prefix + "_right"
		flip_h = dir.x < 0.0
	else:
		flip_h = false
		if dir.y > 0.0:
			candidate = anim_prefix + "_down"
		else:
			candidate = anim_prefix + "_up"

	# если анимаций бега нет, откатываемся на walk_*
	if is_running and (sprite_frames == null or not sprite_frames.has_animation(candidate)):
		anim_prefix = "walk"
		if abs(dir.x) > abs(dir.y):
			candidate = "walk_right"
			flip_h = dir.x < 0.0
		else:
			flip_h = false
			if dir.y > 0.0:
				candidate = "walk_down"
			else:
				candidate = "walk_up"

	animation = candidate

	# ускоряем проигрывание при беге
	speed_scale = 1.5 if is_running else 1.0

	if not is_playing():
		play()

func _update_camera_zoom() -> void:
	if camera == null:
		return
	
	var space_down := Input.is_key_pressed(KEY_SPACE)
	if space_down and not _space_was_down:
		_is_zoomed = not _is_zoomed
		_animate_camera_zoom()
	_space_was_down = space_down

func _animate_camera_zoom() -> void:
	if camera == null:
		return

	var target_zoom := (default_zoom * zoom_factor) if _is_zoomed else default_zoom

	if _zoom_tween != null:
		_zoom_tween.kill()

	_zoom_tween = create_tween()
	_zoom_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_zoom_tween.tween_property(camera, "zoom", target_zoom, zoom_duration)
