extends CanvasLayer

@export var pixel_size: float = 6.0
@export var strength: float = 1.0
@export var toggle_key: Key = KEY_E
@export var fade_duration: float = 0.25

var _was_down: bool = false
var _tween: Tween

@onready var _rect: ColorRect = $MosaicRect
@onready var _mat: ShaderMaterial = (_rect.material as ShaderMaterial)

func _ready() -> void:
	_apply_params()
	_rect.visible = true
	_set_strength(0.0)

func _process(_delta: float) -> void:
	var down := Input.is_key_pressed(toggle_key)
	if down and not _was_down:
		var turning_on := _get_strength() <= 0.001
		_animate_strength(1.0 if turning_on else 0.0)
	_was_down = down

func _animate_strength(target: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_method(_set_strength, _get_strength(), target, fade_duration)

func _apply_params() -> void:
	if _mat == null:
		return
	_mat.set_shader_parameter("pixel_size", pixel_size)
	# Стартовое "макс" значение; фактическая сила управляется через _set_strength()
	_mat.set_shader_parameter("strength", 0.0)

func _set_strength(v: float) -> void:
	if _mat == null:
		return
	_mat.set_shader_parameter("strength", clamp(v, 0.0, strength))

func _get_strength() -> float:
	if _mat == null:
		return 0.0
	var v = _mat.get_shader_parameter("strength")
	return float(v)
