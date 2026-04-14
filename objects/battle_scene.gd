extends Node2D

enum TurnState {
	PLAYER_SELECT,
	PLAYER_RESOLVE,
	ENEMY_TURN,
	MESSAGE,
}

@onready var command_labels: Array[Label] = [
	$UIRoot/Commands/Fight,
	$UIRoot/Commands/Act,
	$UIRoot/Commands/Item,
	$UIRoot/Commands/Spare,
]

@onready var party_units: Array[Node2D] = [
	$PartyRoot/Kris,
	$PartyRoot/Susie,
	$PartyRoot/Ralsei,
]

@onready var enemy_units: Array[Node2D] = [
	$EnemiesRoot/EnemyTop,
	$EnemiesRoot/EnemyBottom,
]

@onready var message_label: Label = $UIRoot/MessageLabel

var current_command_index: int = 0

var _time: float = 0.0
var _party_idle_offsets: Array[Vector2] = []
var _enemy_idle_offsets: Array[Vector2] = []

var party_data: Array = []
var enemies_data: Array = []

var state: TurnState = TurnState.PLAYER_SELECT
var active_party_index: int = 0
var queued_actions: Array = []

var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()

	party_data = [
		{
			"node": party_units[0],
			"name": "KRIS",
			"max_hp": 90,
			"hp": 90,
			"hp_label": $UIRoot/PartyStatus/KrisStatus/KrisHP,
			"alive": true,
		},
		{
			"node": party_units[1],
			"name": "SUSIE",
			"max_hp": 110,
			"hp": 110,
			"hp_label": $UIRoot/PartyStatus/SusieStatus/SusieHP,
			"alive": true,
		},
		{
			"node": party_units[2],
			"name": "RALSEI",
			"max_hp": 70,
			"hp": 70,
			"hp_label": $UIRoot/PartyStatus/RalseiStatus/RalseiHP,
			"alive": true,
		},
	]

	enemies_data = [
		{
			"node": enemy_units[0],
			"name": "RUDINN A",
			"max_hp": 60,
			"hp": 60,
			"alive": true,
		},
		{
			"node": enemy_units[1],
			"name": "RUDINN B",
			"max_hp": 60,
			"hp": 60,
			"alive": true,
		},
	]

	for u in party_units:
		_party_idle_offsets.append(u.position)
	for u in enemy_units:
		_enemy_idle_offsets.append(u.position)

	_update_party_hp_labels()
	_update_command_highlight()
	_set_message("Выберите действие для команды.")

func _process(delta: float) -> void:
	_time += delta
	_update_party_idle_animation()
	_update_enemy_idle_animation()

func _unhandled_input(event: InputEvent) -> void:
	if state != TurnState.PLAYER_SELECT:
		return

	if event.is_action_pressed("ui_right"):
		current_command_index = (current_command_index + 1) % command_labels.size()
		_update_command_highlight()
	elif event.is_action_pressed("ui_left"):
		current_command_index = (current_command_index - 1 + command_labels.size()) % command_labels.size()
		_update_command_highlight()
	elif event.is_action_pressed("ui_accept"):
		_on_command_selected(current_command_index)

func _update_command_highlight() -> void:
	for i in range(command_labels.size()):
		var lbl := command_labels[i]
		if i == current_command_index:
			lbl.modulate = Color(1.0, 1.0, 0.3, 1.0)
		else:
			lbl.modulate = Color(1.0, 1.0, 1.0, 1.0)

func _on_command_selected(index: int) -> void:
	if _all_enemies_dead():
		return

	if index == 0:
		_queue_fight_action_for_active()
	else:
		_set_message("Пока реализован только FIGHT.")

func _queue_fight_action_for_active() -> void:
	var actor_index := active_party_index
	if actor_index < 0 or actor_index >= party_data.size():
		return

	var target_index := _get_first_alive_enemy_index()
	if target_index == -1:
		return

	var actor := party_data[actor_index]
	queued_actions.append({
		"type": "fight",
		"actor_index": actor_index,
		"target_index": target_index,
	})

	_set_message("%s атакует!" % actor["name"])

	_advance_to_next_party_member()

func _advance_to_next_party_member() -> void:
	active_party_index += 1
	while active_party_index < party_data.size() and not party_data[active_party_index]["alive"]:
		active_party_index += 1

	if active_party_index >= party_data.size():
		_resolve_player_actions()
	else:
		current_command_index = 0
		_update_command_highlight()
		_set_message("Выберите действие для %s." % party_data[active_party_index]["name"])

func _resolve_player_actions() -> void:
	state = TurnState.PLAYER_RESOLVE

	for action in queued_actions:
		if action["type"] == "fight":
			var actor := party_data[action["actor_index"]]
			if not actor["alive"]:
				continue
			var target := enemies_data[action["target_index"]]
			if not target["alive"]:
				continue

			var damage := 20
			target["hp"] = max(target["hp"] - damage, 0)
			if target["hp"] <= 0:
				target["alive"] = false
				target["node"].modulate = Color(0.4, 0.4, 0.4, 1.0)

	queued_actions.clear()

	if _all_enemies_dead():
		state = TurnState.MESSAGE
		_set_message("Победа! Все враги повержены.")
	else:
		_start_enemy_turn()

func _start_enemy_turn() -> void:
	state = TurnState.ENEMY_TURN

	for i in range(enemies_data.size()):
		var enemy := enemies_data[i]
		if not enemy["alive"]:
			continue

		var target_index := _get_random_alive_party_index()
		if target_index == -1:
			break

		var target := party_data[target_index]
		var damage := 15
		target["hp"] = max(target["hp"] - damage, 0)
		if target["hp"] <= 0:
			target["alive"] = false
			target["node"].modulate = Color(0.4, 0.4, 0.4, 1.0)

	_update_party_hp_labels()

	if _all_party_dead():
		state = TurnState.MESSAGE
		_set_message("Поражение... Вся команда выведена из строя.")
	else:
		_start_next_round()

func _start_next_round() -> void:
	state = TurnState.PLAYER_SELECT
	active_party_index = 0
	while active_party_index < party_data.size() and not party_data[active_party_index]["alive"]:
		active_party_index += 1

	current_command_index = 0
	_update_command_highlight()

	if active_party_index < party_data.size():
		_set_message("Выберите действие для %s." % party_data[active_party_index]["name"])
	else:
		_set_message("Некому ходить.")

func _update_party_hp_labels() -> void:
	for unit in party_data:
		var hp_text := "%d / %d" % [unit["hp"], unit["max_hp"]]
		unit["hp_label"].text = hp_text

func _get_first_alive_enemy_index() -> int:
	for i in range(enemies_data.size()):
		if enemies_data[i]["alive"]:
			return i
	return -1

func _get_random_alive_party_index() -> int:
	var alive_indices: Array = []
	for i in range(party_data.size()):
		if party_data[i]["alive"]:
			alive_indices.append(i)
	if alive_indices.is_empty():
		return -1
	return alive_indices[rng.randi_range(0, alive_indices.size() - 1)]

func _all_enemies_dead() -> bool:
	for enemy in enemies_data:
		if enemy["alive"]:
			return false
	return true

func _all_party_dead() -> bool:
	for unit in party_data:
		if unit["alive"]:
			return false
	return true

func _set_message(text: String) -> void:
	if message_label:
		message_label.text = text

func _update_party_idle_animation() -> void:
	var amplitude := 4.0
	var speed := 3.0
	for i in range(party_units.size()):
		var unit := party_units[i]
		var base_pos := _party_idle_offsets[i]
		var phase := float(i) * 0.6
		var y_offset := sin(_time * speed + phase) * amplitude
		unit.position = base_pos + Vector2(0, y_offset)

func _update_enemy_idle_animation() -> void:
	var amplitude := 6.0
	var speed := 2.5
	for i in range(enemy_units.size()):
		var unit := enemy_units[i]
		var base_pos := _enemy_idle_offsets[i]
		var phase := float(i) * 0.8
		var y_offset := sin(_time * speed + phase) * amplitude
		unit.position = base_pos + Vector2(0, y_offset)
		unit.rotation = deg_to_rad(sin(_time * speed * 1.2 + phase) * 3.0)

