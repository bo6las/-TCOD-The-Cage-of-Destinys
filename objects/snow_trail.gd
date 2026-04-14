extends GPUParticles2D

@export var target_path: NodePath
@export var feet_marker_path: NodePath
@export var move_threshold_squared: float = 0.01

# Смещения эмиттера относительно персонажа
# Чуть ниже спрайта и не "в ноги"
@export var offset_down: Vector2 = Vector2(0, 24)
@export var offset_side: Vector2 = Vector2(12, 18)
@export var offset_up: Vector2 = Vector2(0, 8)

@export var jitter_degrees: float = 15.0
@export var auto_feet_from_sprite: bool = true
@export var extra_feet_offset: Vector2 = Vector2.ZERO

var _target: Node2D
var _feet_marker: Node2D
var _prev_target_pos: Vector2
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	_target = get_node_or_null(target_path) as Node2D
	if _target == null:
		emitting = false
		return
	if feet_marker_path != NodePath(""):
		_feet_marker = get_node_or_null(feet_marker_path) as Node2D
	_prev_target_pos = _target.global_position
	emitting = false

func _process(_delta: float) -> void:
	if _target == null:
		return

	var current_pos := _target.global_position
	var delta_pos := current_pos - _prev_target_pos
	_prev_target_pos = current_pos

	if delta_pos.length_squared() < move_threshold_squared:
		emitting = false
		return

	emitting = true

	# Позиция эмиттера
	var off := _pick_offset(delta_pos)
	var feet_pos := _get_feet_global_position()
	if _is_child_of_target():
		position = _target.to_local(feet_pos) + off
	else:
		global_position = feet_pos + off

	# Направление частиц
	var ppm := process_material as ParticleProcessMaterial
	if ppm == null:
		return

	var jitter := deg_to_rad(_rng.randf_range(-jitter_degrees, jitter_degrees))
	var dir2: Vector2
	if delta_pos.y > 0.0 and abs(delta_pos.y) >= abs(delta_pos.x):
		# При спуске пусть "сыпется" вниз под ноги, а не в лицо
		dir2 = Vector2.DOWN.rotated(jitter)
	else:
		# В остальных случаях — в след движения
		dir2 = (-delta_pos.normalized()).rotated(jitter)

	ppm.direction = Vector3(dir2.x, dir2.y, 0.0)

func _pick_offset(delta_pos: Vector2) -> Vector2:
	if abs(delta_pos.x) > abs(delta_pos.y):
		return Vector2(sign(delta_pos.x) * offset_side.x, offset_side.y)
	if delta_pos.y > 0.0:
		return offset_down
	return offset_up

func _is_child_of_target() -> bool:
	var p: Node = self
	while p != null:
		if p == _target:
			return true
		p = p.get_parent()
	return false

func _get_feet_global_position() -> Vector2:
	if _feet_marker != null:
		return _feet_marker.global_position + extra_feet_offset

	var base := _target.global_position
	if not auto_feet_from_sprite:
		return base + extra_feet_offset

	var half_h := _get_target_half_height()
	return base + Vector2(0.0, half_h) + extra_feet_offset

func _get_target_half_height() -> float:
	# Пытаемся вычислить "низ спрайта" для Sprite2D/AnimatedSprite2D.
	# Если не получилось — вернём 0, и можно подстроить extra_feet_offset вручную.
	var tex: Texture2D = null

	if _target is Sprite2D:
		tex = (_target as Sprite2D).texture
	elif _target is AnimatedSprite2D:
		var a := _target as AnimatedSprite2D
		if a.sprite_frames != null and a.animation != "":
			tex = a.sprite_frames.get_frame_texture(a.animation, a.frame)

	if tex == null:
		return 0.0

	var size := tex.get_size()
	var scale_y := 1.0
	if _target is Node2D:
		scale_y = (_target as Node2D).global_scale.y
	return (size.y * scale_y) * 0.5
	if Input.is_key_pressed(KEY_SHIFT):
		amount = 8
	else: 
		amount = 3
		
