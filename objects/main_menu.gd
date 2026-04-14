extends Node2D

@export var slide_duration: float = 0.6
@export var slide_delay_menu: float = 0.15
@export var toggle_key: Key = KEY_E

@onready var haro_anim: AnimatedSprite2D = $UIRoot/Haro
@onready var border_sprite: Sprite2D = $UIRoot/Border
@onready var frame_rect: TextureRect = $UIRoot/Frame
@onready var menu_items: Array[Label] = [
	$UIRoot/Frame/Menu/Equipment,
	$UIRoot/Frame/Menu/Settings,
	$UIRoot/Frame/Menu/MainMenu,
]

var _current_index: int = 0
var _haro_shown_pos: Vector2
var _border_shown_pos: Vector2
var _frame_shown_pos: Vector2

var _haro_hidden_pos: Vector2
var _border_hidden_pos: Vector2
var _frame_hidden_pos: Vector2

var _menu_tween: Tween
var _menu_open: bool = true
var _e_was_down: bool = false

func _ready() -> void:
	_compute_positions()
	if haro_anim and not haro_anim.is_playing():
		haro_anim.play()
	_update_highlight()

func _compute_positions() -> void:
	var viewport_rect := get_viewport_rect()
	var screen_width := viewport_rect.size.x

	if haro_anim:
		_haro_shown_pos = haro_anim.position
		_haro_hidden_pos = Vector2(-screen_width * 0.5, _haro_shown_pos.y)

	if border_sprite:
		_border_shown_pos = border_sprite.position
		_border_hidden_pos = Vector2(-screen_width * 0.7, _border_shown_pos.y)

	if frame_rect:
		_frame_shown_pos = frame_rect.position
		_frame_hidden_pos = Vector2(_frame_shown_pos.x + screen_width * 0.5, _frame_shown_pos.y)

	# Стартуем в закрытом состоянии: элементы сразу в скрытых позициях
	_menu_open = false
	if haro_anim:
		haro_anim.position = _haro_hidden_pos
	if border_sprite:
		border_sprite.position = _border_hidden_pos
	if frame_rect:
		frame_rect.position = _frame_hidden_pos

func _process(_delta: float) -> void:
	var down := Input.is_key_pressed(toggle_key)
	if down and not _e_was_down:
		if _menu_open:
			_animate_close()
		else:
			_animate_open()
	_e_was_down = down

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_down"):
		_current_index = (_current_index + 1) % menu_items.size()
		_update_highlight()
	elif event.is_action_pressed("ui_up"):
		_current_index = (_current_index - 1 + menu_items.size()) % menu_items.size()
		_update_highlight()
	elif event.is_action_pressed("ui_accept"):
		_activate_current()

func _update_highlight() -> void:
	for i in range(menu_items.size()):
		var lbl := menu_items[i]
		if i == _current_index:
			lbl.modulate = Color(1.0, 1.0, 0.3, 1.0)
		else:
			lbl.modulate = Color(1.0, 1.0, 1.0, 1.0)

func _activate_current() -> void:
	match _current_index:
		0:
			_on_equipment()
		1:
			_on_settings()
		2:
			_on_main_menu()

func _on_equipment() -> void:
	print("Открыть снаряжение")
	# TODO: здесь вызывай своё окно/сцену с инвентарём.

func _on_settings() -> void:
	print("Открыть настройки")
	# TODO: здесь открывай сцену/меню настроек.

func _on_main_menu() -> void:
	print("Вернуться в главное меню")
	# TODO: здесь вернись в основное меню / выйди в титул.

func _animate_open() -> void:
	_menu_open = true
	if _menu_tween != null:
		_menu_tween.kill()
	_menu_tween = create_tween()
	_menu_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	if haro_anim:
		haro_anim.position = _haro_hidden_pos
		_menu_tween.tween_property(haro_anim, "position", _haro_shown_pos, slide_duration)
	if border_sprite:
		border_sprite.position = _border_hidden_pos
		_menu_tween.parallel().tween_property(border_sprite, "position", _border_shown_pos, slide_duration)
	if frame_rect:
		frame_rect.position = _frame_hidden_pos
		var track := _menu_tween.parallel().tween_property(frame_rect, "position", _frame_shown_pos, slide_duration)
		track.set_delay(slide_delay_menu)

func _animate_close() -> void:
	_menu_open = false
	if _menu_tween != null:
		_menu_tween.kill()
	_menu_tween = create_tween()
	_menu_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

	if haro_anim:
		_menu_tween.tween_property(haro_anim, "position", _haro_hidden_pos, slide_duration)
	if border_sprite:
		_menu_tween.parallel().tween_property(border_sprite, "position", _border_hidden_pos, slide_duration)
	if frame_rect:
		var track := _menu_tween.parallel().tween_property(frame_rect, "position", _frame_hidden_pos, slide_duration)
		track.set_delay(slide_delay_menu)
